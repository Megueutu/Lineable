import 'package:lineable/app/router.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/models.dart';

enum CreateKind {
  note('Nota'),
  space('Espaço'),
  line('Line');

  new(this.label);
  final String label;
}

/// What the Criar sheet asks for.
class CreateRequest {
  const new({
    required this.kind,
    required this.title,
    this.folder = '',
    this.connectTo,
    this.color,
    this.layout = GraphLayout.force,
  });

  final CreateKind kind;
  final String title;

  /// "Salvar em": '' is the vault root (loose notes / new root Space).
  final String folder;

  /// Note id to link the new note to.
  final String? connectTo;

  /// Line color.
  final String? color;

  /// Layout for new Spaces.
  final GraphLayout layout;
}

/// Creates the entry and returns the route that shows it.
Future<String> createEntry(VaultService service, CreateRequest request) async {
  final repo = service.repository;
  final title = request.title.trim();
  switch (request.kind) {
    case CreateKind.note:
      final path = await repo.createNote(
        folder: request.folder,
        title: title,
        links: [if (request.connectTo != null) LinkRef(to: request.connectTo!)],
      );
      return Routes.note(idOfNotePath(path));
    case CreateKind.space:
      final path = await repo.createFolder(
        parent: request.folder,
        type: request.folder.isEmpty ? FolderType.space : FolderType.subspace,
        title: title,
      );
      if (request.layout != GraphLayout.force) {
        await repo.updateFolder(path, set: {'layout': request.layout.key});
      }
      return Routes.space(path);
    case CreateKind.line:
      await repo.createLine(
        folder: request.folder,
        title: title,
        color: request.color,
      );
      return Routes.space(request.folder);
  }
}
