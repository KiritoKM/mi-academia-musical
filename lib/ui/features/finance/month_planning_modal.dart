import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../view_models/app_view_model.dart';

class MonthPlanningModal {
  static Future<void> showMonthPlanningModal(
    BuildContext context, {
    required AppViewModel viewModel,
    String? initialMonth,
  }) async {
    String targetMonth = initialMonth ?? viewModel.selectedPeriodMonth;
    String startDate = PeriodHelper.defaultStartDateForMonth(targetMonth);
    await viewModel.setSelectedPeriodMonth(targetMonth);

    if (!context.mounted) return;
    final selectedStudentIds = <int>{
      for (final s in viewModel.students)
        if (viewModel.cycleForStudentInMonth(s.id, targetMonth) == null) s.id,
    };

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final c = context.academyColors;
            final cs = Theme.of(context).colorScheme;
            final students = viewModel.students;
            final plannedForMonth =
                viewModel.selectedMonthCycles
                    .where((cy) => cy.status == BillingCycleStatus.planned)
                    .toList();
            final isStartMonth =
                viewModel.settings.planningStartMonth == targetMonth;

            return AppBottomSheet(
              title: 'Organizar Meses y Punto de Inicio',
              subtitle:
                  'Prepara meses próximos sin cerrar el mes actual',
              icon: Icons.event_note_rounded,
              footer: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selectedStudentIds.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.event_note_rounded),
                        label: Text(
                          'Planificar ${PeriodHelper.formatMonth(targetMonth)} (${selectedStudentIds.length})',
                        ),
                        onPressed: () async {
                          final created = await viewModel.planMonthCycles(
                            periodMonth: targetMonth,
                            startDate: startDate,
                            studentIds: selectedStudentIds.toList(),
                          );
                          if (sheetCtx.mounted) {
                            Navigator.of(sheetCtx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Se planificaron $created ciclos para ${PeriodHelper.formatMonth(targetMonth)} (inicio: $startDate)',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  if (plannedForMonth.isNotEmpty) ...[
                    if (selectedStudentIds.isNotEmpty) const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          'Activar Mes (${plannedForMonth.length} planeados)',
                        ),
                        onPressed: () async {
                          final activated = await viewModel
                              .activatePlannedMonth(targetMonth);
                          if (sheetCtx.mounted) {
                            Navigator.of(sheetCtx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Se activaron $activated ciclos de ${PeriodHelper.formatMonth(targetMonth)}',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: c.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: () async {
                            final next = PeriodHelper.addMonths(
                              targetMonth,
                              -1,
                            );
                            await viewModel.setSelectedPeriodMonth(next);
                            setModalState(() {
                              targetMonth = next;
                              startDate = PeriodHelper.defaultStartDateForMonth(
                                next,
                              );
                              selectedStudentIds
                                ..clear()
                                ..addAll(
                                  students
                                      .where(
                                        (s) =>
                                            viewModel.cycleForStudentInMonth(
                                              s.id,
                                              next,
                                            ) ==
                                            null,
                                      )
                                      .map((s) => s.id),
                                );
                            });
                          },
                        ),
                        Expanded(
                          child: Text(
                            PeriodHelper.formatMonth(targetMonth),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: () async {
                            final next = PeriodHelper.addMonths(targetMonth, 1);
                            await viewModel.setSelectedPeriodMonth(next);
                            setModalState(() {
                              targetMonth = next;
                              startDate = PeriodHelper.defaultStartDateForMonth(
                                next,
                              );
                              selectedStudentIds
                                ..clear()
                                ..addAll(
                                  students
                                      .where(
                                        (s) =>
                                            viewModel.cycleForStudentInMonth(
                                              s.id,
                                              next,
                                            ) ==
                                            null,
                                      )
                                      .map((s) => s.id),
                                );
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                        ),
                        label: Text('Inicio: $startDate'),
                        onPressed: () async {
                          final parsed =
                              DateTime.tryParse(startDate) ?? DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: parsed,
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2032),
                          );
                          if (picked != null) {
                            setModalState(() {
                              startDate =
                                  '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                            });
                          }
                        },
                      ),
                      ActionChip(
                        avatar: Icon(
                          isStartMonth
                              ? Icons.flag_rounded
                              : Icons.outlined_flag_rounded,
                          size: 16,
                          color: isStartMonth ? c.success : cs.primary,
                        ),
                        label: Text(
                          isStartMonth
                              ? 'Punto de inicio actual'
                              : 'Marcar como punto de inicio',
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () async {
                          await viewModel.updateSettings(
                            viewModel.settings.copyWith(
                              planningStartMonth: targetMonth,
                            ),
                          );
                          setModalState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Alumnos para ${PeriodHelper.formatMonth(targetMonth)} (${selectedStudentIds.length})',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  if (students.isEmpty)
                    Text(
                      'No hay estudiantes activos para planificar.',
                      style: TextStyle(color: c.textSecondary),
                    )
                  else
                    Material(
                      color: c.surfaceSubtle,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: c.borderSubtle),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 240),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: students.length,
                          itemBuilder: (_, idx) {
                            final st = students[idx];
                            final existingCycle = viewModel
                                .cycleForStudentInMonth(st.id, targetMonth);
                            if (existingCycle != null) {
                              return ListTile(
                                dense: true,
                                leading: Icon(
                                  Icons.check_circle_rounded,
                                  color: c.success,
                                  size: 20,
                                ),
                                title: Text(
                                  st.fullName,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                subtitle: Text(
                                  'Ya registrado (${existingCycle.status.label}) • ${CopFormatter.format(existingCycle.totalPrice)}',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                              );
                            }
                            return CheckboxListTile(
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: selectedStudentIds.contains(st.id),
                              title: Text(
                                st.fullName,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${st.instrumentsSummary} • ${st.isScholarship ? "${st.scholarshipBadgeLabel} • " : ""}${CopFormatter.format(st.netDefaultPrice)}',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              onChanged: (v) {
                                setModalState(() {
                                  if (v == true) {
                                    selectedStudentIds.add(st.id);
                                  } else {
                                    selectedStudentIds.remove(st.id);
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ),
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
