import 'dart:async';

import 'package:lineable/data/vault/vault_repository.dart';
import 'package:lineable/data/vault/vault_storage.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/note/markdown_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Editing session of one open note: owns the body controller, saves the
/// body with a debounce and applies frontmatter edits. Writes are
/// serialized so the file is never written twice at once.
class NoteSession extends ChangeNotifier {
  new({
    required this.repository,
    required this.path,
    required LoadedNote note,
    this.debounce = const Duration(milliseconds: 500),
  }) : _meta = note.meta,
       broken = note.broken,
       _savedBody = note.body,
       body = MarkdownEditingController(text: note.body) {
    body.addListener(_onBodyChanged);
  }

  final VaultRepository repository;
  final String path;
  final Duration debounce;
  final MarkdownEditingController body;

  /// Invalid frontmatter: the body holds the whole file, saved verbatim,
  /// and frontmatter edits are disabled until the YAML is fixed.
  final bool broken;

  NoteMeta _meta;
  String _savedBody;
  Object? _saveError;
  bool _closed = false;

  /// Last write failure (shown as "não salvo" with a retry); null when ok.
  Object? get saveError => _saveError;
  Timer? _timer;
  Future<void> _queue = Future.value();
  bool _disposed = false;

  NoteMeta get meta => _meta;

  /// Whether typed text is waiting to be written.
  bool get hasPendingChanges => body.text != _savedBody;

  void _onBodyChanged() {
    if (_closed || !hasPendingChanges) return;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(flush()));
  }

  Future<void> _enqueue(Future<void> Function() job) {
    final next = _queue.then((_) => job());
    _queue = next.catchError((Object _) {});
    return next;
  }

  /// Writes pending body changes now. Failures are kept in [saveError]
  /// (and listeners notified) instead of escaping as zone errors.
  Future<void> flush() {
    _timer?.cancel();
    return _enqueue(() async {
      final text = body.text;
      if (text == _savedBody) return;
      try {
        if (broken) {
          await repository.writeRaw(path, text);
        } else {
          await repository.updateNote(path, body: text);
        }
        _savedBody = text;
        _setError(null);
      } on Exception catch (e) {
        _setError(e);
      }
    });
  }

  void _setError(Object? error) {
    if (identical(error, _saveError)) return;
    _saveError = error;
    if (!_disposed) notifyListeners();
  }

  /// Stops autosaving and waits for in-flight writes. With [discard], pending
  /// text is dropped (the note is about to be deleted); otherwise flushed.
  Future<void> close({bool discard = false}) async {
    _timer?.cancel();
    if (!discard) await flush();
    _closed = true;
    await _queue;
  }

  /// Applies frontmatter edits (format-preserving) and reloads the metadata.
  Future<void> updateMeta({
    Map<String, Object?> set = const {},
    Set<String> remove = const {},
  }) => _enqueue(() async {
    if (broken) {
      throw const VaultException(
        'Frontmatter inválido: corrija o YAML no texto da nota.',
      );
    }
    await repository.updateNote(path, set: set, remove: remove);
    final loaded = await repository.readNote(path);
    _meta = loaded.meta;
    if (!_disposed) notifyListeners();
  });

  Future<void> setTitle(String title) {
    final clean = title.trim();
    if (clean.isEmpty || clean == _meta.title) return Future.value();
    return updateMeta(set: {'title': clean});
  }

  Future<void> addTag(String tag) {
    final clean = tag.trim().replaceFirst(RegExp('^#'), '');
    if (clean.isEmpty || _meta.tags.contains(clean)) return Future.value();
    return updateMeta(
      set: {
        'tags': [..._meta.tags, clean],
      },
    );
  }

  Future<void> removeTag(String tag) {
    final tags = [..._meta.tags]..remove(tag);
    return tags.isEmpty
        ? updateMeta(remove: {'tags'})
        : updateMeta(set: {'tags': tags});
  }

  Future<void> setProperty(String key, Object? value) =>
      updateMeta(set: {key.trim(): value});

  Future<void> removeProperty(String key) => updateMeta(remove: {key});

  /// Imports [bytes] into `_assets/` and stores it as banner or avatar.
  Future<void> setImage(String key, String name, List<int> bytes) async {
    final asset = await repository.importAsset(name, bytes);
    await updateMeta(set: {key: asset});
  }

  @override
  void dispose() {
    _disposed = true;
    if (!_closed && hasPendingChanges) unawaited(flush());
    _timer?.cancel();
    body
      ..removeListener(_onBodyChanged)
      ..dispose();
    super.dispose();
  }
}
