import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/app/app.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/data/vault/memory_vault_storage.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/graph/layout_engine.dart';
import 'package:lineable/features/space/space_graph.dart';
import 'package:lineable/features/space/space_previews.dart';
import 'package:material_ui/material_ui.dart';

/// A vault in a temp directory with an in-memory index, for tests that
/// check real files. Call from `setUp`, not inside `testWidgets`.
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

/// A fully in-memory vault: no real IO, so widget tests can await it inside
/// fake async.
Future<VaultService> openMemoryVault() async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return await VaultService.withStorage(
    storage: MemoryVaultStorage(),
    executor: NativeDatabase.memory(),
  );
}

/// Layout engines on the test isolate (fake async cannot drive isolates).
Future<LayoutEngine> localEngines({
  required int nodeCount,
  required Int32List edges,
  required GraphLayout layout,
  Float32List? warm,
}) async => LocalLayoutEngine(
  nodeCount: nodeCount,
  edges: edges,
  layout: layout,
  warm: warm,
);

/// Pumps the app on top of [service] and settles.
Future<void> pumpApp(WidgetTester tester, VaultService service) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        vaultServiceProvider.overrideWith((ref) => service),
        spacePreviewsProvider.overrideWith((ref) => null),
        engineFactoryProvider.overrideWithValue(localEngines),
      ],
      child: const LineableApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Pumps frames for a while without waiting for endless animations.
Future<void> pumpFor(WidgetTester tester, [int frames = 20]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Unmounts the app so drift stream subscriptions close inside the test.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(Duration.zero);
}
