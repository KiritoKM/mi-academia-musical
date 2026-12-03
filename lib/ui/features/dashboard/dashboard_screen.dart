import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/modals/action_modals.dart';
import '../../view_models/app_view_model.dart';
import '../finance/month_planning_modal.dart';
import '../schedule/schedule_modals.dart';
import '../students/student_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.viewModel,
    required this.onNavigateToTab,
  });

  final AppViewModel viewModel;
  final ValueChanged<int> onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    final todayWeekday = DateTime.now().weekday;
    final todaySchedules = viewModel.classSchedulesForDay(todayWeekday);
    final debtStudents = viewModel.studentsWithAnyDebt;
    final lowClassStudents = viewModel.studentsLowOnClasses;
    final plannedCount =
        viewModel.selectedMonthCycles
            .where((c) => c.status == BillingCycleStatus.planned)
            .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      children: [
        // Banner personalizable de Academia y Profe Titular
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF283593), Color(0xFF3949AB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.library_music_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      viewModel.settings.academyName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${viewModel.settings.ownerTeacherName} • Moneda: ${viewModel.settings.currencyCode} (\$)',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Personalizar Academia y Perfil',
                onPressed:
                    () => ActionModals.showAcademySettingsModal(
                      context,
                      viewModel: viewModel,
                    ),
                icon: const Icon(Icons.tune_rounded, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Selector de Modalidad (Todo | Mi Academia | Particulares)
        SegmentedButton<Modality?>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment<Modality?>(
              value: null,
              icon: Icon(Icons.dashboard_outlined, size: 17),
              label: Text('Todo'),
            ),
            ButtonSegment<Modality?>(
              value: Modality.academia,
              icon: Icon(Icons.school_outlined, size: 17),
              label: Text('Academia'),
            ),
            ButtonSegment<Modality?>(
              value: Modality.particular,
              icon: Icon(Icons.person_pin_circle_outlined, size: 17),
              label: Text('Particular'),
            ),
          ],
          selected: {viewModel.modalityFilter},
          onSelectionChanged: (val) {
            viewModel.setModalityFilter(val.first);
          },
        ),
        const SizedBox(height: 14),

        // Selector de Mes y Planificación de Meses Próximos
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => viewModel.shiftSelectedPeriodMonth(-1),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        PeriodHelper.formatMonth(viewModel.selectedPeriodMonth),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (plannedCount > 0)
                        Text(
                          '$plannedCount ${plannedCount == 1 ? "ciclo planeado" : "ciclos planeados"}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => viewModel.shiftSelectedPeriodMonth(1),
                ),
                const SizedBox(width: 4),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.event_note_rounded, size: 16),
                  label: const Text(
                    'Planificar',
                    style: TextStyle(fontSize: 12),
                  ),
                  onPressed:
                      () => MonthPlanningModal.showMonthPlanningModal(
                        context,
                        viewModel: viewModel,
                      ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Tarjetas de Resumen Rápido (Al día, Abono parcial, Pendiente, Por cobrar)
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Al día',
                value: '${viewModel.studentsUpToDate.length}',
                subtitle: 'estudiantes',
                color: AppTheme.successColor,
                icon: Icons.check_circle_outline_rounded,
                onTap: () {
                  viewModel.setPaymentFilter(PaymentStatus.alDia);
                  onNavigateToTab(1);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Abono parcial',
                value: '${viewModel.studentsWithPartialPayment.length}',
                subtitle: 'con saldo',
                color: AppTheme.warningColor,
                icon: Icons.timelapse_rounded,
                onTap: () {
                  viewModel.setPaymentFilter(PaymentStatus.abonoParcial);
                  onNavigateToTab(1);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Sin pagar',
                value: '${viewModel.studentsWithPendingPayment.length}',
                subtitle: 'pendientes',
                color: AppTheme.dangerColor,
                icon: Icons.warning_amber_rounded,
                onTap: () {
                  viewModel.setPaymentFilter(PaymentStatus.pendiente);
                  onNavigateToTab(1);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Banner de Dinero Pendiente por Cobrar y Liquidación a Profesores
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Falta por Cobrar (${viewModel.modalityFilter?.label ?? "General"})',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        CopFormatter.format(
                          viewModel.contextPendingReceivables,
                        ),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.dangerColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (viewModel.financialSummary.unpaidTeachersTotal > 0)
                  InkWell(
                    onTap: () => onNavigateToTab(3),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Pago a Profes Pendiente',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.warningColor,
                            ),
                          ),
                          Text(
                            CopFormatter.format(
                              viewModel.financialSummary.unpaidTeachersTotal,
                            ),
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.warningColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Sección: Clases de Hoy
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Clases de Hoy (${ScheduleSlot.dayNames[todayWeekday]})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => onNavigateToTab(2),
              child: const Text('Ver Agenda Semanal'),
            ),
          ],
        ),
        if (todaySchedules.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.event_available_rounded,
                    color: Colors.grey.shade500,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No hay clases fijas agendadas para hoy (${ScheduleSlot.dayNames[todayWeekday]}). Puedes registrar cualquier clase desde la lista de estudiantes.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...todaySchedules.map((sched) {
            final enrolled = sched.enrollments;
            final singleStudent =
                enrolled.length == 1
                    ? viewModel.findStudentById(enrolled.first.studentId)
                    : null;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EAF6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    sched.startTime,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
                title: Text(
                  enrolled.length == 1 && singleStudent != null
                      ? singleStudent.fullName
                      : '${sched.displayTitle} (${enrolled.length} ${enrolled.length == 1 ? "alumno" : "alumnos"})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${sched.timeRangeLabel} • ${sched.roomName} • ${sched.teacherName ?? "Profe"}',
                ),
                trailing:
                    enrolled.isNotEmpty
                        ? FilledButton.tonalIcon(
                          icon: const Icon(
                            Icons.check_circle_outline,
                            size: 17,
                          ),
                          label: Text(
                            enrolled.length > 1 ? 'Lista' : 'Asistencia',
                          ),
                          onPressed: () {
                            if (enrolled.length == 1 && singleStudent != null) {
                              ActionModals.showRecordClassModal(
                                context,
                                viewModel: viewModel,
                                student: singleStudent,
                              );
                            } else {
                              ScheduleModals.showGroupAttendanceModal(
                                context,
                                viewModel: viewModel,
                                schedule: sched,
                              );
                            }
                          },
                        )
                        : null,
                onTap:
                    singleStudent != null
                        ? () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder:
                                  (_) => StudentDetailScreen(
                                    studentId: singleStudent.id,
                                    viewModel: viewModel,
                                  ),
                            ),
                          );
                        }
                        : () => onNavigateToTab(2),
              ),
            );
          }),

        const SizedBox(height: 16),

        // Sección: Estudiantes con Saldo Pendiente o Abono Parcial
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Por Cobrar / Abonos Pendientes (${debtStudents.length})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (debtStudents.isNotEmpty)
              TextButton(
                onPressed: () {
                  viewModel.setPaymentFilter(PaymentStatus.pendiente);
                  onNavigateToTab(1);
                },
                child: const Text('Ver todos'),
              ),
          ],
        ),
        if (viewModel.students.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '¡Tu academia está en cero y lista para empezar!',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Usa el botón "+ Nuevo Estudiante" abajo a la derecha para inscribir a tu primer alumno, o ve a la pestaña "Profes" si deseas agregar otros profesores a tu academia.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          )
        else if (debtStudents.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '¡Excelente! Todos los estudiantes están al día con sus pagos.',
                style: TextStyle(color: AppTheme.successColor),
              ),
            ),
          )
        else
          ...debtStudents.map((student) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                leading: CircleAvatar(
                  backgroundColor: AppTheme.paymentStatusBackground(
                    student.paymentStatus,
                  ),
                  child: Icon(
                    AppTheme.paymentStatusIcon(student.paymentStatus),
                    color: AppTheme.paymentStatusColor(student.paymentStatus),
                  ),
                ),
                title: Text(
                  '${student.fullName} (${student.instrument})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Falta pagar: ${CopFormatter.format(student.balanceDue)} '
                  '(Abonó ${CopFormatter.format(student.amountPaid)}) • '
                  'Clases: ${student.classesTaken}/${student.totalClasses}',
                  style: const TextStyle(fontSize: 12.5),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Registrar abono',
                      icon: const Icon(
                        Icons.payments_outlined,
                        color: AppTheme.successColor,
                      ),
                      onPressed:
                          () => ActionModals.showRecordPaymentModal(
                            context,
                            viewModel: viewModel,
                            student: student,
                          ),
                    ),
                    IconButton(
                      tooltip: 'Recordar por WhatsApp',
                      icon: const Icon(
                        Icons.chat_rounded,
                        color: AppTheme.whatsappColor,
                      ),
                      onPressed:
                          () => ActionModals.showWhatsAppModal(
                            context,
                            viewModel: viewModel,
                            student: student,
                          ),
                    ),
                  ],
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder:
                          (_) => StudentDetailScreen(
                            studentId: student.id,
                            viewModel: viewModel,
                          ),
                    ),
                  );
                },
              ),
            );
          }),

        if (lowClassStudents.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Ciclos por Terminar o Renovar (${lowClassStudents.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...lowClassStudents.map((student) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFF3E0),
                  child: Icon(
                    Icons.autorenew_rounded,
                    color: AppTheme.warningColor,
                  ),
                ),
                title: Text(
                  '${student.fullName} • ${student.instrument}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  student.classesRemaining == 0
                      ? 'Completadas ${student.classesTaken} de ${student.totalClasses} clases (0 restantes)'
                      : 'Le queda solo 1 clase (${student.classesTaken} de ${student.totalClasses} vistas)',
                ),
                trailing: OutlinedButton(
                  onPressed:
                      () => ActionModals.showNewCycleModal(
                        context,
                        viewModel: viewModel,
                        student: student,
                      ),
                  child: const Text('Renovar'),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
