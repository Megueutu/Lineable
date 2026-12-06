import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/metal_text.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/node_shapes.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Component catalog (debug builds only): every design-system component in
/// one scrollable page. Also rendered by the golden tests.
class CatalogScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  String _filter = 'Recentes';
  String _view = 'grafo';
  bool _switch = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return LineableScaffold(
      floating: CreatePill(onPressed: () {}),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Space.screen,
          Space.lg,
          Space.screen,
          120,
        ),
        children: [
          MetalText('Catálogo', style: TypeScale.display),
          const SizedBox(height: Space.xxl),
          const SectionHeader('Tipografia'),
          const SizedBox(height: Space.sm),
          Text(
            'Título L',
            style: TypeScale.titleL.copyWith(color: t.textPrimary),
          ),
          Text(
            'Título M',
            style: TypeScale.titleM.copyWith(color: t.textPrimary),
          ),
          Text(
            'Corpo de texto para leitura.',
            style: TypeScale.body.copyWith(color: t.textSecondary),
          ),
          Text(
            'ano-novo-chines.md',
            style: TypeScale.mono.copyWith(color: t.textTertiary),
          ),
          const SizedBox(height: Space.xxl),
          const SectionHeader('Botões'),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              MetalButton(
                label: 'Criar nota',
                icon: LucideIcons.plus,
                onPressed: () {},
              ),
              MetalButton.secondary(
                label: 'Timeline',
                icon: LucideIcons.gitCommitHorizontal,
                onPressed: () {},
              ),
              MetalButton.ghost(label: 'Cancelar', onPressed: () {}),
              MetalIconButton(
                icon: LucideIcons.search,
                tooltip: 'Buscar',
                filled: true,
                onPressed: () {},
              ),
              MetalIconButton(
                icon: LucideIcons.plus,
                tooltip: 'Criar',
                primary: true,
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: Space.xxl),
          const SectionHeader('Chips e controles'),
          const SizedBox(height: Space.sm),
          ChoiceChips(
            values: const ['Recentes', 'Soltas', 'Fixadas'],
            labelOf: (v) => v,
            selected: _filter,
            onSelected: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              LineChip(title: 'Viagem 2026', color: '#E8C07A', onTap: () {}),
              LineChip(
                title: 'Cultura',
                color: '#0090FF',
                focused: true,
                onTap: () {},
              ),
              const MetalChip(label: '#cultura', height: 28),
            ],
          ),
          const SizedBox(height: Space.md),
          Row(
            children: [
              MetalSegmented<String>(
                values: const ['grafo', 'lista'],
                selected: _view,
                iconOf: (v) =>
                    v == 'grafo' ? LucideIcons.waypoints : LucideIcons.list,
                tooltipOf: (v) => v,
                onChanged: (v) => setState(() => _view = v),
              ),
              const SizedBox(width: Space.lg),
              MetalSwitch(
                value: _switch,
                label: 'Textura',
                onChanged: (v) => setState(() => _switch = v),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          SearchField(controller: _search),
          const SizedBox(height: Space.xxl),
          const SectionHeader('Superfícies'),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              const MetalBadge(
                child: Icon(
                  LucideIcons.waypoints,
                  size: 16,
                  color: Color(0xFF1A1B1E),
                ),
              ),
              const SizedBox(width: Space.md),
              for (final shape in NodeShape.values) ...[
                NodeShapeIcon(shape: shape, color: t.textSecondary, size: 16),
                const SizedBox(width: Space.sm),
              ],
            ],
          ),
          const SizedBox(height: Space.md),
          GlassSurface(
            padding: const EdgeInsets.all(Space.lg),
            child: Text(
              'Superfície de vidro',
              style: TypeScale.body.copyWith(color: t.textPrimary),
            ),
          ),
          const SizedBox(height: Space.xxl),
          const SectionHeader('Cartões e linhas'),
          const SizedBox(height: Space.sm),
          const SpaceCard(
            title: 'Estudos',
            subtitle: '64 notas · 4 lines · há 1h',
            seed: 3,
            accent: Color(0xFF8B9CFF),
            lineColors: [
              Color(0xFF8B9CFF),
              Color(0xFF46A758),
              Color(0xFFF76B15),
            ],
          ),
          const SizedBox(height: Space.md),
          const NoteRow(
            title: 'Ano Novo Chinês',
            subtitle: 'Viagem 2026 · 2 lines',
            trailing: '2h',
            color: '#E8C07A',
          ),
          const NoteRow(
            title: 'Revisão de arquitetura',
            subtitle: 'Trabalho',
            trailing: 'ontem',
            shape: NodeShape.roundedSquare,
            divider: false,
          ),
          const EmptyState(
            title: 'Nada por aqui',
            message: 'Crie a primeira nota deste espaço.',
          ),
        ],
      ),
    );
  }
}
