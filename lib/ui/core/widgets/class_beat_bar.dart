import 'package:material_ui/material_ui.dart';
import '../app_theme.dart';

class ClassBeatBar extends StatelessWidget {
  const ClassBeatBar({
    super.key,
    required this.classesTaken,
    required this.totalClasses,
    this.compact = false,
  });

  final int classesTaken;
  final int totalClasses;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final safeTotal = totalClasses <= 0 ? 1 : totalClasses;
    final taken = classesTaken.clamp(0, safeTotal);
    final isComplete = taken >= safeTotal;
    final activeColor =
        isComplete ? c.gold : Theme.of(context).colorScheme.primary;
    final trackColor = c.borderSubtle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                '$classesTaken/$totalClasses clases',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: compact ? 11.5 : 12.5,
                    fontWeight: FontWeight.w700,
                    color: isComplete ? c.warning : c.textPrimary,
                  ),
                ),
              ),
            ),
            if (isComplete) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Completado',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: c.warning,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 5),
        if (safeTotal <= 8)
          Row(
            children: List.generate(safeTotal, (index) {
              final filled = index < taken;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: compact ? 6 : 7,
                  margin: EdgeInsets.only(right: index == safeTotal - 1 ? 0 : 4),
                  decoration: BoxDecoration(
                    color: filled ? activeColor : trackColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          )
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: taken / safeTotal,
              minHeight: compact ? 6 : 7,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(activeColor),
            ),
          ),
      ],
    );
  }
}
