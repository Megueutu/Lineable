import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/vault/memory_vault_storage.dart';
import 'package:lineable/data/vault/vault_repository.dart';
import 'package:lineable/features/note/note_session.dart';

/// Runs [future] to completion inside fake time (memory storage only needs
/// microtasks), returning its value.
T _await<T>(FakeAsync async, Future<T> future) {
  T? value;
  Object? error;
  var done = false;
  unawaited(
    future.then(
      (v) {
        value = v;
        done = true;
      },
      onError: (Object e) {
        error = e;
        done = true;
      },
    ),
  );
  async.flushMicrotasks();
  if (error case final e?) fail('future failed: $e');
  expect(done, isTrue, reason: 'future did not complete');
  return value as T;
}

void main() {
  late MemoryVaultStorage storage;
  late VaultRepository repo;

  ({NoteSession session, String path}) open(
    FakeAsync async, {
    Duration debounce = const Duration(milliseconds: 500),
  }) {
    storage = MemoryVaultStorage();
    repo = VaultRepository(storage);
    final path = _await(
      async,
      repo.createNote(folder: '', title: 'Pequim', body: 'Oi'),
    );
    final session = NoteSession(
      repository: repo,
      path: path,
      note: _await(async, repo.readNote(path)),
      debounce: debounce,
    );
    return (session: session, path: path);
  }

  test('saves the body after the debounce, once', () {
    fakeAsync((async) {
      final (:session, :path) = open(async);
      session.body.text = 'Oi\n\n## Roteiro';
      session.body.text = 'Oi\n\n## Roteiro\n- [[ano-novo]]';
      expect(session.hasPendingChanges, isTrue);

      async.elapse(const Duration(milliseconds: 400));
      expect(_await(async, storage.readText(path)), endsWith('Oi'));

      async.elapse(const Duration(milliseconds: 200));
      final saved = _await(async, storage.readText(path));
      expect(saved, contains('title: Pequim'));
      expect(saved, endsWith('- [[ano-novo]]'));
      expect(session.hasPendingChanges, isFalse);
      session.dispose();
      async.flushMicrotasks();
    });
  });

  test('typing keeps pushing the save back', () {
    fakeAsync((async) {
      final (:session, :path) = open(async);
      for (var i = 0; i < 5; i++) {
        session.body.text = 'Oi $i';
        async.elapse(const Duration(milliseconds: 300));
      }
      expect(_await(async, storage.readText(path)), endsWith('Oi'));
      async.elapse(const Duration(milliseconds: 500));
      expect(_await(async, storage.readText(path)), endsWith('Oi 4'));
      session.dispose();
      async.flushMicrotasks();
    });
  });

  test('frontmatter edits keep the body and reload meta', () {
    fakeAsync((async) {
      final (:session, :path) = open(async);
      _await(async, session.setTitle('Pequim 2026'));
      _await(async, session.addTag('china'));
      _await(async, session.addTag('#viagem'));
      _await(async, session.setProperty('nota', 5));
      expect(session.meta.title, 'Pequim 2026');
      expect(session.meta.tags, ['china', 'viagem']);
      expect(session.meta.properties['nota'], 5);
      _await(async, session.removeTag('china'));
      _await(async, session.removeProperty('nota'));
      expect(session.meta.tags, ['viagem']);
      expect(session.meta.properties.containsKey('nota'), isFalse);
      expect(_await(async, storage.readText(path)), endsWith('Oi'));
      session.dispose();
      async.flushMicrotasks();
    });
  });

  test('dispose flushes pending text', () {
    fakeAsync((async) {
      final (:session, :path) = open(async);
      session
        ..body.text = 'Mudou'
        ..dispose();
      async.flushMicrotasks();
      expect(_await(async, storage.readText(path)), endsWith('Mudou'));
    });
  });
}
