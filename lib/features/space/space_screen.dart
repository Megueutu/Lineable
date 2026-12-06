import 'package:lineable/design/components/placeholder_screen.dart';
import 'package:material_ui/material_ui.dart';

class SpaceScreen extends StatelessWidget {
  const new({required this.spaceId, super.key});

  final String spaceId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: 'Espaço',
      subtitle: '$spaceId — grafo na fase 8.',
    );
  }
}
