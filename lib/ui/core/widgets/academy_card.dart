import 'package:material_ui/material_ui.dart';
import '../app_theme.dart';

class AcademyCard extends StatelessWidget {
  const AcademyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.onTap,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 16,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final radius = BorderRadius.circular(borderRadius);

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: backgroundColor ?? c.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: borderColor ?? c.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child:
            onTap != null
                ? InkWell(
                  borderRadius: radius,
                  onTap: onTap,
                  child: Padding(padding: padding, child: child),
                )
                : Padding(padding: padding, child: child),
      ),
    );
  }
}
