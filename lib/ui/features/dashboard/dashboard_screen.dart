import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/modals/action_modals.dart';
import '../../core/widgets/academy_card.dart';
import '../../core/widgets/animated_cop_text.dart';
import '../../core/widgets/brand_icons.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/section_header.dart';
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
    final c = context.academyColors;
    final todayWeekday = DateTime.now().weekday;
    final todaySchedules = viewModel.classSchedulesForDay(todayWeekday);
    final debtStudents = viewModel.studentsWithAnyDebt;
    final lowClassStudents = viewModel.studentsLowOnClasses;
    final plannedCount =
        viewModel.selectedMonthCycles
            .where((cy) => cy.status == BillingCycleStatus.planned)
            .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // 1. Franja de control: Saludo + Mes + Planificar
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Hola, ${viewModel.settings.ownerTeacherName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'Resumen de hoy • ${ScheduleSlot.dayNames[todayWeekday]}',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
              ],
            ),
            Container(
              decoration: BoxDecoration(
                color: c.surfaceCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.borderSubtle),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.chevron_left_rounded, size: 19),
                    onPressed: () => viewModel.shiftSelectedPeriodMonth(-1),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap:
                        () => MonthPlanningModal.showMonthPlanningModal(
                          context,
                          viewModel: viewModel,
                        ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            PeriodHelper.formatMonth(
                              viewModel.selectedPeriodMonth,
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          if (plannedCount > 0) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: c.goldContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '$plannedCount',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.gold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.chevron_right_rounded, size: 19),
                    onPressed: () => viewModel.shiftSelectedPeriodMonth(1),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Selector de Modalidad (Todo | Academia | Particular)
        SegmentedButton<Modality?>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment<Modality?>(value: null, label: Text('Todo')),
            ButtonSegment<Modality?>(
              value: Modality.academia,
              label: Text('Academia'),
            ),
            ButtonSegment<Modality?>(
              value: Modality.particular,
              label: Text('Particular'),
            ),
          ],
          selected: {viewModel.modalityFilter},
          onSelectionChanged: (val) {
            HapticFeedback.selectionClick();
            viewModel.setModalityFilter(val.first);
          },
        ),
        const SizedBox(height: 14),

        // 2. Tarjeta Ejecutiva Unificada (Por cobrar + Pago a profes + 3 estados)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [c.brandMidnight, c.brandMidnightEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Falta por cobrar (${viewModel.modalityFilter?.label ?? "General"})',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                        const SizedBox(height: 4),
                        AnimatedCopText(
                          amount: viewModel.contextPendingReceivables,
                          style: AppTheme.tabular(
                            const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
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
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(
                              0xFFF0BC5E,
                            ).withValues(alpha: 0.45),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'Profes pendiente',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFF0BC5E),
                              ),
                            ),
                            Text(
                              CopFormatter.format(
                                viewModel.financialSummary.unpaidTeachersTotal,
                              ),
                              style: AppTheme.tabular(
                                const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _ExecutiveCounter(
                        label: 'Al día',
                        value: '${viewModel.studentsUpToDate.length}',
                        dotColor: const Color(0xFF5CD695),
                        onTap: () {
                          viewModel.setPaymentFilter(PaymentStatus.alDia);
                          onNavigateToTab(1);
                        },
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 26,
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                    Expanded(
                      child: _ExecutiveCounter(
                        label: 'Abono parcial',
                        value:
                            '${viewModel.studentsWithPartialPayment.length}',
                        dotColor: const Color(0xFFF0BC5E),
                        onTap: () {
                          viewModel.setPaymentFilter(
                            PaymentStatus.abonoParcial,
                          );
                          onNavigateToTab(1);
                        },
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 26,
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                    Expanded(
                      child: _ExecutiveCounter(
                        label: 'Sin pagar',
                        value:
                            '${viewModel.studentsWithPendingPayment.length}',
                        dotColor: const Color(0xFFF87171),
                        onTap: () {
                          viewModel.setPaymentFilter(PaymentStatus.pendiente);
                          onNavigateToTab(1);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 3. Clases de Hoy
        SectionHeader(
          title: 'Clases de Hoy',
          count: todaySchedules.length,
          actionLabel: 'Agenda',
          onAction: () => onNavigateToTab(2),
        ),
        const SizedBox(height: 8),
        if (todaySchedules.isEmpty)
          AcademyCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  Icons.event_available_rounded,
                  color: c.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sin clases fijas hoy (${ScheduleSlot.dayNames[todayWeekday]}). Puedes registrar asistencia desde Alumnos.',
                    style: TextStyle(fontSize: 13, color: c.textSecondary),
                  ),
                ),
              ],
            ),
          )
        else
          ...todaySchedules.map((sched) {
            final enrolled = sched.enrollments;
            final singleStudent =
                enrolled.length == 1
                    ? viewModel.findStudentById(enrolled.first.studentId)
                    : null;
            return AcademyCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: c.academiaContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      sched.startTime,
                      style: AppTheme.tabular(
                        TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: c.academia,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          enrolled.length == 1 && singleStudent != null
                              ? singleStudent.fullName
                              : '${sched.displayTitle} (${enrolled.length} alumnos)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${sched.roomName} • ${sched.teacherName ?? "Profe"}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (enrolled.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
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
                      child: Text(
                        enrolled.length > 1 ? 'Lista' : 'Asistencia',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),

        const SizedBox(height: 20),

        // 4. Atención Rápida: Cobros pendientes (máx 4) + Por renovar
        SectionHeader(
          title: 'Por Cobrar',
          count: debtStudents.length,
          actionLabel: debtStudents.isNotEmpty ? 'Ver todos' : null,
          onAction:
              debtStudents.isNotEmpty
                  ? () {
                    viewModel.setPaymentFilter(PaymentStatus.pendiente);
                    onNavigateToTab(1);
                  }
                  : null,
        ),
        const SizedBox(height: 8),
        if (viewModel.students.isEmpty)
          EmptyStateView(
            icon: Icons.music_note_rounded,
            title: 'Tu academia está lista para empezar',
            subtitle:
                'Toca "+ Nuevo Estudiante" abajo para inscribir tu primer alumno o agrega profesores en la pestaña Profes.',
            actionLabel: 'Agregar Estudiante',
            onAction:
                () => ActionModals.showStudentFormModal(
                  context,
                  viewModel: viewModel,
                ),
          )
        else if (debtStudents.isEmpty)
          AcademyCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: c.success, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Todos los estudiantes están al día con sus pagos.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.success,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...debtStudents.take(4).map((student) {
            final stColor = AppTheme.statusColorOf(
              context,
              student.paymentStatus,
            );
            final stBg = AppTheme.statusContainerOf(
              context,
              student.paymentStatus,
            );
            return AcademyCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: stBg,
                    child: Icon(
                      AppTheme.paymentStatusIcon(student.paymentStatus),
                      color: stColor,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Falta ${CopFormatter.format(student.balanceDue)} • ${student.classesTaken}/${student.totalClasses} clases',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.tabular(
                            TextStyle(fontSize: 12, color: c.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Registrar abono',
                    icon: Icon(Icons.payments_outlined, color: c.success),
                    onPressed:
                        () => ActionModals.showRecordPaymentModal(
                          context,
                          viewModel: viewModel,
                          student: student,
                        ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Recordar por WhatsApp',
                    icon: const WhatsAppBrandIcon(size: 20),
                    onPressed:
                        () => ActionModals.showWhatsAppModal(
                          context,
                          viewModel: viewModel,
                          student: student,
                        ),
                  ),
                ],
              ),
            );
          }),

        if (lowClassStudents.isNotEmpty) ...[
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Por Renovar',
            count: lowClassStudents.length,
          ),
          const SizedBox(height: 8),
          ...lowClassStudents.take(3).map((student) {
            return AcademyCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: c.warningContainer,
                    child: Icon(
                      Icons.autorenew_rounded,
                      color: c.warning,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${student.fullName} • ${student.instrument}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          student.classesRemaining == 0
                              ? 'Paquete completado (${student.classesTaken}/${student.totalClasses})'
                              : 'Queda 1 clase (${student.classesTaken}/${student.totalClasses})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    onPressed:
                        () => ActionModals.showNewCycleModal(
                          context,
                          viewModel: viewModel,
                          student: student,
                        ),
                    child: const Text('Renovar', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _ExecutiveCounter extends StatelessWidget {
  const _ExecutiveCounter({
    required this.label,
    required this.value,
    required this.dotColor,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color dotColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.tabular(
                      const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
