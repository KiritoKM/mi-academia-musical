import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/modals/action_modals.dart';
import '../../view_models/app_view_model.dart';

class StudentDetailScreen extends StatefulWidget {
  const StudentDetailScreen({
    super.key,
    required this.studentId,
    required this.viewModel,
  });

  final int studentId;
  final AppViewModel viewModel;

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  List<ClassSession> _sessions = const [];
  List<PaymentTransaction> _payments = const [];
  List<ScheduleSlot> _slots = const [];
  List<BillingCycle> _cycles = const [];
  bool _loadingDetails = true;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onViewModelChanged);
    _loadDetails();
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  void _onViewModelChanged() {
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    final sessions = await widget.viewModel.getStudentSessions(
      widget.studentId,
    );
    final payments = await widget.viewModel.getStudentPayments(
      widget.studentId,
    );
    final slots = await widget.viewModel.getStudentScheduleSlots(
      widget.studentId,
    );
    final cycles = await widget.viewModel.getStudentCycles(widget.studentId);

    if (!mounted) return;
    setState(() {
      _sessions = sessions;
      _payments = payments;
      _slots = slots;
      _cycles = cycles;
      _loadingDetails = false;
    });
  }

  Future<void> _showAddSlotDialog(Student student) async {
    await ActionModals.showAddScheduleModal(
      context,
      viewModel: widget.viewModel,
      preselectedStudent: student,
    );
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.viewModel.findStudentById(widget.studentId);
    if (student == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Estudiante')),
        body: const Center(child: Text('Estudiante no encontrado')),
      );
    }

    final cycle = student.activeCycle;
    final statusColor = AppTheme.paymentStatusColor(student.paymentStatus);
    final statusBg = AppTheme.paymentStatusBackground(student.paymentStatus);

    return Scaffold(
      appBar: AppBar(
        title: Text(student.fullName),
        actions: [
          IconButton(
            tooltip: 'Editar estudiante',
            icon: const Icon(Icons.edit_outlined),
            onPressed:
                () => ActionModals.showStudentFormModal(
                  context,
                  viewModel: widget.viewModel,
                  existingStudent: student,
                ),
          ),
          IconButton(
            tooltip: 'Eliminar estudiante',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder:
                    (ctx) => AlertDialog(
                      title: const Text('Eliminar Estudiante'),
                      content: Text(
                        '¿Seguro que deseas eliminar a ${student.fullName} y todo su historial?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancelar'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.dangerColor,
                          ),
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Eliminar'),
                        ),
                      ],
                    ),
              );
              if (confirm == true && context.mounted) {
                await widget.viewModel.deleteStudent(student.id);
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              }
            },
          ),
        ],
      ),
      body:
          _loadingDetails
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 1. Ficha Principal y Ciclo Activo
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: AppTheme.modalityBackground(
                                  student.modality,
                                ),
                                child: Icon(
                                  AppTheme.instrumentIcon(student.instrument),
                                  color: AppTheme.modalityColor(
                                    student.modality,
                                  ),
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${student.instrumentsSummary} • ${student.modality.fullLabel}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (student.isScholarship)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          '🎓 ${student.scholarshipBadgeLabel}${student.scholarshipReason.isNotEmpty ? " (${student.scholarshipReason})" : ""}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF4527A0),
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Profesor: ${student.teacherName ?? "Profe Titular"}',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                    if (student.phone.isNotEmpty)
                                      Text(
                                        'Celular: ${student.phone}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    if (student.guardianName.isNotEmpty)
                                      Text(
                                        'Acudiente: ${student.guardianName} (${student.guardianPhone})',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          if (cycle != null) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    cycle.title,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusBg,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    student.paymentStatus.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _MetricTile(
                                    label: 'Clases Vistas',
                                    value:
                                        '${cycle.classesTaken} de ${cycle.totalClasses}',
                                    subtitle:
                                        'Le faltan ${cycle.classesRemaining} clases',
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MetricTile(
                                    label: 'Falta por Pagar',
                                    value: CopFormatter.format(
                                      cycle.balanceDue,
                                    ),
                                    subtitle:
                                        'Abonado: ${CopFormatter.format(cycle.amountPaid)} de ${CopFormatter.format(cycle.totalPrice)}',
                                    color:
                                        cycle.balanceDue > 0
                                            ? AppTheme.dangerColor
                                            : AppTheme.successColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                          ],
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                icon: const Icon(
                                  Icons.check_circle_outline,
                                  size: 18,
                                ),
                                label: const Text('Registrar Clase'),
                                onPressed:
                                    () => ActionModals.showRecordClassModal(
                                      context,
                                      viewModel: widget.viewModel,
                                      student: student,
                                    ),
                              ),
                              FilledButton.tonalIcon(
                                icon: const Icon(
                                  Icons.payments_outlined,
                                  size: 18,
                                ),
                                label: const Text('Registrar Abono / Pago'),
                                onPressed:
                                    () => ActionModals.showRecordPaymentModal(
                                      context,
                                      viewModel: widget.viewModel,
                                      student: student,
                                    ),
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.chat_rounded,
                                  size: 18,
                                  color: AppTheme.whatsappColor,
                                ),
                                label: const Text('WhatsApp'),
                                onPressed:
                                    () => ActionModals.showWhatsAppModal(
                                      context,
                                      viewModel: widget.viewModel,
                                      student: student,
                                      latestSession:
                                          _sessions.isNotEmpty
                                              ? _sessions.first
                                              : null,
                                    ),
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.autorenew_rounded,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Renovar Mes / Clase Suelta',
                                ),
                                onPressed:
                                    () => ActionModals.showNewCycleModal(
                                      context,
                                      viewModel: widget.viewModel,
                                      student: student,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 2. Bitácora General y Horario Semanal
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Repertorio y Notas Pedagógicas',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            student.generalNotes.trim().isNotEmpty
                                ? student.generalNotes
                                : 'Sin notas generales registradas. Puedes agregarlas editando el estudiante.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const Divider(height: 22),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Horario Semanal Asignado',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Agregar día'),
                                onPressed: () => _showAddSlotDialog(student),
                              ),
                            ],
                          ),
                          if (_slots.isEmpty)
                            Text(
                              'Sin horario fijo semanal configurado.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  _slots.map((slot) {
                                    return Chip(
                                      avatar: const Icon(
                                        Icons.access_time_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        '${slot.dayLabel} ${slot.startTime} (${slot.room})',
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                      onDeleted:
                                          () => widget.viewModel
                                              .deleteScheduleSlot(slot.id),
                                    );
                                  }).toList(),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 3. Historial de Clases y Bitácora por Sesión
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bitácora de Clases y Asistencia (${_sessions.length})',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_sessions.isEmpty)
                            Text(
                              'Aún no se han registrado clases para este estudiante.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            )
                          else
                            ..._sessions.map((session) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8F9FD),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFE5E8F2),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${session.sessionDate} • ${session.status.label}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color:
                                                    session.countsAsTaken
                                                        ? const Color(
                                                          0xFFE8EAF6,
                                                        )
                                                        : const Color(
                                                          0xFFFFF3E0,
                                                        ),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                session.countsAsTaken
                                                    ? 'Descontó clase'
                                                    : 'No descontó',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            IconButton(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                size: 18,
                                              ),
                                              onPressed:
                                                  () => widget.viewModel
                                                      .deleteClassSession(
                                                        session.id,
                                                        session.cycleId,
                                                      ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    if (session.topicNotes.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          '🎵 Vimos: ${session.topicNotes}',
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                    if (session.homework.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Text(
                                          '📝 Tarea: ${session.homework}',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 4. Historial de Abonos y Pagos
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Historial de Abonos y Pagos (${_payments.length})',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_payments.isEmpty)
                            Text(
                              'Aún no se han registrado pagos ni abonos.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            )
                          else
                            ..._payments.map((payment) {
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0xFFE8F5E9),
                                  child: Icon(
                                    Icons.payments_rounded,
                                    color: AppTheme.successColor,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  '${CopFormatter.format(payment.amount)} • ${payment.method}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  '${payment.paymentDate}${payment.notes.isNotEmpty ? " • ${payment.notes}" : ""}',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  onPressed:
                                      () => widget.viewModel.deletePayment(
                                        payment.id,
                                        payment.cycleId,
                                      ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),

                  if (_cycles.length > 1) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ciclos Anteriores y Meses Planeados',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ..._cycles.where((c) => !c.isActive).map((old) {
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${old.title} (${old.status.label} • inicio ${old.startDate})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  'Clases: ${old.classesTaken}/${old.totalClasses} • Pagado: ${CopFormatter.format(old.amountPaid)} de ${CopFormatter.format(old.totalPrice)}',
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE4E7F2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }
}
