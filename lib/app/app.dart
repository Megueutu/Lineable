import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/app/settings_controller.dart';
import 'package:lineable/design/theme.dart';
import 'package:lineable/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

class LineableApp extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<LineableApp> createState() => _LineableAppState();
}

class _LineableAppState extends ConsumerState<LineableApp> {
  late final GoRouter _router = buildRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  ThemeData _theme(Brightness brightness, AppSettings settings) {
    final theme = buildTheme(brightness);
    final tokens = theme.extension<LineableTokens>()!;
    return theme.copyWith(
      extensions: [
        tokens.copyWith(
          brushedTexture:
              tokens.brushedTexture &&
              settings.brushedTexture &&
              !settings.reduceTransparency,
          reduceTransparency: settings.reduceTransparency,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp.router(
      title: 'Lineable',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light, settings),
      darkTheme: _theme(Brightness.dark, settings),
      themeMode: settings.themeMode,
      routerConfig: _router,
    );
  }
}
