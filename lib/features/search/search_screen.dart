import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/format.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/domain/models.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Global full-text search over titles, bodies, tags and properties.
class SearchScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _changed(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 180),
      () => setState(() => _query = text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(searchProvider(_query));
    return LineableScaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.sm,
              Space.sm,
              Space.screen,
              Space.sm,
            ),
            child: Row(
              children: [
                MetalIconButton(
                  icon: LucideIcons.chevronLeft,
                  tooltip: 'Voltar',
                  onPressed: () => context.pop(),
                ),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: SearchField(
                    controller: _controller,
                    autofocus: true,
                    onChanged: _changed,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _query.isEmpty
                ? const EmptyState(
                    title: 'Buscar no vault',
                    message: 'Títulos, texto, #tags e propriedades.',
                  )
                : results.when(
                    loading: () => const SizedBox.shrink(),
                    error: (e, _) => EmptyState(title: 'Erro', message: '$e'),
                    data: (list) => list.isEmpty
                        ? EmptyState(
                            title: 'Nada encontrado',
                            message: 'Nenhuma nota corresponde a "$_query".',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Space.screen,
                            ),
                            itemCount: list.length,
                            itemBuilder: (context, i) => NoteRow(
                              title: list[i].title,
                              subtitle: list[i].folder.isEmpty
                                  ? 'Solta'
                                  : list[i].folder,
                              trailing: relativeTime(list[i].updatedAt),
                              shape: list[i].shape ?? NodeShape.circle,
                              color: list[i].color,
                              divider: i < list.length - 1,
                              onTap: () =>
                                  context.push(Routes.note(list[i].id)),
                            ),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
