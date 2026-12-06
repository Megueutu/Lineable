import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:lineable/data/vault/vault_storage.dart';
import 'package:path/path.dart' as p;

/// [VaultStorage] backed by a directory on disk.
class FileVaultStorage implements VaultStorage {
  new(this.root);

  /// Absolute directory of the vault.
  final Directory root;

  static final _random = Random();

  String _abs(String path) {
    final normalized = normalizeVaultPath(path);
    return normalized.isEmpty
        ? root.path
        : p.joinAll([root.path, ...normalized.split('/')]);
  }

  String _rel(String absolute) =>
      p.split(p.relative(absolute, from: root.path)).join('/');

  @override
  Future<String> readText(String path) async {
    final file = File(_abs(path));
    if (!file.existsSync()) throw VaultException('not found: $path');
    return await file.readAsString();
  }

  @override
  Future<void> writeText(String path, String content) =>
      writeBytes(path, utf8.encode(content));

  @override
  Future<List<int>> readBytes(String path) async {
    final file = File(_abs(path));
    if (!file.existsSync()) throw VaultException('not found: $path');
    return await file.readAsBytes();
  }

  /// Writes to a temp file in the same folder, then renames over the target,
  /// so a crash never leaves a half-written note.
  @override
  Future<void> writeBytes(String path, List<int> bytes) async {
    final target = File(_abs(path));
    await target.parent.create(recursive: true);
    final temp = File(
      '${target.path}.${_random.nextInt(1 << 32).toRadixString(36)}.tmp',
    );
    try {
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(target.path);
    } on Object {
      if (temp.existsSync()) await temp.delete();
      rethrow;
    }
  }

  @override
  Future<bool> exists(String path) async =>
      FileSystemEntity.typeSync(_abs(path)) != FileSystemEntityType.notFound;

  @override
  Future<VaultEntry?> stat(String path) async {
    final abs = _abs(path);
    final stat = await FileStat.stat(abs);
    if (stat.type == FileSystemEntityType.notFound) return null;
    return VaultEntry(
      path: normalizeVaultPath(path),
      isDirectory: stat.type == FileSystemEntityType.directory,
      modified: stat.modified,
      size: stat.size,
    );
  }

  @override
  Future<List<VaultEntry>> list(String folder, {bool recursive = false}) async {
    final dir = Directory(_abs(folder));
    if (!dir.existsSync()) return const [];
    final entries = <VaultEntry>[];
    await for (final entity in dir.list(
      recursive: recursive,
      followLinks: false,
    )) {
      final rel = _rel(entity.path);
      if (rel.split('/').any((s) => s.startsWith('.')) ||
          rel.endsWith('.tmp')) {
        continue;
      }
      final stat = entity.statSync();
      entries.add(
        VaultEntry(
          path: rel,
          isDirectory: stat.type == FileSystemEntityType.directory,
          modified: stat.modified,
          size: stat.size,
        ),
      );
    }
    entries.sort((a, b) => a.path.compareTo(b.path));
    return entries;
  }

  @override
  Future<void> createFolder(String path) =>
      Directory(_abs(path)).create(recursive: true);

  @override
  Future<void> move(String from, String to) async {
    final source = _abs(from);
    final target = _abs(to);
    if (FileSystemEntity.typeSync(target) != FileSystemEntityType.notFound) {
      throw VaultException('target exists: $to');
    }
    await Directory(p.dirname(target)).create(recursive: true);
    final type = FileSystemEntity.typeSync(source);
    if (type == FileSystemEntityType.notFound) {
      throw VaultException('not found: $from');
    } else if (type == FileSystemEntityType.directory) {
      await Directory(source).rename(target);
    } else {
      await File(source).rename(target);
    }
  }

  @override
  Future<void> delete(String path) async {
    final abs = _abs(path);
    if (normalizeVaultPath(path).isEmpty) {
      throw const VaultException('refusing to delete the vault root');
    }
    final type = FileSystemEntity.typeSync(abs);
    if (type == FileSystemEntityType.directory) {
      await Directory(abs).delete(recursive: true);
    } else if (type != FileSystemEntityType.notFound) {
      await File(abs).delete();
    }
  }
}
