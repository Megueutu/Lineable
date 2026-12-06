import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lineable/app/app.dart';
import 'package:lineable/app/settings_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final support = await getApplicationSupportDirectory();
  final settings = SettingsStore.load(
    File(p.join(support.path, 'settings.json')),
  );
  runApp(
    ProviderScope(
      overrides: [settingsStoreProvider.overrideWithValue(settings)],
      child: const LineableApp(),
    ),
  );
}
