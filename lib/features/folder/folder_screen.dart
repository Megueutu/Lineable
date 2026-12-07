import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/common/document_header.dart';
import 'package:lineable/features/common/space_theme_scope.dart';
import 'package:lineable/features/common/vault_action.dart';
import 'package:lineable/features/create/create_sheet.dart';
import 'package:lineable/features/folder/folder_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Pasta Estática (`spec.md` §5.4): note-like header, description from
/// `_meta.md`, sortable list of children and "Criar aqui".
class FolderScreen extends ConsumerWidget {
  const new({required this.folderId, super.key});

  /// Folder path.
  final String folderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SpaceThemeScope(
    path: folderId,
    child: _FolderView(path: folderId),
  );
}

class _FolderView extends ConsumerStatefulWidget {
  const new({required this.path});

  final String path;

  @override
  ConsumerState<_FolderView> createState() => _FolderViewState();
}

class _FolderViewState extends ConsumerState<_FolderView> {
  ChildSort _sort = ChildSort.name;

  FolderActions get _actions => FolderActions(ref, widget.path);

  Future<void> _more(FolderMeta meta) =>
      runVaultAction(context, () => _moreImpl(meta));

  Future<void> _moreImpl(FolderMeta meta) async {
    final action = await showGlassSheet<String>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (key, label, icon) in [
            ('title', 'Renomear', LucideIcons.pencil),
            ('description', 'Editar descrição', LucideIcons.alignLeft),
            ('icon', 'Ícone', LucideIcons.smile),
            ('banner', 'Banner', LucideIcons.image),
            if (meta.banner != null)
              ('no-banner', 'Remover banner', LucideIcons.imageOff),
            ('trash', 'Mover para a lixeira', LucideIcons.trash2),
          ])
            SettingRow(
              label: label,
              trailing: Icon(icon, size: 16),
              onTap: () => Navigator.of(context).pop(key),
            ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'title':
        await _actions.editTitle(context, meta.title);
      case 'description':
        await _actions.editDescription(context, meta.description);
      case 'icon':
        await _actions.editIcon(context, meta.icon);
      case 'banner':
        await _actions.pickBanner();
      case 'no-banner':
        await _actions.removeBanner();
      case 'trash':
        final service = await ref.read(vaultServiceProvider.future);
        if (!mounted) return;
        final trashed = await trashWithUndo(
          context,
          service.repository,
          widget.path,
          title: meta.title,
          isFolder: true,
        );
        if (trashed && mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final meta = ref.watch(folderProvider(widget.path)).value;
    final children = sortChildren(
      ref.watch(childrenProvider(widget.path)).value ?? const [],
      _sort,
    );
    final crumbs = ref.watch(breadcrumbProvider(widget.path)).value ?? const [];
    return LineableScaffold(
      floating: CreatePill(
        label: 'Criar aqui',
        icon: LucideIcons.plus,
        onPressed: () => showCreateSheet(context, folder: widget.path),
      ),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: DocumentHeader(
                  banner: meta?.banner,
                  onIconTap: meta == null
                      ? null
                      : () => _actions.editIcon(context, meta.icon),
                  icon: meta?.icon != null
                      ? Text(meta!.icon!, style: const TextStyle(fontSize: 26))
                      : const Icon(
                          LucideIcons.folder,
                          size: 22,
                          color: Color(0xFF1A1B1E),
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meta?.title ?? '',
                        style: TypeScale.titleL.copyWith(
                          fontSize: 30,
                          height: 1.2,
                          fontFamily: t.headingFont,
                          color: t.textPrimary,
                        ),
                      ),
                      if (meta != null && meta.description.isNotEmpty) ...[
                        const SizedBox(height: Space.md),
                        Text(
                          meta.description,
                          style: TypeScale.bodyL.copyWith(
                            color: t.textSecondary,
                            fontFamily: t.bodyFont,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    '${children.length} itens',
                    trailing: ChoiceChips<ChildSort>(
                      values: ChildSort.values,
                      labelOf: (s) => s.label,
                      selected: _sort,
                      onSelected: (s) => setState(() => _sort = s),
                    ),
                  ),
                ),
              ),
              if (children.isEmpty)
                const SliverToBoxAdapter(
                  child: EmptyState(
                    title: 'Pasta vazia',
                    message: 'Toque em Criar aqui para adicionar notas.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  sliver: SliverList.builder(
                    itemCount: children.length,
                    itemBuilder: (context, i) => ChildRow(
                      child: children[i],
                      divider: i < children.length - 1,
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 140)),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Padding(
              padding: const EdgeInsets.all(Space.sm),
              child: GlassTopBar(
                title: meta?.title ?? '',
                subtitle: crumbs.map((c) => c.$2).join('  ›  '),
                onBack: () => context.pop(),
                actions: [
                  if (meta != null)
                    MetalIconButton(
                      icon: LucideIcons.ellipsis,
                      tooltip: 'Mais',
                      onPressed: () => _more(meta),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
