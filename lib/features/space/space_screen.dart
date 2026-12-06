import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/common/space_theme_scope.dart';
import 'package:lineable/features/create/create_action.dart';
import 'package:lineable/features/create/create_sheet.dart';
import 'package:lineable/features/folder/folder_widgets.dart';
import 'package:lineable/features/space/theme_sheet.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// How a Space is shown.
enum SpaceView { graph, list }

/// Espaço (`spec.md` §5.2), also used for Sub-espaços. The graph view lands
/// with the graph engine; the list view shows the same children.
class SpaceScreen extends ConsumerWidget {
  const new({required this.spaceId, super.key});

  /// Folder path of the Space.
  final String spaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SpaceThemeScope(
    path: spaceId,
    child: _SpaceBody(path: spaceId),
  );
}

class _SpaceBody extends ConsumerStatefulWidget {
  const new({required this.path});

  final String path;

  @override
  ConsumerState<_SpaceBody> createState() => _SpaceBodyState();
}

class _SpaceBodyState extends ConsumerState<_SpaceBody> {
  SpaceView _view = SpaceView.list;
  ChildSort _sort = ChildSort.name;

  FolderActions get _actions => FolderActions(ref, widget.path);

  Future<void> _more(FolderMeta meta) async {
    final action = await showGlassSheet<String>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (key, label, icon) in [
            ('theme', 'Tema do espaço', LucideIcons.palette),
            ('title', 'Renomear', LucideIcons.pencil),
            ('description', 'Editar descrição', LucideIcons.alignLeft),
            ('icon', 'Ícone', LucideIcons.smile),
            ('line', 'Nova line', LucideIcons.gitCommitHorizontal),
          ])
            SettingRow(
              label: label,
              trailing: Icon(icon, size: 16),
              onTap: () => Navigator.of(context).pop(key),
            ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'theme':
        final yaml = await showThemeSheet(
          context,
          own: meta.theme,
          isSubspace: meta.type == FolderType.subspace,
        );
        if (yaml != null) await _actions.setTheme(yaml);
      case 'title':
        await _actions.editTitle(context, meta.title);
      case 'description':
        await _actions.editDescription(context, meta.description);
      case 'icon':
        await _actions.editIcon(context, meta.icon);
      case 'line':
        await showCreateSheet(
          context,
          initialKind: CreateKind.line,
          folder: widget.path,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = ref.watch(folderProvider(widget.path)).value;
    final all = ref.watch(childrenProvider(widget.path)).value ?? const [];
    final lines = [
      for (final c in all)
        if (c.kind == 'line') c,
    ];
    final children = sortChildren([
      for (final c in all)
        if (c.kind != 'line') c,
    ], _sort);
    final crumbs = ref.watch(breadcrumbProvider(widget.path)).value ?? const [];
    return LineableScaffold(
      floating: _BottomBar(
        lines: lines,
        onCreate: () => showCreateSheet(context, folder: widget.path),
      ),
      body: Stack(
        children: [
          if (_view == SpaceView.list)
            _list(context, meta, children)
          else
            const Center(
              child: EmptyState(
                title: 'Grafo',
                message: 'A visualização em grafo está sendo montada.',
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Padding(
              padding: const EdgeInsets.all(Space.sm),
              child: GlassTopBar(
                title: meta?.title ?? '',
                subtitle: [
                  'Espaços',
                  ...crumbs.map((c) => c.$2),
                ].take(crumbs.length).join('  ›  '),
                onBack: () => context.pop(),
                actions: [
                  MetalSegmented<SpaceView>(
                    values: SpaceView.values,
                    selected: _view,
                    iconOf: (v) => v == SpaceView.graph
                        ? LucideIcons.waypoints
                        : LucideIcons.list,
                    tooltipOf: (v) => v == SpaceView.graph ? 'Grafo' : 'Lista',
                    onChanged: (v) => setState(() => _view = v),
                  ),
                  if (meta != null)
                    MetalIconButton(
                      icon: LucideIcons.ellipsis,
                      tooltip: 'Mais',
                      onPressed: () => _more(meta),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(
    BuildContext context,
    FolderMeta? meta,
    List<FolderChild> children,
  ) {
    final t = context.tokens;
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 92)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (meta != null && meta.description.isNotEmpty) ...[
                  Text(
                    meta.description,
                    style: TypeScale.body.copyWith(
                      color: t.textSecondary,
                      fontFamily: t.bodyFont,
                    ),
                  ),
                  const SizedBox(height: Space.lg),
                ],
                SectionHeader(
                  '${children.length} itens',
                  trailing: ChoiceChips<ChildSort>(
                    values: ChildSort.values,
                    labelOf: (s) => s.label,
                    selected: _sort,
                    onSelected: (s) => setState(() => _sort = s),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (children.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              title: 'Espaço vazio',
              message: 'Crie notas, pastas e sub-espaços com o botão +.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            sliver: SliverList.builder(
              itemCount: children.length,
              itemBuilder: (context, i) => ChildRow(
                child: children[i],
                divider: i < children.length - 1,
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 150)),
      ],
    );
  }
}

/// Floating bar: Line chips + metal "+" (`spec.md` §5.2).
class _BottomBar extends StatelessWidget {
  const new({required this.lines, required this.onCreate});

  final List<FolderChild> lines;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: 26,
      padding: const EdgeInsets.all(6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (lines.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width - 110,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final line in lines) ...[
                      LineChip(title: line.title, color: line.color),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
            ),
          MetalIconButton(
            icon: LucideIcons.plus,
            tooltip: 'Criar',
            primary: true,
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}
