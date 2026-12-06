/// Domain models for vault entries (`spec.md` §3).
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'models.freezed.dart';

/// Node shapes available to notes and folders (`spec.md` §3.7).
enum NodeShape {
  circle('circle'),
  roundedSquare('rounded-square'),
  hexagon('hexagon'),
  diamond('diamond'),
  triangle('triangle'),
  star('star');

  new(this.key);

  /// Value used in frontmatter.
  final String key;

  static NodeShape? parse(Object? value) {
    for (final shape in values) {
      if (shape.key == value) return shape;
    }
    return null;
  }
}

/// Kinds of nodes drawn in a Space graph.
enum NodeKind { note, static, subspace, reference }

/// Folder types stored in `_meta.md` (`type:`).
enum FolderType {
  space('space'),
  subspace('subspace'),
  static('static');

  new(this.key);

  final String key;

  static FolderType? parse(Object? value) {
    for (final type in values) {
      if (type.key == value) return type;
    }
    return null;
  }
}

/// Graph layouts (`layout:` in `_meta.md`).
enum GraphLayout {
  force('force'),
  tree('tree'),
  radial('radial');

  new(this.key);

  final String key;

  static GraphLayout parse(Object? value) {
    for (final layout in values) {
      if (layout.key == value) return layout;
    }
    return GraphLayout.force;
  }
}

/// Direction of a drawn connection.
enum LinkDirection {
  none,
  out,
  into;

  static LinkDirection parse(Object? value) => switch (value) {
    'out' => LinkDirection.out,
    'in' => LinkDirection.into,
    _ => LinkDirection.none,
  };

  String? get key => switch (this) {
    LinkDirection.none => null,
    LinkDirection.out => 'out',
    LinkDirection.into => 'in',
  };
}

/// A connection drawn on the canvas, stored in the source note's `links:`.
@freezed
abstract class LinkRef with _$LinkRef {
  const factory({
    required String to,
    @Default(LinkDirection.none) LinkDirection dir,
    String? label,
  }) = _LinkRef;
}

/// A `[[target|alias]]` occurrence in a note body.
@freezed
abstract class WikiLink with _$WikiLink {
  const factory({required String target, String? alias}) = _WikiLink;
}

/// Metadata of a note, as read from its frontmatter.
@freezed
abstract class NoteMeta with _$NoteMeta {
  const factory({
    /// File name without `.md`; the stable id.
    required String id,

    /// Vault-relative path of the file.
    required String path,

    /// Vault-relative path of the folder ("home") holding the file.
    required String folder,
    required String title,
    String? icon,
    String? banner,
    String? avatar,
    NodeShape? shape,
    String? color,
    @Default(<String>[]) List<String> tags,
    String? date,
    @Default(<LinkRef>[]) List<LinkRef> links,

    /// Free properties (any non-reserved key).
    @Default(<String, Object?>{}) Map<String, Object?> properties,
  }) = _NoteMeta;
}

/// Per-Space theme overrides (`theme:` in `_meta.md`).
@freezed
abstract class SpaceTheme with _$SpaceTheme {
  const factory({
    String? accent,
    String? headingFont,
    String? bodyFont,
    String? background,
    @Default(<String>[]) List<String> linePalette,
  }) = _SpaceTheme;

  const new _();

  /// Values of this theme win; missing ones come from [parent] (inheritance).
  SpaceTheme inheritFrom(SpaceTheme parent) => SpaceTheme(
    accent: accent ?? parent.accent,
    headingFont: headingFont ?? parent.headingFont,
    bodyFont: bodyFont ?? parent.bodyFont,
    background: background ?? parent.background,
    linePalette: linePalette.isNotEmpty ? linePalette : parent.linePalette,
  );
}

/// Metadata of a folder, as read from its `_meta.md`.
@freezed
abstract class FolderMeta with _$FolderMeta {
  const factory({
    /// Vault-relative folder path (also its id).
    required String path,
    required FolderType type,
    required String title,
    String? icon,
    String? banner,
    @Default(GraphLayout.force) GraphLayout layout,
    @Default(<NodeKind, NodeShape>{}) Map<NodeKind, NodeShape> shapes,
    @Default(SpaceTheme()) SpaceTheme theme,
    @Default('') String description,
  }) = _FolderMeta;
}

enum LineMode { manual, auto }

/// A Line definition (`*.line.md`).
@freezed
abstract class LineDef with _$LineDef {
  const factory({
    required String id,
    required String path,
    required String folder,
    required String title,
    String? color,
    @Default(LineMode.manual) LineMode mode,

    /// Manual Lines: ordered note ids.
    @Default(<String>[]) List<String> nodes,

    /// `manual`, `date` or a property key.
    @Default('manual') String sort,

    /// Auto Lines: property/tag equality filter (`{tag: x}`).
    @Default(<String, Object?>{}) Map<String, Object?> filter,
    @Default('') String description,
  }) = _LineDef;
}
