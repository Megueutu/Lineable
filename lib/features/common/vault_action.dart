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
