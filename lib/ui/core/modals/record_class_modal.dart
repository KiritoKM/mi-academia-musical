import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/status_pill.dart';
import 'new_cycle_modal.dart';

class RecordClassModal {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
  }) async {
    final cycle = student.activeCycle;
    if (cycle == null) {
      await NewCycleModal.show(
        context,
        viewModel: viewModel,
        student: student,
      );
      return;
    }

    await showAppBottomSheet<void>(
      context: context,
      builder:
          (_) => _RecordClassSheet(
            viewModel: viewModel,
            student: student,
            cycle: cycle,
          ),
    );
  }
}

class _RecordClassSheet extends StatefulWidget {
  const _RecordClassSheet({
    required this.viewModel,
    required this.student,
    required this.cycle,
  });

  final AppViewModel viewModel;
  final Student student;
  final BillingCycle cycle;

  @override
  State<_RecordClassSheet> createState() => _RecordClassSheetState();
}

class _RecordClassSheetState extends State<_RecordClassSheet> {
  late String _selectedInstrument;
  late AttendanceStatus _selectedStatus;
  late bool _countsAsTaken;
  bool _showNotes = false;

  late final TextEditingController _topicController;
  late final TextEditingController _homeworkController;
  late final TextEditingController _teacherRateController;

  @override
  void initState() {
    super.initState();
    _selectedInstrument = widget.student.instrumentList.first;
    _selectedStatus = AttendanceStatus.vista;
    _countsAsTaken = _selectedStatus.defaultCountsAsTaken;
    final info = _resolveTeacherInfo(_selectedInstrument);
    _topicController = TextEditingController();
    _homeworkController = TextEditingController();
    _teacherRateController = TextEditingController(
      text: info.defaultRate.round().toString(),
    );
  }

  @override
  void dispose() {
    _topicController.dispose();
    _homeworkController.dispose();
    _teacherRateController.dispose();
    super.dispose();
  }

