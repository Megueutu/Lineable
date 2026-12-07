import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/node_shapes.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/line/line_data.dart';
import 'package:lineable/features/note/note_session.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Notes linked to and from this one, grouped by direction.
class NoteConnections extends ConsumerWidget {
  const new({super.key, required this.path, required this.onAdd});

  final String path;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final connections = ref.watch(connectionsProvider(path)).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Conexões',
          trailing: MetalIconButton(
            icon: LucideIcons.plus,
            tooltip: 'Conectar nota',
            size: 34,
            onPressed: onAdd,
          ),
        ),
        const SizedBox(height: Space.sm),
        if (connections.isEmpty)
          Text(
            'Sem conexões. Use [[ no texto ou o botão +.',
            style: TypeScale.caption.copyWith(color: t.textTertiary),
          ),
        for (final c in connections)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: MetalCard(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.md,
                vertical: Space.md,
              ),
              semanticLabel: c.note.title,
              onTap: () => context.push(Routes.note(c.note.id)),
              child: Row(
                children: [
                  NodeShapeIcon(
                    shape: c.note.shape ?? NodeShape.circle,
                    color: parseHexColor(c.note.color) ?? t.textSecondary,
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Text(
                      c.note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TypeScale.body.copyWith(color: t.textPrimary),
                    ),
                  ),
                  Text(
                    c.relation,
                    style: TypeScale.caption.copyWith(color: t.textTertiary),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Previous/next along a Line, in its color (`spec.md` §5.3).
class NoteLineNav extends ConsumerWidget {
  const new({super.key, required this.linePath, required this.noteId});

  final String linePath;
  final String noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final line = ref.watch(lineProvider(linePath)).value;
    if (line == null) return const SizedBox.shrink();
    final t = context.tokens;
    final notes = line.def.sort == 'date' ? byDate(line.notes) : line.notes;
    final i = notes.indexWhere((n) => n.id == noteId);
    if (i < 0) return const SizedBox.shrink();
    final color = parseHexColor(line.def.color) ?? t.accent;
    final prev = i > 0 ? notes[i - 1] : null;
    final next = i < notes.length - 1 ? notes[i + 1] : null;
    void go(NoteSummary note) =>
        context.pushReplacement(Routes.note(note.id, line: linePath));

    Widget side(NoteSummary? note, {required bool forward}) => Expanded(
      child: note == null
          ? const SizedBox()
          : Semantics(
              button: true,
              label: forward
                  ? 'Próxima: ${note.title}'
                  : 'Anterior: ${note.title}',
              child: Pressable(
                onTap: () => go(note),
                child: Row(
                  mainAxisAlignment: forward
                      ? MainAxisAlignment.end
                      : MainAxisAlignment.start,
                  children: [
                    if (!forward)
                      Icon(LucideIcons.chevronLeft, size: 16, color: color),
                    Flexible(
                      child: Text(
                        note.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TypeScale.caption.copyWith(color: t.textPrimary),
                      ),
                    ),
                    if (forward)
                      Icon(LucideIcons.chevronRight, size: 16, color: color),
                  ],
                ),
              ),
            ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Space.sm,
        0,
        Space.sm,
        MediaQuery.paddingOf(context).bottom + Space.sm,
      ),
      child: GlassSurface(
        radius: Radii.lg,
        shadow: false,
        edge: LinearGradient(
          colors: [color.withValues(alpha: 0.7), color.withValues(alpha: 0.2)],
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.sm,
        ),
        child: Row(
          children: [
            side(prev, forward: false),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              child: Text(
                '${line.def.title} · ${i + 1}/${notes.length}',
                style: TypeScale.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            side(next, forward: true),
          ],
        ),
      ),
    );
  }
}

/// Warns about broken frontmatter and failed saves (with retry).
class StatusBanner extends StatelessWidget {
  const new({super.key, required this.session});

  final NoteSession session;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final error = session.saveError;
    const danger = Color(0xFFE5484D);
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: danger.withValues(alpha: 0.1),
        border: Border.all(color: danger.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.triangleAlert, size: 18, color: danger),
          const SizedBox(width: Space.md),
          Expanded(
            child: Text(
              error != null
                  ? 'Não salvo: $error'
                  : 'Frontmatter inválido. O arquivo é editado como texto; '
                        'corrija o YAML entre --- para voltar às propriedades.',
              style: TypeScale.caption.copyWith(color: t.textPrimary),
            ),
          ),
          if (error != null)
            TextButton(
              onPressed: session.flush,
              child: const Text('Tentar de novo'),
            ),
        ],
      ),
    );
  }
}
