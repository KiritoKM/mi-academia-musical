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

    final studentInstruments = student.instrumentList;
    String selectedInstrument = studentInstruments.first;

    ({
      Teacher? teacher,
      double defaultRate,
      bool isExternal,
      bool isPrepaidMonth,
    })
    resolveTeacherInfo(String inst) {
      var teacherId = student.teacherId;
      double? customRate = student.customTeacherRate;
      for (final si in student.enrolledInstruments) {
        if (si.instrument == inst) {
          teacherId = si.teacherId;
          customRate = si.customTeacherRate ?? customRate;
          break;
        }
      }
      final t = viewModel.findTeacherById(teacherId);
      final isExt = t != null && !t.isOwner;
      final rate = isExt ? (customRate ?? t.defaultRatePerClass) : 0.0;
      var prepaid = false;
      if (isExt) {
        final currentMonth = PeriodHelper.currentMonthIso();
        for (final p in viewModel.teacherPayrolls) {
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

    var teacherInfo = resolveTeacherInfo(selectedInstrument);

    AttendanceStatus selectedStatus = AttendanceStatus.vista;
    bool countsAsTaken = selectedStatus.defaultCountsAsTaken;
    bool showNotes = false;
    final topicController = TextEditingController();
    final homeworkController = TextEditingController();
    final teacherRateController = TextEditingController(
      text: teacherInfo.defaultRate.round().toString(),
    );

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final c = context.academyColors;
            final modalityColor = AppTheme.modalityColorOf(
              context,
              student.modality,
            );
            final modalityBg = AppTheme.modalityContainerOf(
              context,
              student.modality,
            );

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
                            ? (double.tryParse(
                                  teacherRateController.text.trim(),
                                ) ??
                                0.0)
                            : 0.0;
                    await viewModel.recordClassSession(
                      cycleId: cycle.id,
                      studentId: student.id,
                      teacherId: teacherInfo.teacher?.id ?? student.teacherId,
                      status: selectedStatus,
                      countsAsTakenOverride: countsAsTaken,
                      topicNotes: topicController.text,
                      homework: homeworkController.text,
                      teacherRateOverride: rate,
                      instrument: selectedInstrument,
                    );
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Clase registrada para ${student.fullName}',
                          ),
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
                              selected: selectedInstrument == inst,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setModalState(() {
                                  selectedInstrument = inst;
                                  teacherInfo = resolveTeacherInfo(inst);
                                  if (teacherInfo.isExternal) {
                                    teacherRateController.text =
                                        (selectedStatus.defaultPaysTeacher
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
                          final isSelected = selectedStatus == status;
                          return ChoiceChip(
                            label: Text(status.label),
                            selected: isSelected,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setModalState(() {
                                selectedStatus = status;
                                countsAsTaken = status.defaultCountsAsTaken;
                                if (teacherInfo.isExternal) {
                                  teacherRateController.text =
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
                    color:
                        countsAsTaken
                            ? c.academiaContainer
                            : c.warningContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: (countsAsTaken ? c.academia : c.warning)
                            .withValues(alpha: 0.25),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SwitchListTile(
                      dense: true,
                      title: Text(
                        countsAsTaken
                            ? 'Descuenta 1 clase del paquete'
                            : 'No descuenta clase (reprogramable)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: Text(
                        countsAsTaken
                            ? 'Pasará a ${cycle.classesTaken + 1} de ${cycle.totalClasses} clases'
                            : 'Se mantiene en ${cycle.classesTaken} de ${cycle.totalClasses} clases',
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                      value: countsAsTaken,
                      onChanged: (val) {
                        setModalState(() => countsAsTaken = val);
                      },
                    ),
                  ),
                  if (teacherInfo.isExternal &&
                      teacherInfo.teacher != null) ...[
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
                      controller: teacherRateController,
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
                    onTap: () => setModalState(() => showNotes = !showNotes),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            showNotes
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 20,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            showNotes
                                ? 'Ocultar bitácora y tarea'
                                : 'Agregar bitácora y tarea (opcional)',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: Theme.of(context).colorScheme.primary,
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
                        showNotes
                            ? Column(
                              children: [
                                const SizedBox(height: 8),
                                TextField(
                                  controller: topicController,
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
                                  controller: homeworkController,
                                  decoration: const InputDecoration(
                                    labelText: 'Tarea para casa',
                                    hintText:
                                        'Ej. Practicar cambios a 80 BPM',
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
          },
        );
      },
    );
  }
}
