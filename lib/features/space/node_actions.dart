import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/common/note_picker.dart';
import 'package:lineable/features/common/vault_action.dart';
import 'package:lineable/features/note/note_sheets.dart';
import 'package:lineable/features/space/space_graph.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What can be done to a node of a Space graph (open, connect, Lines, look,
/// pin, trash), kept apart from the screen that hosts the graph.
class NodeActions {
  const new(this.context, this.ref, this.spacePath);

  final BuildContext context;
  final WidgetRef ref;

  /// Folder path of the Space showing the node.
  final String spacePath;

  Future<void> addToLine(GraphNode node) async {
    final service = await ref.read(vaultServiceProvider.future);
    final data = await service.queries.graph(spacePath);
    final manual = [
      for (final l in data?.lines ?? const <ResolvedLine>[])
        if (l.def.mode == LineMode.manual) l.def,
    ];
    if (!context.mounted) return;
    if (manual.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crie uma line manual neste espaço.')),
      );
      return;
    }
    final line = await showGlassSheet<LineDef>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('Adicionar à line'),
          for (final def in manual)
            SettingRow(
              label: def.title,
              trailing: def.nodes.contains(node.key)
                  ? const Icon(LucideIcons.check, size: 16)
                  : ColorDot(
                      color: parseHexColor(def.color) ?? context.tokens.accent,
                    ),
              onTap: () => Navigator.of(context).pop(def),
            ),
        ],
      ),
    );
    if (line == null || line.nodes.contains(node.key)) return;
    await service.repository.addToLine(line.path, node.key);
  }

  void open(GraphNode node) {
    if (isFolderNode(node)) {
      final route = node.kind == NodeKind.static
          ? Routes.folder(node.path)
          : Routes.space(node.path);
      context.push(route).ignore();
    } else {
      context.push(Routes.note(node.key)).ignore();
    }
  }

  Future<void> connectFrom(GraphNode node) async {
    final picked = await showGlassSheet<NoteSummary>(
      context,
      builder: (_) => NotePickerSheet(exclude: {node.key}),
    );
    if (picked == null) return;
    final service = await ref.read(vaultServiceProvider.future);
    await service.repository.connect(node.path, LinkRef(to: picked.id));
  }

  Future<void> disconnectFrom(GraphNode node) async {
    final service = await ref.read(vaultServiceProvider.future);
    final note = await service.repository.readNote(node.path);
    if (!context.mounted) return;
    if (note.meta.links.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sem conexões de canvas. Links [[ ]] se editam no texto.',
          ),
        ),
      );
      return;
    }
    final target = await showGlassSheet<String>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('Desconectar de'),
          for (final link in note.meta.links)
            SettingRow(
              label: link.label == null
                  ? link.to
                  : '${link.to} · ${link.label}',
              trailing: const Icon(LucideIcons.unlink, size: 16),
              onTap: () => Navigator.of(context).pop(link.to),
            ),
        ],
      ),
    );
    if (target != null) {
      await service.repository.disconnect(node.path, target);
    }
  }

  /// Long-press menu for a node.
  Future<void> menu(GraphNode node) =>
      runVaultAction(context, () => _menu(node));

  Future<void> _menu(GraphNode node) async {
    final isNote = node.kind == NodeKind.note;
    final action = await showGlassSheet<String>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(node.title),
          for (final (key, label, icon) in [
            ('open', 'Abrir', LucideIcons.arrowUpRight),
            if (isNote) ('connect', 'Conectar a…', LucideIcons.link2),
            if (isNote) ('disconnect', 'Desconectar…', LucideIcons.unlink),
            if (isNote) ('look', 'Formato e cor', LucideIcons.hexagon),
            if (isNote)
              ('line', 'Adicionar à line…', LucideIcons.gitCommitHorizontal),
            if (isNote) ('pin', 'Fixar / desafixar', LucideIcons.pin),
            ('trash', 'Mover para a lixeira', LucideIcons.trash2),
          ])
            SettingRow(
              label: label,
              trailing: Icon(icon, size: 16),
              onTap: () => Navigator.of(context).pop(key),
            ),
        ],
      ),
    );
    if (!context.mounted || action == null) return;
    switch (action) {
      case 'open':
        open(node);
      case 'connect':
        await connectFrom(node);
      case 'disconnect':
        await disconnectFrom(node);
      case 'line':
        await addToLine(node);
      case 'pin':
        final service = await ref.read(vaultServiceProvider.future);
        final note = await service.repository.readNote(node.path);
        final pinned = note.meta.properties['pinned'] == true;
        await service.repository.updateNote(
          node.path,
          set: pinned ? const {} : const {'pinned': true},
          remove: pinned ? const {'pinned'} : const {},
        );
      case 'trash':
        final service = await ref.read(vaultServiceProvider.future);
        if (!context.mounted) return;
        await trashWithUndo(
          context,
          service.repository,
          node.path,
          title: node.title,
          isFolder: !isNote,
        );
      case 'look':
        final service = await ref.read(vaultServiceProvider.future);
        final note = await service.repository.readNote(node.path);
        if (!context.mounted) return;
        final result = await showAppearanceSheet(
          context,
          shape: note.meta.shape,
          color: note.meta.color,
        );
        if (result == null) return;
        await service.repository.updateNote(
          node.path,
          set: {
            if (result.shape != null) 'shape': result.shape!.key,
            if (result.color != null) 'color': result.color,
          },
          remove: {
            if (result.shape == null) 'shape',
            if (result.color == null) 'color',
          },
        );
    }
  }
}
