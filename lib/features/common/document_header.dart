import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/features/common/vault_image.dart';
import 'package:material_ui/material_ui.dart';

/// Banner (faded into the background) + metal icon badge, shared by the
/// note and folder screens ("Documento" header).
class DocumentHeader extends StatelessWidget {
  const new({
    required this.icon,
    required this.child,
    super.key,
    this.banner,
    this.onIconTap,
  });

  final String? banner;
  final Widget icon;
  final VoidCallback? onIconTap;

  /// Title and anything below it.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (banner != null)
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
              stops: [0, 0.6, 1],
            ).createShader(rect),
            child: VaultImage(banner!, height: 220),
          )
        else
          const SizedBox(height: 84),
        Padding(
          padding: EdgeInsets.fromLTRB(
            Space.screen,
            banner != null ? 0 : Space.lg,
            Space.screen,
            Space.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: onIconTap != null,
                label: 'Ícone',
                child: Pressable(
                  onTap: onIconTap,
                  child: MetalBadge(size: 52, radius: Radii.md, child: icon),
                ),
              ),
              const SizedBox(height: Space.lg),
              child,
            ],
          ),
        ),
      ],
    );
  }
}
