/// Single entry point for file access (`spec.md` §3.1). Swapping the vault
/// location (e.g. a user-picked folder via SAF) means a new implementation of
/// this interface only.
library;

/// Metadata of a vault entry. Paths are POSIX-style and relative to the vault
/// root (`viagem-2026/ano-novo-chines.md`).
class VaultEntry {
  const new({
    required this.path,
    required this.isDirectory,
    required this.modified,
    required this.size,
  });

  final String path;
  final bool isDirectory;
  final DateTime modified;
  final int size;

  @override
  String toString() => 'VaultEntry($path${isDirectory ? '/' : ''})';
}

/// Raised for invalid paths or missing entries.
class VaultException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => 'VaultException: $message';
}

abstract interface class VaultStorage {
  /// Reads a UTF-8 text file.
  Future<String> readText(String path);

  /// Writes a UTF-8 text file atomically, creating parent folders.
  Future<void> writeText(String path, String content);

  /// Reads a binary file (assets).
  Future<List<int>> readBytes(String path);

  /// Writes a binary file atomically, creating parent folders.
  Future<void> writeBytes(String path, List<int> bytes);

  Future<bool> exists(String path);

  Future<VaultEntry?> stat(String path);

  /// Lists entries under [folder] ('' for the root). Hidden entries
  /// (starting with `.`) are skipped.
  Future<List<VaultEntry>> list(String folder, {bool recursive = false});

  Future<void> createFolder(String path);

  /// Moves a file or folder. Fails if [to] exists.
  Future<void> move(String from, String to);

  /// Deletes a file or folder (recursively).
  Future<void> delete(String path);
}

/// Normalizes and validates a vault-relative path.
///
/// Rejects absolute paths, `..` segments and backslashes so callers can never
/// escape the vault root.
String normalizeVaultPath(String path) {
  if (path.contains(r'\')) throw VaultException('backslash in path: $path');
  if (path.startsWith('/')) throw VaultException('absolute path: $path');
  final segments = <String>[];
  for (final segment in path.split('/')) {
    if (segment.isEmpty || segment == '.') continue;
    if (segment == '..') throw VaultException('parent segment in path: $path');
    segments.add(segment);
  }
  return segments.join('/');
}
