import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/academy_card.dart';

class MonthlyFinanceChart extends StatefulWidget {
  const MonthlyFinanceChart({super.key, required this.points});

  final List<MonthlyFinancePoint> points;

  @override
  State<MonthlyFinanceChart> createState() => _MonthlyFinanceChartState();
}

class _MonthlyFinanceChartState extends State<MonthlyFinanceChart> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) return const SizedBox.shrink();

    final c = context.academyColors;
    final selectedIdx =
        (_selectedIndex != null && _selectedIndex! < widget.points.length)
            ? _selectedIndex!
            : widget.points.length - 1;
    final selectedPoint = widget.points[selectedIdx];

    double maxVal = 1;
    for (final p in widget.points) {
      maxVal = math.max(maxVal, math.max(p.income, p.expenses));
    }

    return AcademyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Últimos 6 meses',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              _LegendDot(color: c.success, label: 'Ingresos'),
              const SizedBox(width: 10),
              _LegendDot(color: c.gold, label: 'Gastos'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(widget.points.length, (i) {
                final p = widget.points[i];
                final isSelected = i == selectedIdx;
                final incRatio = (p.income / maxVal).clamp(0.0, 1.0);
                final expRatio = (p.expenses / maxVal).clamp(0.0, 1.0);

                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedIndex = i);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected ? c.surfaceSubtle : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _AnimatedBar(
                                  ratio: incRatio,
                                  color: c.success,
                                  dimmed: !isSelected,
                                ),
                                const SizedBox(width: 3),
                                _AnimatedBar(
                                  ratio: expRatio,
                                  color: c.gold,
                                  dimmed: !isSelected,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            p.shortLabel,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                              color:
                                  isSelected ? c.textPrimary : c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: c.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    PeriodHelper.formatMonth(selectedPoint.periodMonth),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                Text(
                  '+${CopFormatter.formatCompact(selectedPoint.income)}',
                  style: AppTheme.tabular(
                    TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.success,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '-${CopFormatter.formatCompact(selectedPoint.expenses)}',
                  style: AppTheme.tabular(
                    TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.gold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedBar extends StatelessWidget {
  const _AnimatedBar({
    required this.ratio,
    required this.color,
    required this.dimmed,
  });

  final double ratio;
  final Color color;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final barHeight = ratio == 0 ? 3.0 : (6.0 + ratio * 74.0);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      width: 9,
      height: barHeight,
      decoration: BoxDecoration(
        color: dimmed ? color.withValues(alpha: 0.65) : color,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: c.textSecondary)),
      ],
    );
  }
}
