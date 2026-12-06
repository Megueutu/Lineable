import 'package:lineable/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Display text filled with the chrome gradient. Use only at 24px or larger
/// (`DESIGN.md` §2.3).
class MetalText extends StatelessWidget {
  const new(this.text, {required this.style, super.key});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final gradient = context.tokens.metalChrome;
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: gradient.createShader,
      child: Text(text, style: style),
    );
  }
}
