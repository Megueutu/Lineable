import 'dart:convert';

import 'package:lineable/data/vault/vault_storage.dart';

/// In-memory [VaultStorage]: widget tests (no real IO inside fake async)
/// and previews. Behaves like the file implementation, including implicit
/// parent folders and hidden-entry skipping.
class MemoryVaultStorage implements VaultStorage {
  final _files = <String, ({List<int> bytes, DateTime modified})>{};
  final _folders = <String>{};
  int _clock = 0;

  DateTime _now() =>
      DateTime.fromMillisecondsSinceEpoch(1700000000000 + (_clock++) * 1000);

  void _ensureParents(String path) {
    final parts = path.split('/');
    for (var i = 1; i < parts.length; i++) {
      _folders.add(parts.sublist(0, i).join('/'));
    }
  }

  ({List<int> bytes, DateTime modified}) _file(String path) {
    final file = _files[normalizeVaultPath(path)];
    if (file == null) throw VaultException('not found: $path');
    return file;
  }

  @override
  Future<String> readText(String path) async => utf8.decode(_file(path).bytes);

  @override
  Future<List<int>> readBytes(String path) async => _file(path).bytes;

  @override
  Future<void> writeText(String path, String content) =>
      writeBytes(path, utf8.encode(content));

  @override
  Future<void> writeBytes(String path, List<int> bytes) async {
    final p = normalizeVaultPath(path);
    _ensureParents(p);
    _files[p] = (bytes: List.unmodifiable(bytes), modified: _now());
  }

  @override
  Future<bool> exists(String path) async {
    final p = normalizeVaultPath(path);
    return p.isEmpty || _files.containsKey(p) || _folders.contains(p);
  }

  @override
  Future<VaultEntry?> stat(String path) async {
    final p = normalizeVaultPath(path);
    final file = _files[p];
    if (file != null) {
      return VaultEntry(
        path: p,
        isDirectory: false,
        modified: file.modified,
        size: file.bytes.length,
      );
    }
    if (_folders.contains(p)) {
      return VaultEntry(
        path: p,
        isDirectory: true,
        modified: DateTime.fromMillisecondsSinceEpoch(0),
        size: 0,
      );
    }
    return null;
  }

  @override
  Future<List<VaultEntry>> list(String folder, {bool recursive = false}) async {
    final base = normalizeVaultPath(folder);
    final prefix = base.isEmpty ? '' : '$base/';
    bool visible(String path) {
      final rest = path.substring(prefix.length);
      if (!recursive && rest.contains('/')) return false;
      return !rest.split('/').any((s) => s.startsWith('.'));
    }

    return [
      for (final f in _folders)
        if (f.startsWith(prefix) && f != base && visible(f)) (await stat(f))!,
      for (final f in _files.keys)
        if (f.startsWith(prefix) && visible(f)) (await stat(f))!,
    ];
  }

  @override
  Future<void> createFolder(String path) async {
    final p = normalizeVaultPath(path);
    _ensureParents(p);
    _folders.add(p);
  }

  @override
  Future<void> move(String from, String to) async {
    final a = normalizeVaultPath(from);
    final b = normalizeVaultPath(to);
    if (await exists(b)) throw VaultException('exists: $to');
    if (_files.remove(a) case final file?) {
      _ensureParents(b);
      _files[b] = file;
      return;
    }
    if (!_folders.contains(a)) throw VaultException('not found: $from');
    String moved(String p) => b + p.substring(a.length);
    for (final key in _files.keys.where((k) => k.startsWith('$a/')).toList()) {
      _files[moved(key)] = _files.remove(key)!;
    }
    final folders = _folders.where((f) => f == a || f.startsWith('$a/'));
    for (final f in folders.toList()) {
      _folders
        ..remove(f)
        ..add(moved(f));
    }
    _ensureParents(b);
  }

  @override
  Future<void> delete(String path) async {
    final p = normalizeVaultPath(path);
    _files
      ..remove(p)
      ..removeWhere((k, _) => k.startsWith('$p/'));
    _folders.removeWhere((f) => f == p || f.startsWith('$p/'));
  }
}
