import 'package:lineable/design/components/placeholder_screen.dart';
import 'package:material_ui/material_ui.dart';

class NoteScreen extends StatelessWidget {
  const new({required this.noteId, super.key});

  final String noteId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: 'Nota',
      subtitle: '$noteId — layout Documento na fase 5.',
    );
  }
}
