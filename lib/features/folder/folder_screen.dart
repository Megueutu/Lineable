import 'package:lineable/design/components/placeholder_screen.dart';
import 'package:material_ui/material_ui.dart';

class FolderScreen extends StatelessWidget {
  const new({required this.folderId, super.key});

  final String folderId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: 'Pasta',
      subtitle: '$folderId — pasta estática na fase 6.',
    );
  }
}
