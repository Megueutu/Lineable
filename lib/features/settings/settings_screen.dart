import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lineable/app/settings_controller.dart';
import 'package:lineable/design/components/app_background.dart';
import 'package:lineable/design/components/metal_text.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:material_ui/material_ui.dart';

class SettingsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.screen,
              vertical: Space.lg,
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Voltar',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 20,
                    color: t.textSecondary,
                  ),
                ),
              ),
              MetalText('Ajustes', style: TypeScale.display),
              const SizedBox(height: Space.xxl),
              Text(
                'APARÊNCIA',
                style: TypeScale.overline.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: Space.sm),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Escuro')),
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('Sistema'),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (s) => controller.setThemeMode(s.first),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Reduzir transparência', style: TypeScale.body),
                value: settings.reduceTransparency,
                onChanged: controller.setReduceTransparency,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Textura escovada', style: TypeScale.body),
                value: settings.brushedTexture,
                onChanged: controller.setBrushedTexture,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
