// Renders key screens in light and dark theme into build/screens, with the
// real fonts, to eyeball the themes without a device.
// Run with: flutter test tool/render_screens_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/app/app.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/settings_controller.dart';
import 'package:lineable/data/sample_vault.dart';
import 'package:lineable/features/space/space_graph.dart';
import 'package:lineable/features/space/space_previews.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/test_vault.dart';

Future<void> _loadFonts() async {
  for (final (family, files) in [
    ('Inter', ['Inter.ttf', 'Inter-Italic.ttf']),
    ('InterTight', ['InterTight.ttf']),
    ('JetBrainsMono', ['JetBrainsMono.ttf']),
    ('Newsreader', ['Newsreader.ttf']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('assets/fonts/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
  // Icons come from the package font, resolved through the asset bundle.
  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(
      rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
    );
  await lucide.load();
}

Future<void> _shot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/screens/$name.png')..createSync(recursive: true);
    file.writeAsBytesSync(png!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('render ${mode.name}', (tester) async {
      await tester.runAsync(_loadFonts);
      final service = await tester.runAsync(openMemoryVault);
      await tester.runAsync(() async {
        await SampleVault.seed(service!.repository);
        await service.sync();
      });
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vaultServiceProvider.overrideWith((ref) => service!),
            spacePreviewsProvider.overrideWith((ref) => null),
            engineFactoryProvider.overrideWithValue(localEngines),
            settingsStoreProvider.overrideWithValue(
              SettingsStore(initial: AppSettings(themeMode: mode)),
            ),
          ],
          child: const LineableApp(),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await pumpFor(tester);
      await _shot(tester, '${mode.name}_home');

      await tester.tap(find.text('Viagem 2026').first);
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await pumpFor(tester, 10);
      }
      await _shot(tester, '${mode.name}_space');

      // The service is left open: closing drift under fake async can hang,
      // and the process ends right after.
      await unmount(tester);
    });
  }
}
