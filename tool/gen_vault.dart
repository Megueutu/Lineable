// Generates a synthetic vault: dart run tool/gen_vault.dart <dir> [notes] [spaces]
import 'dart:io';

import 'package:lineable/data/synthetic_vault.dart';
import 'package:lineable/data/vault/file_vault_storage.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln(
      'usage: dart run tool/gen_vault.dart <dir> [notes=1000] [spaces=5]',
    );
    exit(64);
  }
  final dir = Directory(args[0])..createSync(recursive: true);
  final notes = args.length > 1 ? int.parse(args[1]) : 1000;
  final spaces = args.length > 2 ? int.parse(args[2]) : 5;
  final watch = Stopwatch()..start();
  await SyntheticVault(
    notes: notes,
    spaces: spaces,
  ).writeTo(FileVaultStorage(dir));
  stdout.writeln(
    'wrote $notes notes in $spaces spaces to ${dir.path} (${watch.elapsedMilliseconds} ms)',
  );
}
