import 'package:lineable/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Screen background: vertical gradient plus the brushed-metal texture
/// (`DESIGN.md` §5).
class AppBackground extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [t.bgTop, t.bgBottom],
          stops: const [0, 0.6],
        ),
      ),
      child: t.brushedTexture
          ? CustomPaint(
              painter: _BrushedPainter(opacity: t.brushedOpacity),
              isComplex: true,
              child: child,
            )
          : child,
    );
  }
}

class _BrushedPainter extends CustomPainter {
  const new({required this.opacity});

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color.fromRGBO(255, 255, 255, opacity)
      ..strokeWidth = 1;
    final path = Path();
    for (var x = 0.5; x < size.width; x += 3) {
      path
        ..moveTo(x, 0)
        ..lineTo(x, size.height);
    }
    canvas.drawPath(path, paint..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_BrushedPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}
