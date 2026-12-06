import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/features/note/markdown_controller.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Glass formatting bar shown above the keyboard while editing the body,
/// with `[[` link suggestions on top.
class FormatBar extends StatelessWidget {
  const new({
    required this.controller,
    required this.suggestions,
    required this.onDone,
    super.key,
  });

  final MarkdownEditingController controller;
  final List<NoteSummary> suggestions;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final showSuggestions =
        controller.wikiQuery != null && suggestions.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.sm, 0, Space.sm, Space.sm),
      child: GlassSurface(
        radius: Radii.lg,
        shadow: false,
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showSuggestions)
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  itemCount: suggestions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, i) {
                    final note = suggestions[i];
                    return Center(
                      child: MetalChip(
                        label: note.title,
                        height: 30,
                        leading: Icon(
                          LucideIcons.fileText,
                          size: 13,
                          color: t.textTertiary,
                        ),
                        onTap: () => controller.completeWikiLink(
                          WikiLinks.format(note.id, note.title),
                        ),
                      ),
                    );
                  },
                ),
              ),
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  Expanded(
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _Tool(
                          LucideIcons.heading,
                          'Título',
                          () => controller.toggleLinePrefix('## '),
                        ),
                        _Tool(
                          LucideIcons.bold,
                          'Negrito',
                          () => controller.wrapSelection('**'),
                        ),
                        _Tool(
                          LucideIcons.italic,
                          'Itálico',
                          () => controller.wrapSelection('*'),
                        ),
                        _Tool(
                          LucideIcons.list,
                          'Lista',
                          () => controller.toggleLinePrefix('- '),
                        ),
                        _Tool(
                          LucideIcons.squareCheck,
                          'Tarefa',
                          () => controller.toggleLinePrefix('- [ ] '),
                        ),
                        _Tool(
                          LucideIcons.quote,
                          'Citação',
                          () => controller.toggleLinePrefix('> '),
                        ),
                        _Tool(
                          LucideIcons.code,
                          'Código',
                          () => controller.wrapSelection('`'),
                        ),
                        _Tool(
                          LucideIcons.link2,
                          'Link para nota',
                          () => controller.wrapSelection('[[', ']]'),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: onDone,
                    child: Text(
                      'Concluir',
                      style: TypeScale.label.copyWith(
                        color: t.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const new(this.icon, this.tooltip, this.onTap);

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: tooltip,
      child: Pressable(
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 44,
          child: Icon(icon, size: 18, color: context.tokens.textSecondary),
        ),
      ),
    ),
  );
}
