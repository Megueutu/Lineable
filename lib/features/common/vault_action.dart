import 'package:lineable/data/vault/vault_repository.dart';
import 'package:material_ui/material_ui.dart';

/// Runs a vault mutation from the UI; failures become a SnackBar instead of
/// an unhandled error (errors are explained, never silent).
Future<void> runVaultAction(
  BuildContext context,
  Future<void> Function() action, {
  String failure = 'Não foi possível salvar a alteração.',
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    await action();
  } on Exception catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text('$failure\n$e')));
  }
}

/// Moves [path] to the vault trash and offers "Desfazer" in a SnackBar.
/// Folders ask for confirmation first since everything inside goes too.
/// Returns whether the entry was trashed.
Future<bool> trashWithUndo(
  BuildContext context,
  VaultRepository repository,
  String path, {
  required String title,
  bool isFolder = false,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (isFolder) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mover para a lixeira?'),
        content: Text('"$title" e tudo o que está dentro irão para a lixeira.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Mover'),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
  }
  try {
    final trashed = await repository.trashEntry(path);
    messenger?.showSnackBar(
      SnackBar(
        content: Text('"$title" foi para a lixeira.'),
        action: SnackBarAction(
          label: 'Desfazer',
          onPressed: () {
            repository.restoreEntry(trashed, path).catchError((Object e) {
              messenger.showSnackBar(
                SnackBar(content: Text('Não foi possível restaurar.\n$e')),
              );
            }).ignore();
          },
        ),
      ),
    );
    return true;
  } on Exception catch (e) {
    messenger?.showSnackBar(
      SnackBar(content: Text('Não foi possível excluir.\n$e')),
    );
    return false;
  }
}
