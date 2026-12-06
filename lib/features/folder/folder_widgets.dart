import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/format.dart';
import 'package:lineable/design/node_shapes.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/note/note_sheets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// How children of a folder are ordered.
enum ChildSort {
  name('Nome'),
  recent('Recentes');

  new(this.label);
  final String label;
}

/// Sorts keeping folders first, then Lines, then notes.
List<FolderChild> sortChildren(List<FolderChild> children, ChildSort sort) {
  int rank(FolderChild c) => switch (c.kind) {
    'folder' => 0,
    'line' => 1,
    _ => 2,
  };
  return [...children]..sort((a, b) {
    final byKind = rank(a).compareTo(rank(b));
    if (byKind != 0) return byKind;
    return switch (sort) {
      ChildSort.name => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      ChildSort.recent => b.updatedAt.compareTo(a.updatedAt),
    };
  });
}

/// Opens a folder child: Spaces/Sub-spaces as graphs, static folders as
/// lists, notes in the editor, Lines in their Space.
void openChild(BuildContext context, FolderChild child) {
  final route = switch (child.kind) {
    'folder' when child.folderType == FolderType.static => Routes.folder(
      child.path,
    ),
    'folder' => Routes.space(child.path),
    'line' => Routes.space(folderOf(child.path)),
    _ => Routes.note(idOfNotePath(child.path)),
  };
  context.push(route).ignore();
}

/// Row for a folder child in list views.
class ChildRow extends StatelessWidget {
  const new({required this.child, super.key, this.divider = true});

  final FolderChild child;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = parseHexColor(child.color);
    final (Widget icon, String subtitle) = switch (child.kind) {
      'folder' when child.folderType == FolderType.static => (
        Icon(LucideIcons.folder, size: 15, color: t.textSecondary),
        'Pasta · ${plural(child.childCount, 'item', 'itens')}',
      ),
      'folder' => (
        NodeShapeIcon(shape: NodeShape.hexagon, color: t.accent, size: 13),
        'Sub-espaço · ${plural(child.childCount, 'item', 'itens')}',
      ),
      'line' => (ColorDot(color: color ?? t.accent, size: 10), 'Line'),
      _ => (
        NodeShapeIcon(
          shape: NodeShape.circle,
          color: color ?? t.textSecondary,
          size: 11,
        ),
        relativeTime(child.updatedAt),
      ),
    };
    return Semantics(
      button: true,
      label: child.title,
      child: Pressable(
        onTap: () => openChild(context, child),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: divider
              ? BoxDecoration(
                  border: Border(bottom: BorderSide(color: t.borderSubtle)),
                )
              : null,
          child: Row(
            children: [
              IconTile(
                child: child.icon != null
                    ? Text(child.icon!, style: const TextStyle(fontSize: 16))
                    : icon,
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      child.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TypeScale.body.copyWith(
                        color: t.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TypeScale.caption.copyWith(color: t.textTertiary),
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.chevronRight, size: 16, color: t.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Edits of a folder's `_meta.md` shared by the Space and folder screens.
class FolderActions {
  const new(this.ref, this.path);

  final WidgetRef ref;
  final String path;

  Future<void> _update({
    Map<String, Object?> set = const {},
    Set<String> remove = const {},
    String? description,
  }) async {
    final service = await ref.read(vaultServiceProvider.future);
    await service.repository.updateFolder(
      path,
      set: set,
      remove: remove,
      description: description,
    );
  }

  Future<void> editTitle(BuildContext context, String current) async {
    final value = await showTextSheet(
      context,
      title: 'Título',
      initial: current,
    );
    if (value != null && value.isNotEmpty && value != current) {
      await _update(set: {'title': value});
    }
  }

  Future<void> editDescription(BuildContext context, String current) async {
    final value = await showTextSheet(
      context,
      title: 'Descrição',
      initial: current,
      hint: 'Sobre o que é esta pasta',
    );
    if (value != null && value != current) {
      await _update(description: value.isEmpty ? '' : '\n$value\n');
    }
  }

  Future<void> editIcon(BuildContext context, String? current) async {
    final value = await showTextSheet(
      context,
      title: 'Ícone',
      initial: current ?? '',
      hint: 'Um emoji, ex.: 🧭',
      removeLabel: current == null ? null : 'Remover',
    );
    if (value == null) return;
    await (value.isEmpty
        ? _update(remove: {'icon'})
        : _update(set: {'icon': value}));
  }

  Future<void> pickBanner() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2400,
    );
    if (file == null) return;
    final service = await ref.read(vaultServiceProvider.future);
    final asset = await service.repository.importAsset(
      file.name,
      await file.readAsBytes(),
    );
    await _update(set: {'banner': asset});
  }

  Future<void> removeBanner() => _update(remove: {'banner'});

  /// Writes the whole `theme:` map (empty map removes it).
  Future<void> setTheme(Map<String, Object?> theme) => theme.isEmpty
      ? _update(remove: {'theme'})
      : _update(set: {'theme': theme});

  Future<void> setLayout(GraphLayout layout) =>
      _update(set: {'layout': layout.key});
}
