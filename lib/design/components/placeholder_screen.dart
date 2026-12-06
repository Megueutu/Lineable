import 'package:go_router/go_router.dart';
import 'package:lineable/design/components/app_background.dart';
import 'package:lineable/design/components/metal_text.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:material_ui/material_ui.dart';

/// Temporary scaffold used by screens until their phase lands.
class PlaceholderScreen extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    this.links = const {},
    super.key,
  });

  final String title;
  final String subtitle;

  /// Label → route, rendered as navigation buttons.
  final Map<String, String> links;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final canPop = GoRouter.of(context).canPop();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.screen,
              vertical: Space.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (canPop)
                  IconButton(
                    tooltip: 'Voltar',
                    onPressed: () => context.pop(),
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                      color: t.textSecondary,
                    ),
                  ),
                const SizedBox(height: Space.sm),
                MetalText(title, style: TypeScale.display),
                const SizedBox(height: Space.sm),
                Text(
                  subtitle,
                  style: TypeScale.body.copyWith(color: t.textSecondary),
                ),
                const SizedBox(height: Space.xxl),
                for (final entry in links.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.sm),
                    child: OutlinedButton(
                      onPressed: () => context.push(entry.value),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: t.textPrimary,
                        side: BorderSide(color: t.borderDefault),
                        minimumSize: const Size(0, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.md),
                        ),
                      ),
                      child: Text(entry.key, style: TypeScale.label),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
