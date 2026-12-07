import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/common/note_picker.dart';
import 'package:lineable/features/common/space_theme_scope.dart';
import 'package:lineable/features/line/line_data.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

enum TimelineOrder { manual, date }

/// Vertical timeline of a Line (`spec.md` §5.2): rail in the Line color,
/// dates on the left, note cards, Manual/Por data order.
class TimelineScreen extends ConsumerStatefulWidget {
  const new({required this.linePath, super.key});

  final String linePath;

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  TimelineOrder? _order;

  Future<void> _addNote(LineTimeline line) async {
    final picked = await showGlassSheet<NoteSummary>(
      context,
      builder: (_) =>
          NotePickerSheet(exclude: {for (final n in line.notes) n.id}),
    );
    if (picked == null) return;
    final service = await ref.read(vaultServiceProvider.future);
    await service.repository.setLineNodes(widget.linePath, [
      ...line.def.nodes,
      picked.id,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final line = ref.watch(lineProvider(widget.linePath)).value;
    if (line == null) {
      return const LineableScaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return SpaceThemeScope(
      path: line.def.folder,
      child: Builder(builder: (context) => _body(context, line)),
    );
  }

  Widget _body(BuildContext context, LineTimeline line) {
    final t = context.tokens;
    final color = parseHexColor(line.def.color) ?? t.accent;
    final order =
        _order ??
        (line.def.sort == 'date' ? TimelineOrder.date : TimelineOrder.manual);
    final notes = order == TimelineOrder.date ? byDate(line.notes) : line.notes;
    final manual = line.def.mode == LineMode.manual;
    return LineableScaffold(
      floating: manual
          ? CreatePill(
              label: 'Adicionar nota',
              icon: LucideIcons.plus,
              onPressed: () => _addNote(line),
            )
          : null,
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(Space.sm),
            sliver: SliverToBoxAdapter(
              child: GlassTopBar(
                title: line.def.title,
                subtitle:
                    'Line · ${notes.length} nodes'
                    '${manual ? '' : ' · automática'}',
                onBack: () => context.pop(),
                actions: [
                  MetalIconButton(
                    icon: LucideIcons.waypoints,
                    tooltip: 'Ver no grafo',
                    onPressed: () => context.push(
                      Routes.space(line.def.folder, line: line.def.id),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.md,
              Space.screen,
              Space.lg,
            ),
            sliver: SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.centerLeft,
                child: MetalSegmented<TimelineOrder>(
                  values: TimelineOrder.values,
                  selected: order,
                  labelOf: (o) =>
                      o == TimelineOrder.manual ? 'Manual' : 'Por data',
                  onChanged: (o) => setState(() => _order = o),
                ),
              ),
            ),
          ),
          if (notes.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                title: 'Line vazia',
                message: manual
                    ? 'Adicione notas para traçar o caminho.'
                    : 'Nenhuma nota corresponde ao filtro desta line.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              sliver: SliverList.builder(
                itemCount: notes.length,
                itemBuilder: (context, i) => _TimelineItem(
                  note: notes[i],
                  index: i,
                  first: i == 0,
                  last: i == notes.length - 1,
                  color: color,
                  onTap: () => context.push(
                    Routes.note(notes[i].id, line: widget.linePath),
                  ),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 140)),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const new({
    required this.note,
    required this.index,
    required this.first,
    required this.last,
    required this.color,
    required this.onTap,
  });

  final NoteSummary note;
  final int index;
  final bool first;
  final bool last;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 62,
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Text(
                _shortDate(note.date),
                textAlign: TextAlign.right,
                style: TypeScale.caption.copyWith(color: t.textTertiary),
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: CustomPaint(
              painter: _RailPainter(
                color: color,
                first: first,
                last: last,
                fill: t.bgBottom,
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Text(
                    '${index + 1}',
                    style: TypeScale.caption.copyWith(
                      fontSize: 10,
                      color: t.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: Space.md),
              child: MetalCard(
                onTap: onTap,
                semanticLabel: note.title,
                padding: const EdgeInsets.all(Space.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.title,
                      style: TypeScale.body.copyWith(
                        color: t.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontFamily: t.headingFont,
                      ),
                    ),
                    if (note.folder.isNotEmpty)
                      Text(
                        note.folder.split('/').last,
                        style: TypeScale.caption.copyWith(
                          color: t.textTertiary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _shortDate(String? iso) {
    if (iso == null || iso.length < 10) return iso ?? '';
    const months = [
      'jan',
      'fev',
      'mar',
      'abr',
      'mai',
      'jun',
      'jul',
      'ago',
      'set',
      'out',
      'nov',
      'dez',
    ];
    final month = int.tryParse(iso.substring(5, 7)) ?? 0;
    if (month < 1 || month > 12) return iso;
    return '${iso.substring(8, 10)} ${months[month - 1]}\n${iso.substring(0, 4)}';
  }
}

class _RailPainter extends CustomPainter {
  const new({
    required this.color,
    required this.first,
    required this.last,
    required this.fill,
  });

  final Color color;
  final bool first;
  final bool last;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    const dotY = 22.0;
    final rail = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(x, first ? dotY : 0),
        Offset(x, last ? dotY : size.height),
        rail,
      )
      ..drawCircle(Offset(x, dotY), 11, Paint()..color = color)
      ..drawCircle(Offset(x, dotY), 8.5, Paint()..color = fill);
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.color != color ||
      old.first != first ||
      old.last != last ||
      old.fill != fill;
}
