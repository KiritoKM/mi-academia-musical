import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../view_models/app_view_model.dart';
import '../widgets/app_bottom_sheet.dart';
import 'student_form_modal.dart';

class AddScheduleModal {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
    Student? preselectedStudent,
    int? initialDayOfWeek,
  }) async {
    final students = viewModel.students;
    if (students.isEmpty && preselectedStudent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Primero crea un estudiante para poder asignarle un horario semanal.',
          ),
        ),
      );
      await StudentFormModal.show(context, viewModel: viewModel);
      return;
    }

    int selectedStudentId = preselectedStudent?.id ?? students.first.id;
    int selectedDay = initialDayOfWeek ?? DateTime.now().weekday;
    final initialStudent =
        preselectedStudent ?? viewModel.findStudentById(selectedStudentId);
    final timeController = TextEditingController(text: '16:00');
    final roomController = TextEditingController(
      text:
          initialStudent?.modality == Modality.particular
              ? 'Domicilio / Virtual'
              : (viewModel.rooms.isNotEmpty
                  ? viewModel.rooms.first.name
                  : 'Salón 1'),
    );

    const commonHours = [
      '09:00',
      '10:00',
      '11:00',
      '14:00',
      '15:00',
      '16:00',
      '17:00',
      '18:00',
      '19:00',
    ];
    final commonRooms =
        viewModel.rooms.isNotEmpty
            ? viewModel.rooms.map((r) => r.name).toList()
            : const ['Salón 1', 'Salón 2', 'Domicilio', 'Virtual'];

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AppBottomSheet(
              title:
                  preselectedStudent != null
                      ? 'Agendar Horario • ${preselectedStudent.fullName}'
                      : 'Agendar Horario Semanal',
              icon: Icons.event_available_rounded,
              footer: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.event_available_rounded),
                  label: const Text('Guardar Horario en la Agenda'),
                  onPressed: () async {
                    final student =
                        preselectedStudent ??
                        viewModel.findStudentById(selectedStudentId);
                    if (student == null) return;
                    await viewModel.addScheduleSlot(
                      studentId: student.id,
                      teacherId: student.teacherId,
                      dayOfWeek: selectedDay,
                      startTime:
                          timeController.text.trim().isNotEmpty
                              ? timeController.text.trim()
                              : '16:00',
                      room:
                          roomController.text.trim().isNotEmpty
                              ? roomController.text.trim()
                              : 'Salón 1',
                    );
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                    }
                  },
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (preselectedStudent == null) ...[
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: selectedStudentId,
                      decoration: const InputDecoration(
                        labelText: 'Estudiante',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      items:
                          students.map((s) {
                            return DropdownMenuItem<int>(
                              value: s.id,
                              child: Text(
                                '${s.fullName} (${s.instrument})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          final st = viewModel.findStudentById(val);
                          setModalState(() {
                            selectedStudentId = val;
                            if (st != null) {
                              roomController.text =
                                  st.modality == Modality.particular
                                      ? 'Domicilio / Virtual'
                                      : (viewModel.rooms.isNotEmpty
                                          ? viewModel.rooms.first.name
                                          : 'Salón 1');
                            }
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                  Text(
                    'Día de la semana',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children:
                        ScheduleSlot.dayNames.entries.map((entry) {
                          final isSelected = selectedDay == entry.key;
                          return ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(entry.value),
                            selected: isSelected,
                            onSelected: (_) {
                              setModalState(() => selectedDay = entry.key);
                            },
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Hora de inicio',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children:
                        commonHours.map((h) {
                          final isSelected = timeController.text.trim() == h;
                          return ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(h),
                            selected: isSelected,
                            onSelected: (_) {
                              setModalState(() => timeController.text = h);
                            },
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: timeController,
                          decoration: const InputDecoration(
                            labelText: 'Hora (ej. 16:00)',
                            prefixIcon: Icon(Icons.schedule_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.access_time_rounded, size: 18),
                        label: const Text('Reloj'),
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: const TimeOfDay(hour: 16, minute: 0),
                          );
                          if (picked != null) {
                            final hh = picked.hour.toString().padLeft(2, '0');
                            final mm = picked.minute.toString().padLeft(2, '0');
                            setModalState(() {
                              timeController.text = '$hh:$mm';
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Salón o lugar',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children:
                        commonRooms.map((r) {
                          return ActionChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(r),
                            onPressed: () {
                              setModalState(() => roomController.text = r);
                            },
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: roomController,
                    decoration: const InputDecoration(
                      labelText: 'Salón / Domicilio / Virtual',
                      prefixIcon: Icon(Icons.meeting_room_outlined),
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
