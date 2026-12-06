import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/domain/models.dart';
import 'package:material_ui/material_ui.dart';

/// Sheet body that searches notes by title and pops with the chosen one.
class NotePickerSheet extends ConsumerStatefulWidget {
  const new({super.key, this.exclude = const {}});

  /// Note ids hidden from the results (e.g. the note itself).
  final Set<String> exclude;

  @override
  ConsumerState<NotePickerSheet> createState() => _NotePickerSheetState();
}

class _NotePickerSheetState extends ConsumerState<NotePickerSheet> {
  final _query = TextEditingController();
  List<NoteSummary> _results = const [];
  int _request = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_search(''));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String text) async {
    final request = ++_request;
    final service = await ref.read(vaultServiceProvider.future);
    final results = await service.queries.suggestTitles(text, limit: 20);
    if (mounted && request == _request) {
      setState(
        () => _results = [
          for (final r in results)
            if (!widget.exclude.contains(r.id)) r,
        ],
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SearchField(
            controller: _query,
            hint: 'Buscar nota',
            autofocus: true,
            onChanged: _search,
          ),
          const SizedBox(height: Space.sm),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _results.length,
              itemBuilder: (context, i) => NoteRow(
                title: _results[i].title,
                subtitle: _results[i].folder.isEmpty
                    ? 'Solta'
                    : _results[i].folder,
                shape: _results[i].shape ?? NodeShape.circle,
                color: _results[i].color,
                divider: i < _results.length - 1,
                onTap: () => Navigator.of(context).pop(_results[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
