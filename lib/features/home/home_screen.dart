import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/data/sample_vault.dart';
import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/metal_text.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/format.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/create/create_action.dart';
import 'package:lineable/features/create/create_sheet.dart';
import 'package:lineable/features/space/space_previews.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Home, "Carrossel" layout (`spec.md` §5.1): Spaces carousel + notes list.
class HomeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  NoteFilter _filter = NoteFilter.recent;

  @override
  Widget build(BuildContext context) {
    final vault = ref.watch(vaultServiceProvider);
    return LineableScaffold(
      floating: CreatePill(
        icon: LucideIcons.plus,
        onPressed: () => showCreateSheet(context),
      ),
      body: vault.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          title: 'Não foi possível abrir o vault',
          message: '$error',
        ),
        data: (_) => _content(context),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final spaces = ref.watch(spacesProvider).value ?? const [];
    final notes = ref.watch(homeNotesProvider(_filter));
    final spaceTitles = {for (final s in spaces) s.path: s.title};
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.lg,
            Space.md,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(child: MetalText('Espaços', style: TypeScale.display)),
                MetalIconButton(
                  icon: LucideIcons.search,
                  tooltip: 'Buscar',
                  onPressed: () => context.push(Routes.search),
                ),
                MetalIconButton(
                  icon: LucideIcons.settings2,
                  tooltip: 'Ajustes',
                  onPressed: () => context.push(Routes.settings),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: (ref.watch(indexStateProvider).value?.syncing ?? false)
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.screen,
                    Space.sm,
                    Space.screen,
                    0,
                  ),
                  child: Text(
                    'Indexando o vault…',
                    style: TypeScale.caption.copyWith(
                      color: context.tokens.textTertiary,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
        SliverToBoxAdapter(
          child: SizedBox(
            // The empty state sizes itself (its buttons may wrap).
            height: spaces.isEmpty ? null : 262,
            child: spaces.isEmpty
                ? _FirstSpaceCard(onCreate: () => _createSpace(context))
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                    ),
                    itemCount: spaces.length,
                    separatorBuilder: (_, _) => const SizedBox(width: Space.md),
                    itemBuilder: (context, i) => _spaceCard(context, spaces[i]),
                  ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.xxl,
            Space.screen,
            Space.sm,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader('Notas'),
                const SizedBox(height: Space.md),
                ChoiceChips<NoteFilter>(
                  values: NoteFilter.values,
                  labelOf: (f) => f.label,
                  selected: _filter,
                  onSelected: (f) => setState(() => _filter = f),
                ),
              ],
            ),
          ),
        ),
        ...notes.when(
          loading: () => const [SliverToBoxAdapter(child: SizedBox.shrink())],
          error: (error, _) => [
            SliverToBoxAdapter(
              child: EmptyState(title: 'Erro', message: '$error'),
            ),
          ],
          data: (list) => [
            if (list.isEmpty)
              SliverToBoxAdapter(child: _emptyNotes())
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                sliver: SliverList.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) => _noteRow(
                    context,
                    list[i],
                    spaceTitles,
                    divider: i < list.length - 1,
                  ),
                ),
              ),
          ],
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: 120 + MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }

  Widget _spaceCard(BuildContext context, SpaceSummary space) {
    final previews = ref.watch(spacePreviewsProvider).value;
    final file = previews?.fileFor(space.path);
    return SpaceCard(
      preview: file != null && file.existsSync() ? FileImage(file) : null,
      title: space.title,
      subtitle: [
        plural(space.noteCount, 'nota', 'notas'),
        plural(space.lineCount, 'line', 'lines'),
        relativeTime(space.updatedAt),
      ].join(' · '),
      seed: stableHash(space.path),
      accent: parseHexColor(space.accent),
      lineColors: [for (final c in space.lineColors) ?parseHexColor(c)],
      onTap: () => context.push(Routes.space(space.path)),
    );
  }

  Widget _noteRow(
    BuildContext context,
    NoteSummary note,
    Map<String, String> spaceTitles, {
    required bool divider,
  }) {
    final root = note.folder.split('/').first;
    final where = note.folder.isEmpty
        ? 'Solta'
        : spaceTitles[root] ?? note.folder.split('/').last;
    return NoteRow(
      title: note.title,
      subtitle: where,
      trailing: relativeTime(note.updatedAt),
      shape: note.shape ?? NodeShape.circle,
      color: note.color,
      divider: divider,
      onTap: () => context.push(Routes.note(note.id)),
    );
  }

  Widget _emptyNotes() => EmptyState(
    title: switch (_filter) {
      NoteFilter.recent => 'Nenhuma nota ainda',
      NoteFilter.loose => 'Nenhuma nota solta',
      NoteFilter.pinned => 'Nada fixado',
    },
    message: switch (_filter) {
      NoteFilter.recent => 'Toque em Criar para escrever a primeira.',
      NoteFilter.loose => 'Notas fora de qualquer espaço aparecem aqui.',
      NoteFilter.pinned =>
        'Fixe notas pelo menu ⋯ da nota ou segurando o node.',
    },
  );

  Future<void> _createSpace(BuildContext context) =>
      showCreateSheet(context, initialKind: CreateKind.space);
}

class _FirstSpaceCard extends ConsumerWidget {
  const new({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.screen),
      child: EmptyState(
        title: 'Seu primeiro espaço',
        message: 'Espaços são quadros de notas conectadas.',
        action: Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          alignment: WrapAlignment.center,
          children: [
            MetalButton(
              label: 'Criar espaço',
              icon: LucideIcons.plus,
              onPressed: onCreate,
            ),
            MetalButton.secondary(
              label: 'Ver exemplo',
              icon: LucideIcons.sparkles,
              onPressed: () async {
                final service = await ref.read(vaultServiceProvider.future);
                await SampleVault.seed(service.repository);
              },
            ),
          ],
        ),
      ),
    );
  }
}
