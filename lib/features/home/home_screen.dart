import 'package:lineable/app/router.dart';
import 'package:lineable/design/components/placeholder_screen.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: 'Espaços',
      subtitle: 'Carrossel de espaços e notas — fase 4.',
      links: {
        'Espaço de exemplo': Routes.space('viagem-2026'),
        'Nota de exemplo': Routes.note('ano-novo-chines'),
        'Pasta de exemplo': Routes.folder('viagem-2026/referencias'),
        'Ajustes': Routes.settings,
      },
    );
  }
}
