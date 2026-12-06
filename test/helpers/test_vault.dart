import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/app/app.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:material_ui/material_ui.dart';

/// A vault in a temp directory with an in-memory index. Call from `setUp`
/// (real async zone), not inside `testWidgets`.
Future<VaultService> openTestVault() async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final dir = await Directory.systemTemp.createTemp('lineable_test_');
  addTearDown(() async {
    try {
      await dir.delete(recursive: true);
    } on FileSystemException {
      // Windows may still hold a handle; the OS cleans temp eventually.
    }
  });
  return await VaultService.open(root: dir, executor: NativeDatabase.memory());
}

/// Pumps the app on top of [service] and settles.
Future<void> pumpApp(WidgetTester tester, VaultService service) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [vaultServiceProvider.overrideWith((ref) => service)],
      child: const LineableApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Unmounts the app so drift stream subscriptions close inside the test.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(Duration.zero);
}