  ({
    Teacher? teacher,
    double defaultRate,
    bool isExternal,
    bool isPrepaidMonth,
  })
  _resolveTeacherInfo(String inst) {
    var teacherId = widget.student.teacherId;
    double? customRate = widget.student.customTeacherRate;
    for (final si in widget.student.enrolledInstruments) {
      if (si.instrument == inst) {
        teacherId = si.teacherId;
        customRate = si.customTeacherRate ?? customRate;
        break;
      }
    }
    final t = widget.viewModel.findTeacherById(teacherId);
    final isExt = t != null && !t.isOwner;
    final rate = isExt ? (customRate ?? t.defaultRatePerClass) : 0.0;
    var prepaid = false;
    if (isExt) {
      final currentMonth = PeriodHelper.currentMonthIso();
      for (final p in widget.viewModel.teacherPayrolls) {
        if (p.teacher.id == t.id) {
          prepaid =
              p.isMonthPrepaidInFull(currentMonth) ||
              p.remainingAdvanceCreditForMonth(currentMonth) >= rate;
          break;
        }
      }
    }
    return (
      teacher: t,
      defaultRate: rate,
      isExternal: isExt,
      isPrepaidMonth: prepaid,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final student = widget.student;
    final cycle = widget.cycle;
    final studentInstruments = student.instrumentList;
    final teacherInfo = _resolveTeacherInfo(_selectedInstrument);
    final modalityColor = AppTheme.modalityColorOf(context, student.modality);
    final modalityBg = AppTheme.modalityContainerOf(context, student.modality);

    return AppBottomSheet(
      title: 'Registrar Clase • ${student.fullName}',
      subtitle:
          '${student.instrumentsSummary} • ${cycle.title} (${cycle.classesTaken}/${cycle.totalClasses})',
      icon: AppTheme.instrumentIcon(student.instrument),
      iconColor: modalityColor,
      iconBackgroundColor: modalityBg,
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: const Text('Guardar Registro de Clase'),
          onPressed: () async {
            HapticFeedback.lightImpact();
            final rate =
                teacherInfo.isExternal
                    ? (double.tryParse(_teacherRateController.text.trim()) ??
                        0.0)
                    : 0.0;
            final nav = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);
            await widget.viewModel.recordClassSession(
              cycleId: cycle.id,
              studentId: student.id,
              teacherId: teacherInfo.teacher?.id ?? student.teacherId,
              status: _selectedStatus,
              countsAsTakenOverride: _countsAsTaken,
              topicNotes: _topicController.text,
              homework: _homeworkController.text,
              teacherRateOverride: rate,
              instrument: _selectedInstrument,
            );
            if (mounted) {
              nav.pop();
              messenger.showSnackBar(
                SnackBar(
                  content: Text('Clase registrada para ${student.fullName}'),
                ),
              );
            }
          },
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (studentInstruments.length > 1) ...[
            Text(
              'Instrumento visto en esta clase',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  studentInstruments.map((inst) {
                    return ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(inst),
                      selected: _selectedInstrument == inst,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedInstrument = inst;
                          final info = _resolveTeacherInfo(inst);
                          if (info.isExternal) {
                            _teacherRateController.text =
                                (_selectedStatus.defaultPaysTeacher
                                        ? info.defaultRate
                                        : 0)
                                    .round()
                                    .toString();
                          }
                        });
                      },
                    );
                  }).toList(),
            ),
            const SizedBox(height: 14),
          ],
          Text(
            'Estado de asistencia',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                AttendanceStatus.values.map((status) {
                  return ChoiceChip(
                    label: Text(status.label),
                    selected: _selectedStatus == status,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedStatus = status;
                        _countsAsTaken = status.defaultCountsAsTaken;
                        if (teacherInfo.isExternal) {
                          _teacherRateController.text =
                              (status.defaultPaysTeacher
                                      ? teacherInfo.defaultRate
                                      : 0)
                                  .round()
                                  .toString();
                        }
                      });
                    },
                  );
                }).toList(),
          ),
          const SizedBox(height: 12),
          Material(
            color: _countsAsTaken ? c.academiaContainer : c.warningContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: (_countsAsTaken ? c.academia : c.warning).withValues(
                  alpha: 0.25,
                ),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              dense: true,
              title: Text(
                _countsAsTaken
                    ? 'Descuenta 1 clase del paquete'
                    : 'No descuenta clase (reprogramable)',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              subtitle: Text(
                _countsAsTaken
                    ? 'Pasará a ${cycle.classesTaken + 1} de ${cycle.totalClasses} clases'
                    : 'Se mantiene en ${cycle.classesTaken} de ${cycle.totalClasses} clases',
                style: TextStyle(fontSize: 12, color: c.textSecondary),
              ),
              value: _countsAsTaken,
              onChanged: (val) => setState(() => _countsAsTaken = val),
            ),
          ),
          if (teacherInfo.isExternal && teacherInfo.teacher != null) ...[
            const SizedBox(height: 12),
            if (teacherInfo.isPrepaidMonth)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: StatusPill(
                  icon: Icons.verified_rounded,
                  label:
                      '${teacherInfo.teacher!.name} ya tiene este mes prepagado',
                  foregroundColor: c.success,
                  backgroundColor: c.successContainer,
                ),
              ),
            TextField(
              controller: _teacherRateController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText:
                    'Pago a ${teacherInfo.teacher!.name} por clase (COP)',
                prefixText: r'$ ',
                helperText:
                    teacherInfo.isPrepaidMonth
                        ? 'Se descontará del pago adelantado del mes'
                        : 'Se sumará a la liquidación si es mayor a \$0',
              ),
            ),
          ],
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _showNotes = !_showNotes),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(
                    _showNotes
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _showNotes
                          ? 'Ocultar bitácora y tarea'
                          : 'Agregar bitácora y tarea (opcional)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child:
                _showNotes
                    ? Column(
                      children: [
                        const SizedBox(height: 8),
                        TextField(
                          controller: _topicController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: '¿Qué vimos hoy en clase?',
                            hintText:
                                'Ej. Escala de Sol Mayor, ritmo o canción...',
                            prefixIcon: Icon(Icons.menu_book_rounded),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _homeworkController,
                          decoration: const InputDecoration(
                            labelText: 'Tarea para casa',
                            hintText: 'Ej. Practicar cambios a 80 BPM',
                            prefixIcon: Icon(
                              Icons.assignment_turned_in_outlined,
                            ),
                          ),
                        ),
                      ],
                    )
                    : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
