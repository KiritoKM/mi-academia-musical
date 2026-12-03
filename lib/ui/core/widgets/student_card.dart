import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../modals/action_modals.dart';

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
    final cycle = student.activeCycle;
    final status = student.paymentStatus;
    final statusColor = AppTheme.paymentStatusColor(status);
    final statusBg = AppTheme.paymentStatusBackground(status);
    final modalityColor = AppTheme.modalityColor(student.modality);
    final modalityBg = AppTheme.modalityBackground(student.modality);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabecera: Instrumento, Nombre, Modalidad y Estado de Pago
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: modalityBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      AppTheme.instrumentIcon(student.instrument),
                      color: modalityColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                student.fullName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: modalityBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                student.modality.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: modalityColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${student.instrumentsSummary} • ${student.teacherName ?? "Profe Titular"}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (student.isScholarship)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDE7F6),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '🎓 ${student.scholarshipBadgeLabel}${student.scholarshipReason.trim().isNotEmpty ? " • ${student.scholarshipReason.trim()}" : ""}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF4527A0),
                                ),
                              ),
                            ),
                          ),
                        if (student.guardianName.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Acudiente: ${student.guardianName}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Bloque de Clases del Mes y Estado de Pago / Abonos
              if (cycle != null) ...[
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FD),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE7EAF3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${cycle.title} (${CopFormatter.format(cycle.totalPrice)})',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  AppTheme.paymentStatusIcon(status),
                                  size: 13,
                                  color: statusColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  status.label,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Progreso de Clases Vistas vs Faltantes
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'Clases vistas: ${cycle.classesTaken} de ${cycle.totalClasses}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              cycle.classesRemaining == 0
                                  ? '¡Paquete completado!'
                                  : 'Le faltan ${cycle.classesRemaining} ${cycle.classesRemaining == 1 ? "clase" : "clases"}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color:
                                    cycle.classesRemaining == 0
                                        ? AppTheme.warningColor
                                        : AppTheme.primaryColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: cycle.classProgress,
                          minHeight: 7,
                          backgroundColor: const Color(0xFFE1E5F2),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            cycle.classesRemaining == 0
                                ? AppTheme.warningColor
                                : AppTheme.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Detalle de Pago / Abono / Saldo Pendiente
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'Abonado: ${CopFormatter.format(cycle.amountPaid)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade800,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              cycle.balanceDue > 0
                                  ? 'Falta pagar: ${CopFormatter.format(cycle.balanceDue)}'
                                  : 'Pagado 100% (${CopFormatter.format(cycle.totalPrice)})',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color:
                                    cycle.balanceDue > 0
                                        ? AppTheme.dangerColor
                                        : AppTheme.successColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // Botones de acción rápida en 1 toque
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.check_circle_outline, size: 17),
                      label: const Text(
                        '+ Clase',
                        style: TextStyle(fontSize: 12.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed:
                          () => ActionModals.showRecordClassModal(
                            context,
                            viewModel: viewModel,
                            student: student,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.payments_outlined, size: 17),
                      label: Text(
                        student.balanceDue > 0 ? '+ Abono' : '+ Pago',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: AppTheme.successColor,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed:
                          () => ActionModals.showRecordPaymentModal(
                            context,
                            viewModel: viewModel,
                            student: student,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      icon: const Icon(Icons.chat_rounded, size: 16),
                      label: const Text(
                        'WhatsApp',
                        style: TextStyle(fontSize: 12.5),
                      ),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: const Color(0xFFE6F7ED),
                        foregroundColor: AppTheme.whatsappColor,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed:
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
        ),
      ),
    );
  }
}
