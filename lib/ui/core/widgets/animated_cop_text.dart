import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../app_theme.dart';

class AnimatedCopText extends StatelessWidget {
  const AnimatedCopText({
    super.key,
    required this.amount,
    required this.style,
    this.prefix = '',
    this.maxLines = 1,
  });

  final double amount;
  final TextStyle style;
  final String prefix;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.of(context).disableAnimations;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: amount),
      duration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Text(
          '$prefix${CopFormatter.format(value)}',
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.tabular(style),
        );
      },
    );
  }
}
