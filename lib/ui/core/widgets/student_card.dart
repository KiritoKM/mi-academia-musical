import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../modals/action_modals.dart';
import 'academy_card.dart';
import 'class_beat_bar.dart';
import 'status_pill.dart';

class StudentCard extends StatelessWidget {
  const StudentCard({
    super.key,
    required this.student,
    required this.viewModel,
    required this.onTap,
  });

  final Student student;
  final AppViewModel viewModel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final cycle = student.activeCycle;
    final status = student.paymentStatus;
    final statusColor = AppTheme.statusColorOf(context, status);
    final statusBg = AppTheme.statusContainerOf(context, status);
    final modalityColor = AppTheme.modalityColorOf(context, student.modality);
    final modalityBg = AppTheme.modalityContainerOf(context, student.modality);

    return AcademyCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 6),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fila 1: Avatar instrumento + Nombre/Subtítulo + Estado
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: modalityBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  AppTheme.instrumentIcon(student.instrument),
                  color: modalityColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            student.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: StatusPill(
                            label: status.label,
                            foregroundColor: statusColor,
                            backgroundColor: statusBg,
                            icon: AppTheme.paymentStatusIcon(status),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${student.instrumentsSummary} • ${student.teacherName ?? "Profe Titular"}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: c.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (student.modality == Modality.particular) ...[
                          const SizedBox(width: 6),
                          Text(
                            'Particular',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: modalityColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (student.isScholarship) ...[
                      const SizedBox(height: 5),
                      StatusPill(
                        icon: Icons.school_rounded,
                        label:
                            '${student.scholarshipBadgeLabel}${student.scholarshipReason.trim().isNotEmpty ? " • ${student.scholarshipReason.trim()}" : ""}',
                        foregroundColor: c.gold,
                        backgroundColor: c.goldContainer,
                        fontSize: 11,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          if (cycle != null) ...[
            const SizedBox(height: 12),
            // Fila 2: Progreso musical (ClassBeatBar) + Saldo directo
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 3,
                  child: ClassBeatBar(
                    classesTaken: cycle.classesTaken,
                    totalClasses: cycle.totalClasses,
                    compact: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        cycle.balanceDue > 0 ? 'Falta por pagar' : 'Pagado',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: c.textSecondary,
                        ),
                      ),
                      Text(
                        cycle.balanceDue > 0
                            ? CopFormatter.format(cycle.balanceDue)
                            : CopFormatter.format(cycle.totalPrice),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.tabular(
                          TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color:
                                cycle.balanceDue > 0 ? c.danger : c.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 10),
          const Divider(height: 1),

          // Fila 3: Acciones rápidas integradas sin bordes pesados
          Row(
            children: [
              Expanded(
                child: _QuickCardAction(
                  icon: Icons.check_circle_outline_rounded,
                  label: '+ Clase',
                  color: Theme.of(context).colorScheme.primary,
                  onTap:
                      () => ActionModals.showRecordClassModal(
                        context,
                        viewModel: viewModel,
                        student: student,
                      ),
                ),
              ),
              Expanded(
                child: _QuickCardAction(
                  icon: Icons.payments_outlined,
                  label: student.balanceDue > 0 ? '+ Abono' : '+ Pago',
                  color: c.success,
                  onTap:
                      () => ActionModals.showRecordPaymentModal(
                        context,
                        viewModel: viewModel,
                        student: student,
                      ),
                ),
              ),
              Expanded(
                child: _QuickCardAction(
                  icon: Icons.chat_rounded,
                  label: 'WhatsApp',
                  color: c.whatsapp,
                  onTap:
                      () => ActionModals.showWhatsAppModal(
                        context,
                        viewModel: viewModel,
                        student: student,
                      ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickCardAction extends StatelessWidget {
  const _QuickCardAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
