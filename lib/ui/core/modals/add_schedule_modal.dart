import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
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

    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _AddScheduleSheet(
        viewModel: viewModel,
        preselectedStudent: preselectedStudent,
        initialDayOfWeek: initialDayOfWeek,
      ),
    );
  }
}

class _AddScheduleSheet extends StatefulWidget {
  final AppViewModel viewModel;
  final Student? preselectedStudent;
  final int? initialDayOfWeek;

  const _AddScheduleSheet({
    required this.viewModel,
    this.preselectedStudent,
    this.initialDayOfWeek,
  });

  @override
  State<_AddScheduleSheet> createState() => _AddScheduleSheetState();
}

class _AddScheduleSheetState extends State<_AddScheduleSheet> {
  static const _commonHours = [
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

  late int _selectedStudentId;
  late int _selectedDay;
  late final TextEditingController _timeController;
  late final TextEditingController _roomController;

  @override
  void initState() {
    super.initState();
    final students = widget.viewModel.students;
    _selectedStudentId = widget.preselectedStudent?.id ?? students.first.id;
    _selectedDay = widget.initialDayOfWeek ?? DateTime.now().weekday;
    final initialStudent =
        widget.preselectedStudent ??
        widget.viewModel.findStudentById(_selectedStudentId);
    _timeController = TextEditingController(text: '16:00');
    _roomController = TextEditingController(
      text:
          initialStudent?.modality == Modality.particular
              ? 'Domicilio / Virtual'
              : (widget.viewModel.rooms.isNotEmpty
                  ? widget.viewModel.rooms.first.name
                  : 'Salón 1'),
    );
    _timeController.addListener(_onScheduleFieldsChanged);
    _roomController.addListener(_onScheduleFieldsChanged);
  }

  void _onScheduleFieldsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _timeController.removeListener(_onScheduleFieldsChanged);
    _roomController.removeListener(_onScheduleFieldsChanged);
    _timeController.dispose();
    _roomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final students = widget.viewModel.students;
    final commonRooms =
        widget.viewModel.rooms.isNotEmpty
            ? widget.viewModel.rooms.map((r) => r.name).toList()
            : const ['Salón 1', 'Salón 2', 'Domicilio', 'Virtual'];

    final targetStudent =
        widget.preselectedStudent ??
        widget.viewModel.findStudentById(_selectedStudentId);
    final conflicts =
        targetStudent == null
            ? const <ScheduleConflict>[]
            : widget.viewModel.findScheduleConflicts(
              dayOfWeek: _selectedDay,
              startTime:
                  _timeController.text.trim().isNotEmpty
                      ? _timeController.text.trim()
                      : '16:00',
              durationMinutes: 60,
              teacherId: targetStudent.teacherId,
              roomName:
                  _roomController.text.trim().isNotEmpty
                      ? _roomController.text.trim()
                      : 'Salón 1',
            );

    return AppBottomSheet(
      title:
          widget.preselectedStudent != null
              ? 'Agendar Horario • ${widget.preselectedStudent!.fullName}'
              : 'Agendar Horario Semanal',
      icon: Icons.event_available_rounded,
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: const Icon(Icons.event_available_rounded),
          label: const Text('Guardar Horario en la Agenda'),
          onPressed: () async {
            final student =
                widget.preselectedStudent ??
                widget.viewModel.findStudentById(_selectedStudentId);
            if (student == null) return;
            await widget.viewModel.addScheduleSlot(
              studentId: student.id,
              teacherId: student.teacherId,
              dayOfWeek: _selectedDay,
              startTime:
                  _timeController.text.trim().isNotEmpty
                      ? _timeController.text.trim()
                      : '16:00',
              room:
                  _roomController.text.trim().isNotEmpty
                      ? _roomController.text.trim()
                      : 'Salón 1',
            );
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.preselectedStudent == null) ...[
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _selectedStudentId,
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
                  final st = widget.viewModel.findStudentById(val);
                  setState(() {
                    _selectedStudentId = val;
                    if (st != null) {
                      _roomController.text =
                          st.modality == Modality.particular
                              ? 'Domicilio / Virtual'
                              : (widget.viewModel.rooms.isNotEmpty
                                  ? widget.viewModel.rooms.first.name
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
                  final isSelected = _selectedDay == entry.key;
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(entry.value),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedDay = entry.key),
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
                _commonHours.map((h) {
                  final isSelected = _timeController.text.trim() == h;
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(h),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _timeController.text = h),
                  );
                }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _timeController,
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
                    setState(() => _timeController.text = '$hh:$mm');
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
                    onPressed: () => setState(() => _roomController.text = r),
                  );
                }).toList(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _roomController,
            decoration: const InputDecoration(
              labelText: 'Salón / Domicilio / Virtual',
              prefixIcon: Icon(Icons.meeting_room_outlined),
            ),
          ),
          if (conflicts.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.warningContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.warning.withValues(alpha: 0.45)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_rounded, size: 18, color: c.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Cruce detectado (${conflicts.first.reason}): '
                      '${conflicts.first.existing.startTime} en ${conflicts.first.existing.roomName} '
                      '(${conflicts.first.existing.instrument}).',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
