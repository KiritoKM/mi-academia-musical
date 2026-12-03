import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/whatsapp_template_service.dart';
import '../../core/app_theme.dart';
import '../../core/modals/action_modals.dart';
import '../../core/widgets/academy_card.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../core/widgets/brand_icons.dart';
import '../../core/widgets/class_beat_bar.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/shimmer_skeleton.dart';
import '../../core/widgets/status_pill.dart';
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
  int _selectedSection = 0; // 0: Bitácora, 1: Pagos, 2: Horario y Notas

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

  @override
  Widget build(BuildContext context) {
    final student = widget.viewModel.findStudentById(widget.studentId);
    if (student == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Estudiante')),
        body: const Center(child: Text('Estudiante no encontrado')),
      );
    }

    final c = context.academyColors;
    final cs = Theme.of(context).colorScheme;
    final cycle = student.activeCycle;
    final statusColor = AppTheme.statusColorOf(context, student.paymentStatus);
    final statusBg = AppTheme.statusContainerOf(context, student.paymentStatus);
    final modalityColor = AppTheme.modalityColorOf(context, student.modality);
    final modalityBg = AppTheme.modalityContainerOf(context, student.modality);

    return Scaffold(
      appBar: AppBar(
        title: Text(student.fullName),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Opciones del estudiante',
            onSelected: (value) async {
              if (value == 'edit') {
                await ActionModals.showStudentFormModal(
                  context,
                  viewModel: widget.viewModel,
                  existingStudent: student,
                );
              } else if (value == 'toggle_active') {
                final nextActive = !student.isActive;
                await widget.viewModel.setStudentActive(
                  student.id,
                  isActive: nextActive,
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        nextActive
                            ? '${student.fullName} reactivado'
                            : '${student.fullName} pausado',
                      ),
                    ),
                  );
                }
              } else if (value == 'delete') {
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
                              backgroundColor: c.danger,
                              foregroundColor: Colors.white,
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
              }
            },
            itemBuilder:
                (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Editar estudiante'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'toggle_active',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        student.isActive
                            ? Icons.pause_circle_outline_rounded
                            : Icons.play_circle_outline_rounded,
                      ),
                      title: Text(
                        student.isActive
                            ? 'Pausar alumno'
                            : 'Reactivar alumno',
                      ),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: c.danger,
                      ),
                      title: Text(
                        'Eliminar estudiante',
                        style: TextStyle(color: c.danger),
                      ),
                    ),
                  ),
                ],
          ),
        ],
      ),
      body:
          _loadingDetails
              ? const StudentDetailSkeleton()
              : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  // 1. Ficha Principal Unificada
                  AcademyCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: modalityBg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                AppTheme.instrumentIcon(student.instrument),
                                color: modalityColor,
                                size: 24,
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
                                          student.instrumentsSummary,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      StatusPill(
                                        label: student.modality.label,
                                        foregroundColor: modalityColor,
                                        backgroundColor: modalityBg,
                                        fontSize: 11,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Profe: ${student.teacherName ?? "Profe Titular"}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                  if (student.phone.isNotEmpty)
                                    Text(
                                      'Celular: ${student.phone}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  if (student.guardianName.isNotEmpty)
                                    Text(
                                      'Acudiente: ${student.guardianName} (${student.guardianPhone})',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  if (student.isScholarship) ...[
                                    const SizedBox(height: 6),
                                    StatusPill(
                                      icon: Icons.school_rounded,
                                      label:
                                          '${student.scholarshipBadgeLabel}${student.scholarshipReason.isNotEmpty ? " (${student.scholarshipReason})" : ""}',
                                      foregroundColor: c.gold,
                                      backgroundColor: c.goldContainer,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (cycle != null) ...[
                          const SizedBox(height: 14),
                          const Divider(height: 1),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  cycle.title,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              StatusPill(
                                label: student.paymentStatus.label,
                                foregroundColor: statusColor,
                                backgroundColor: statusBg,
                                icon: AppTheme.paymentStatusIcon(
                                  student.paymentStatus,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                flex: 3,
                                child: ClassBeatBar(
                                  classesTaken: cycle.classesTaken,
                                  totalClasses: cycle.totalClasses,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      cycle.balanceDue > 0
                                          ? 'Falta por pagar'
                                          : 'Ciclo pagado',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      cycle.balanceDue > 0
                                          ? CopFormatter.format(
                                            cycle.balanceDue,
                                          )
                                          : CopFormatter.format(
                                            cycle.totalPrice,
                                          ),
                                      style: AppTheme.tabular(
                                        TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          color:
                                              cycle.balanceDue > 0
                                                  ? c.danger
                                                  : c.success,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'Abonado: ${CopFormatter.format(cycle.amountPaid)}',
                                      style: AppTheme.tabular(
                                        TextStyle(
                                          fontSize: 11.5,
                                          color: c.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _DetailActionButton(
                                icon: Icons.check_circle_outline_rounded,
                                label: 'Clase',
                                color: cs.primary,
                                onTap:
                                    () => ActionModals.showRecordClassModal(
                                      context,
                                      viewModel: widget.viewModel,
                                      student: student,
                                    ),
                              ),
                            ),
                            Expanded(
                              child: _DetailActionButton(
                                icon: Icons.payments_outlined,
                                label: 'Abono',
                                color: c.success,
                                onTap:
                                    () => ActionModals.showRecordPaymentModal(
                                      context,
                                      viewModel: widget.viewModel,
                                      student: student,
                                    ),
                              ),
                            ),
                            Expanded(
                              child: _DetailActionButton(
                                iconWidget: const WhatsAppBrandIcon(size: 20),
                                label: 'WhatsApp',
                                color: c.whatsapp,
                                onTap:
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
                            ),
                            Expanded(
                              child: _DetailActionButton(
                                icon: Icons.autorenew_rounded,
                                label: 'Renovar',
                                color: c.gold,
                                onTap:
                                    () => ActionModals.showNewCycleModal(
                                      context,
                                      viewModel: widget.viewModel,
                                      student: student,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. Navegación interna segmentada (evita scroll infinito)
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: 0,
                        label: Text('Bitácora (${_sessions.length})'),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text('Pagos (${_payments.length})'),
                      ),
                      const ButtonSegment(value: 2, label: Text('Horario')),
                    ],
                    selected: {_selectedSection},
                    onSelectionChanged: (val) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedSection = val.first);
                    },
                  ),
                  const SizedBox(height: 12),

                  if (_selectedSection == 0) _buildSessionsSection(context),
                  if (_selectedSection == 1) _buildPaymentsSection(context),
                  if (_selectedSection == 2)
                    _buildScheduleAndNotesSection(context, student),
                ],
              ),
    );
  }

  Widget _buildSessionsSection(BuildContext context) {
    final c = context.academyColors;
    if (_sessions.isEmpty) {
      return const EmptyStateView(
        icon: Icons.menu_book_rounded,
        title: 'Sin clases registradas',
        subtitle:
            'Usa el botón "Clase" arriba para registrar asistencia y lo visto hoy.',
      );
    }

    return Column(
      children:
          _sessions.map((session) {
            return AcademyCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${session.sessionDate} • ${session.status.label}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      StatusPill(
                        label:
                            session.countsAsTaken
                                ? 'Descontó'
                                : 'No descontó',
                        foregroundColor:
                            session.countsAsTaken ? c.academia : c.warning,
                        backgroundColor:
                            session.countsAsTaken
                                ? c.academiaContainer
                                : c.warningContainer,
                        fontSize: 10.5,
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed:
                            () => widget.viewModel.deleteClassSession(
                              session.id,
                              session.cycleId,
                            ),
                      ),
                    ],
                  ),
                  if (session.topicNotes.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Tema: ${session.topicNotes}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  if (session.homework.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Tarea: ${session.homework}',
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
    );
  }

  Widget _buildPaymentsSection(BuildContext context) {
    final c = context.academyColors;
    final student = widget.viewModel.findStudentById(widget.studentId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_payments.isEmpty)
          const EmptyStateView(
            icon: Icons.payments_outlined,
            title: 'Sin pagos registrados',
            subtitle:
                'Registra el primer abono o pago completo desde el botón "Abono".',
          )
        else
          ..._payments.map((payment) {
            return AcademyCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: c.successContainer,
                    child:
                        isNequiMethod(payment.method)
                            ? const NequiBrandIcon(size: 20)
                            : Icon(
                              Icons.payments_rounded,
                              color: c.success,
                              size: 18,
                            ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${CopFormatter.format(payment.amount)} • ${payment.method}',
                          style: AppTheme.tabular(
                            const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Text(
                          '${payment.paymentDate}${payment.notes.isNotEmpty ? " • ${payment.notes}" : ""}',
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (student != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Editar pago',
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: () async {
                        await ActionModals.showRecordPaymentModal(
                          context,
                          viewModel: widget.viewModel,
                          student: student,
                          existingPayment: payment,
                        );
                        await _loadDetails();
                      },
                    ),
                  if (student != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Enviar recibo por WhatsApp',
                      icon: const WhatsAppBrandIcon(size: 18),
                      onPressed:
                          () => ActionModals.showWhatsAppModal(
                            context,
                            viewModel: widget.viewModel,
                            student: student,
                            initialType: WhatsAppTemplateType.paymentReceipt,
                            initialAmount: payment.amount,
                            initialMethod: payment.method,
                            initialPaymentDate: payment.paymentDate,
                            initialNotes: payment.notes,
                          ),
                    ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed:
                        () => widget.viewModel.deletePayment(
                          payment.id,
                          payment.cycleId,
                        ),
                  ),
                ],
              ),
            );
          }),
        if (_cycles.length > 1) ...[
          const SizedBox(height: 12),
          Text(
            'Ciclos anteriores y planeados',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          ..._cycles.where((cy) => !cy.isActive).map((old) {
            return AcademyCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${old.title} (${old.status.label})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          'Inicio ${old.startDate} • Clases: ${old.classesTaken}/${old.totalClasses}',
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    CopFormatter.format(old.amountPaid),
                    style: AppTheme.tabular(
                      TextStyle(
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildScheduleAndNotesSection(BuildContext context, Student student) {
    final c = context.academyColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AcademyCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Horario Semanal Asignado',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Agregar día'),
                    onPressed:
                        () => ActionModals.showAddScheduleModal(
                          context,
                          viewModel: widget.viewModel,
                          preselectedStudent: student,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (_slots.isEmpty)
                Text(
                  'Sin horario fijo semanal configurado.',
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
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
                              () => widget.viewModel.deleteScheduleSlot(
                                slot.id,
                              ),
                        );
                      }).toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        AcademyCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Repertorio y Notas Pedagógicas',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  TextButton.icon(
                    onPressed:
                        () => showAppBottomSheet<void>(
                          context: context,
                          builder:
                              (_) => _EditNotesSheet(
                                viewModel: widget.viewModel,
                                student: student,
                              ),
                        ),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Editar notas'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                student.generalNotes.trim().isNotEmpty
                    ? student.generalNotes
                    : 'Sin notas registradas. Toca "Editar notas" para agregar repertorio, nivel u objetivos.',
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EditNotesSheet extends StatefulWidget {
  const _EditNotesSheet({required this.viewModel, required this.student});

  final AppViewModel viewModel;
  final Student student;

  @override
  State<_EditNotesSheet> createState() => _EditNotesSheetState();
}

class _EditNotesSheetState extends State<_EditNotesSheet> {
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(
      text: widget.student.generalNotes,
    );
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Notas Pedagógicas • ${widget.student.fullName}',
      subtitle: 'Nivel, repertorio actual y objetivos',
      icon: Icons.edit_note_rounded,
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: const Text('Guardar Notas'),
          onPressed: () async {
            await widget.viewModel.updateStudentNotes(
              widget.student.id,
              _notesController.text,
            );
            if (context.mounted) Navigator.of(context).pop();
          },
        ),
      ),
      child: TextField(
        controller: _notesController,
        maxLines: 5,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Repertorio y notas',
          hintText: 'Ej. Trabajando arpegios en La menor y canción de grado',
          prefixIcon: Icon(Icons.library_music_outlined),
        ),
      ),
    );
  }
}

class _DetailActionButton extends StatelessWidget {
  const _DetailActionButton({
    this.icon,
    this.iconWidget,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData? icon;
  final Widget? iconWidget;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget ?? Icon(icon, size: 20, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
