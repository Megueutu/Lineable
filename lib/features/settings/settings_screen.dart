import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/settings_controller.dart';
import 'package:lineable/data/vault/file_vault_storage.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/metal_text.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/common/vault_action.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Ajustes (`spec.md` §5.6): Aparência, Vault, Sobre.
class SettingsScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _rebuilding = false;

  Future<void> _rebuild() async {
    setState(() => _rebuilding = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final service = await ref.read(vaultServiceProvider.future);
      final stats = await service.rebuild();
      messenger.showSnackBar(
        SnackBar(content: Text('Índice reconstruído: ${stats.scanned} itens.')),
      );
    } finally {
      if (mounted) setState(() => _rebuilding = false);
    }
  }

  Future<void> _emptyTrash() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Esvaziar lixeira?'),
        content: const Text(
          'Tudo em .trash/ será apagado de vez. Isso não pode ser desfeito.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Esvaziar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await runVaultAction(context, () async {
      final service = await ref.read(vaultServiceProvider.future);
      await service.repository.emptyTrash();
    }, failure: 'Não foi possível esvaziar a lixeira.');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final storage = ref.watch(vaultServiceProvider).value?.storage;
    final vaultPath = storage is FileVaultStorage ? storage.root.path : '—';
    final index = ref.watch(indexStateProvider).value;
    final skipped = index?.last?.skipped ?? const <String>[];
    return LineableScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Space.sm,
          Space.sm,
          Space.screen,
          Space.x4,
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: MetalIconButton(
              icon: LucideIcons.chevronLeft,
              tooltip: 'Voltar',
              onPressed: () => context.pop(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: Space.sm),
                MetalText('Ajustes', style: TypeScale.display),
                const SizedBox(height: Space.xxl),
                const SectionHeader('Aparência'),
                const SizedBox(height: Space.sm),
                _Group(
                  children: [
                    SettingRow(
                      label: 'Tema',
                      trailing: MetalSegmented<ThemeMode>(
                        values: const [
                          ThemeMode.system,
                          ThemeMode.dark,
                          ThemeMode.light,
                        ],
                        selected: settings.themeMode,
                        labelOf: (m) => switch (m) {
                          ThemeMode.system => 'Sistema',
                          ThemeMode.dark => 'Escuro',
                          ThemeMode.light => 'Claro',
                        },
                        onChanged: controller.setThemeMode,
                      ),
                    ),
                    SettingRow(
                      label: 'Reduzir transparência',
                      onTap: () => controller.setReduceTransparency(
                        !settings.reduceTransparency,
                      ),
                      trailing: MetalSwitch(
                        value: settings.reduceTransparency,
                        label: 'Reduzir transparência',
                        onChanged: controller.setReduceTransparency,
                      ),
                    ),
                    SettingRow(
                      label: 'Textura escovada',
                      onTap: () => controller.setBrushedTexture(
                        !settings.brushedTexture,
                      ),
                      trailing: MetalSwitch(
                        value: settings.brushedTexture,
                        label: 'Textura escovada',
                        onChanged: controller.setBrushedTexture,
                      ),
                    ),
                    SettingRow(
                      label: 'Layout padrão',
                      divider: false,
                      trailing: MetalSegmented<GraphLayout>(
                        values: GraphLayout.values,
                        selected: settings.defaultLayout,
                        labelOf: (l) => switch (l) {
                          GraphLayout.force => 'Força',
                          GraphLayout.tree => 'Árvore',
                          GraphLayout.radial => 'Radial',
                        },
                        onChanged: controller.setDefaultLayout,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.xxl),
                const SectionHeader('Vault'),
                const SizedBox(height: Space.sm),
                _Group(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Local',
                            style: TypeScale.body.copyWith(
                              color: t.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            vaultPath,
                            style: TypeScale.mono.copyWith(
                              color: t.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (index?.syncing ?? false)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.sm),
                        child: Text(
                          'Indexando o vault…',
                          style: TypeScale.caption.copyWith(
                            color: t.textSecondary,
                          ),
                        ),
                      ),
                    if (skipped.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.sm),
                        child: Text(
                          '${skipped.length} arquivo(s) ignorado(s) por não '
                          'poderem ser lidos: ${skipped.take(3).join(', ')}'
                          '${skipped.length > 3 ? '…' : ''}',
                          style: TypeScale.caption.copyWith(
                            color: const Color(0xFFE5484D),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.md),
                      child: MetalButton.secondary(
                        label: _rebuilding
                            ? 'Reconstruindo…'
                            : 'Reconstruir índice',
                        icon: LucideIcons.refreshCw,
                        expand: true,
                        onPressed: _rebuilding ? null : _rebuild,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.md),
                      child: MetalButton.secondary(
                        label: 'Esvaziar lixeira',
                        icon: LucideIcons.trash2,
                        expand: true,
                        onPressed: _emptyTrash,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.xxl),
                const SectionHeader('Sobre'),
                const SizedBox(height: Space.sm),
                const _Group(
                  children: [
                    SettingRow(
                      label: 'Lineable 0.1.0',
                      divider: false,
                      trailing: Icon(LucideIcons.waypoints, size: 16),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const new({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => MetalCard(
    padding: const EdgeInsets.symmetric(horizontal: Space.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}
