import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../view_models/app_view_model.dart';

class ScheduleModals {
  static Future<void> showRoomsManagerModal(
    BuildContext context, {
    required AppViewModel viewModel,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _RoomsManagerSheet(viewModel: viewModel),
    );
  }

  static Future<void> showClassScheduleFormModal(
    BuildContext context, {
    required AppViewModel viewModel,
    ClassSchedule? existing,
    int? initialDayOfWeek,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _ClassScheduleFormSheet(
        viewModel: viewModel,
        existing: existing,
        initialDayOfWeek: initialDayOfWeek,
      ),
    );
  }

  static Future<void> showManageEnrollmentsModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required ClassSchedule schedule,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _ManageEnrollmentsSheet(
        viewModel: viewModel,
        schedule: schedule,
      ),
    );
  }

  static Future<void> showGroupAttendanceModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required ClassSchedule schedule,
  }) async {
    final enrolledStudents =
        schedule.enrollments
            .map((e) => viewModel.findStudentById(e.studentId))
            .whereType<Student>()
            .where((s) => s.activeCycle != null)
            .toList();

    if (enrolledStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Asigna alumnos con ciclo activo a este horario para pasar lista.',
          ),
        ),
      );
      return;
    }

    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _GroupAttendanceSheet(
        viewModel: viewModel,
        schedule: schedule,
        enrolledStudents: enrolledStudents,
      ),
    );
  }
}

class _RoomsManagerSheet extends StatelessWidget {
  final AppViewModel viewModel;

  const _RoomsManagerSheet({required this.viewModel});

  Future<void> _showRoomEditor(BuildContext context, {Room? existing}) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _RoomEditorDialog(viewModel: viewModel, existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = context.academyColors;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final rooms = viewModel.rooms;
        return AppBottomSheet(
          title: 'Salones y Lugares de Clase',
          subtitle:
              'Personaliza o renombra tus salones (ej. Iglesia, Escuelita, Domicilio). Al renombrar uno, todos los horarios asociados se actualizan automáticamente.',
          icon: Icons.meeting_room_outlined,
          footer: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Agregar Nuevo Salón / Sede'),
              onPressed: () => _showRoomEditor(context),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...rooms.map((room) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: c.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 20,
                        color: cs.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          room.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Renombrar',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.edit_outlined, size: 19),
                        onPressed:
                            () => _showRoomEditor(context, existing: room),
                      ),
                      if (rooms.length > 1)
                        IconButton(
                          tooltip: 'Eliminar',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                          ),
                          onPressed: () => viewModel.deleteRoom(room.id),
                        ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _RoomEditorDialog extends StatefulWidget {
  final AppViewModel viewModel;
  final Room? existing;

  const _RoomEditorDialog({required this.viewModel, this.existing});

  @override
  State<_RoomEditorDialog> createState() => _RoomEditorDialogState();
}

class _RoomEditorDialogState extends State<_RoomEditorDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.existing?.name ?? '');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing != null
            ? 'Renombrar Salón / Sede'
            : 'Nuevo Salón / Sede',
      ),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Nombre del lugar',
          hintText: 'Ej. Iglesia, Escuelita, Domicilio, Virtual',
          prefixIcon: Icon(Icons.meeting_room_outlined),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () async {
            if (_ctrl.text.trim().isEmpty) return;
            await widget.viewModel.saveRoom(
              id: widget.existing?.id,
              name: _ctrl.text,
            );
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _ClassScheduleFormSheet extends StatefulWidget {
  final AppViewModel viewModel;
  final ClassSchedule? existing;
  final int? initialDayOfWeek;

  const _ClassScheduleFormSheet({
    required this.viewModel,
    this.existing,
    this.initialDayOfWeek,
  });

  @override
  State<_ClassScheduleFormSheet> createState() =>
      _ClassScheduleFormSheetState();
}

class _ClassScheduleFormSheetState extends State<_ClassScheduleFormSheet> {
  static const _commonHours = [
    '09:00',
    '10:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
    '18:00',
    '19:00',
  ];
  static const _durations = [45, 60, 90, 120];

  late int _selectedDay;
  late int _selectedDuration;
  late int _selectedTeacherId;
  int? _selectedRoomId;
  late String _selectedRoomName;
  late final TextEditingController _timeController;
  late final TextEditingController _titleController;
  late final TextEditingController _instrumentController;
  late final Set<int> _selectedStudentIds;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _selectedDay =
        existing?.dayOfWeek ?? widget.initialDayOfWeek ?? DateTime.now().weekday;
    _selectedDuration = existing?.durationMinutes ?? 60;
    _selectedTeacherId =
        existing?.teacherId ??
        (widget.viewModel.teachers.isNotEmpty
            ? widget.viewModel.teachers.first.id
            : 1);
    _selectedRoomId = existing?.roomId;
    _selectedRoomName =
        existing?.roomName ??
        (widget.viewModel.rooms.isNotEmpty
            ? widget.viewModel.rooms.first.name
            : 'Salón 1');
    _timeController = TextEditingController(
      text: existing?.startTime ?? '17:00',
    );
    _titleController = TextEditingController(text: existing?.title ?? '');
    _instrumentController = TextEditingController(
      text: existing?.instrument ?? 'Guitarra',
    );
    _selectedStudentIds = <int>{
      if (existing != null) ...existing.enrollments.map((e) => e.studentId),
    };
  }

  @override
  void dispose() {
    _timeController.dispose();
    _titleController.dispose();
    _instrumentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final rooms = widget.viewModel.rooms;
    final students = widget.viewModel.students;
    final startTime = _timeController.text.trim();
    final endTime = PeriodHelper.computeEndTime(startTime, _selectedDuration);

    final conflicts = widget.viewModel.findScheduleConflicts(
      dayOfWeek: _selectedDay,
      startTime: startTime.isNotEmpty ? startTime : '17:00',
      durationMinutes: _selectedDuration,
      teacherId: _selectedTeacherId,
      roomName: _selectedRoomName,
      excludeScheduleId: widget.existing?.id,
    );

    return AppBottomSheet(
      title:
          widget.existing != null
              ? 'Editar Bloque de Horario'
              : 'Crear Horario Semanal',
      subtitle:
          'Crea el bloque horario (ej. Lunes 17:00 - 18:00) y asigna uno o varios estudiantes.',
      icon: Icons.event_available_rounded,
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: const Icon(Icons.event_available_rounded),
          label: const Text('Guardar Horario en la Agenda'),
          onPressed: () async {
            await widget.viewModel.saveClassSchedule(
              id: widget.existing?.id,
              title: _titleController.text,
              dayOfWeek: _selectedDay,
              startTime: _timeController.text,
              durationMinutes: _selectedDuration,
              roomId: _selectedRoomId,
              roomName: _selectedRoomName,
              teacherId: _selectedTeacherId,
              instrument: _instrumentController.text,
              enrolledStudentIds: _selectedStudentIds.toList(),
            );
            if (context.mounted) Navigator.of(context).pop();
          },
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nombre del grupo / horario (opcional)',
              hintText: 'Ej. Grupo Guitarra Tarde / Clase Personalizada',
              prefixIcon: Icon(Icons.label_outline_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Día de la semana:',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children:
                ScheduleSlot.dayNames.entries.map((entry) {
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      entry.value,
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: _selectedDay == entry.key,
                    onSelected: (_) => setState(() => _selectedDay = entry.key),
                  );
                }).toList(),
          ),
          const SizedBox(height: 12),
          Text(
            'Hora ($startTime - $endTime):',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children:
                _commonHours.map((h) {
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(h, style: const TextStyle(fontSize: 12)),
                    selected: startTime == h,
                    onSelected: (_) => setState(() => _timeController.text = h),
                  );
                }).toList(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _timeController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Hora inicio',
                    prefixIcon: Icon(Icons.schedule_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.access_time_rounded, size: 18),
                label: const Text('Reloj'),
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 17, minute: 0),
                  );
                  if (picked != null) {
                    setState(() {
                      _timeController.text =
                          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                    });
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children:
                _durations.map((dur) {
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text('$dur min', style: const TextStyle(fontSize: 12)),
                    selected: _selectedDuration == dur,
                    onSelected: (_) => setState(() => _selectedDuration = dur),
                  );
                }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Salón / Sede:',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              TextButton.icon(
                icon: const Icon(Icons.edit_location_alt, size: 16),
                label: const Text('Editar salones'),
                onPressed: () async {
                  await ScheduleModals.showRoomsManagerModal(
                    context,
                    viewModel: widget.viewModel,
                  );
                  if (!mounted) return;
                  setState(() {
                    if (widget.viewModel.rooms.isNotEmpty &&
                        !widget.viewModel.rooms.any(
                          (r) => r.name == _selectedRoomName,
                        )) {
                      _selectedRoomId = widget.viewModel.rooms.first.id;
                      _selectedRoomName = widget.viewModel.rooms.first.name;
                    }
                  });
                },
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children:
                rooms.map((r) {
                  final selected =
                      (_selectedRoomId != null && _selectedRoomId == r.id) ||
                      _selectedRoomName == r.name;
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(r.name, style: const TextStyle(fontSize: 12)),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedRoomId = r.id;
                        _selectedRoomName = r.name;
                      });
                    },
                  );
                }).toList(),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _selectedTeacherId,
            decoration: const InputDecoration(
              labelText: 'Profesor que dicta el horario',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            items:
                widget.viewModel.teachers.map((t) {
                  return DropdownMenuItem<int>(
                    value: t.id,
                    child: Text(t.name, overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedTeacherId = val);
              }
            },
          ),
          if (conflicts.isNotEmpty) ...[
            const SizedBox(height: 10),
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
                      '${conflicts.first.existing.startTime} - '
                      '${conflicts.first.existing.endTime} en '
                      '${conflicts.first.existing.roomName} '
                      '(${conflicts.first.existing.displayTitle}).',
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
          const SizedBox(height: 10),
          TextField(
            controller: _instrumentController,
            decoration: const InputDecoration(
              labelText: 'Instrumento / Área del horario',
              hintText: 'Ej. Guitarra, Piano, Técnica Vocal, Mixto',
              prefixIcon: Icon(Icons.music_note_rounded),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Estudiantes en este horario (${_selectedStudentIds.length} seleccionados):',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          if (students.isEmpty)
            Text(
              'Aún no hay alumnos registrados. Puedes guardar este horario vacío y asignar alumnos después.',
              style: TextStyle(fontSize: 12.5, color: c.textSecondary),
            )
          else
            Material(
              color: c.surfaceSubtle,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: c.borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 210),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: students.length,
                  itemBuilder: (_, idx) {
                    final st = students[idx];
                    final checked = _selectedStudentIds.contains(st.id);
                    return CheckboxListTile(
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: checked,
                      title: Text(
                        st.fullName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        st.instrumentsSummary,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      onChanged: (v) {
                        setState(() {
                          if (v == true) {
                            _selectedStudentIds.add(st.id);
                          } else {
                            _selectedStudentIds.remove(st.id);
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
  }
}

class _ManageEnrollmentsSheet extends StatefulWidget {
  final AppViewModel viewModel;
  final ClassSchedule schedule;

  const _ManageEnrollmentsSheet({
    required this.viewModel,
    required this.schedule,
  });

  @override
  State<_ManageEnrollmentsSheet> createState() =>
      _ManageEnrollmentsSheetState();
}

class _ManageEnrollmentsSheetState extends State<_ManageEnrollmentsSheet> {
  late final Set<int> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = <int>{
      ...widget.schedule.enrollments.map((e) => e.studentId),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final students = widget.viewModel.students;

    return AppBottomSheet(
      title:
          'Asignar Alumnos • ${widget.schedule.dayLabel} ${widget.schedule.timeRangeLabel}',
      subtitle:
          '${widget.schedule.roomName} • ${widget.schedule.displayTitle}',
      icon: Icons.group_add_outlined,
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: Text('Guardar Alumnos (${_selectedIds.length})'),
          onPressed: () async {
            final list =
                _selectedIds.map((sid) {
                  return (
                    studentId: sid,
                    instrument: widget.schedule.instrument,
                  );
                }).toList();
            await widget.viewModel.setScheduleEnrollments(
              widget.schedule.id,
              list,
            );
            if (context.mounted) Navigator.of(context).pop();
          },
        ),
      ),
      child: Material(
        color: c.surfaceSubtle,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: c.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 340),
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: students.length,
            itemBuilder: (_, idx) {
              final st = students[idx];
              return CheckboxListTile(
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: _selectedIds.contains(st.id),
                title: Text(st.fullName),
                subtitle: Text(st.instrumentsSummary),
                onChanged: (v) {
                  setState(() {
                    if (v == true) {
                      _selectedIds.add(st.id);
                    } else {
                      _selectedIds.remove(st.id);
                    }
                  });
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GroupAttendanceSheet extends StatefulWidget {
  final AppViewModel viewModel;
  final ClassSchedule schedule;
  final List<Student> enrolledStudents;

  const _GroupAttendanceSheet({
    required this.viewModel,
    required this.schedule,
    required this.enrolledStudents,
  });

  @override
  State<_GroupAttendanceSheet> createState() => _GroupAttendanceSheetState();
}

class _GroupAttendanceSheetState extends State<_GroupAttendanceSheet> {
  late final Map<int, AttendanceStatus> _statusByStudent;
  final TextEditingController _topicController = TextEditingController();
  final TextEditingController _homeworkController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _statusByStudent = <int, AttendanceStatus>{
      for (final s in widget.enrolledStudents) s.id: AttendanceStatus.vista,
    };
  }

  @override
  void dispose() {
    _topicController.dispose();
    _homeworkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final messenger = ScaffoldMessenger.of(context);

    return AppBottomSheet(
      title: 'Pasar Lista Grupal (${widget.enrolledStudents.length})',
      subtitle:
          '${widget.schedule.dayLabel} ${widget.schedule.timeRangeLabel} • ${widget.schedule.roomName}',
      icon: Icons.fact_check_outlined,
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Guardar Asistencia del Grupo'),
          onPressed: () async {
            final entries =
                widget.enrolledStudents.map((st) {
                  final status =
                      _statusByStudent[st.id] ?? AttendanceStatus.vista;
                  return (
                    cycleId: st.activeCycle!.id,
                    studentId: st.id,
                    teacherId: widget.schedule.teacherId,
                    status: status,
                    countsAsTaken: status.defaultCountsAsTaken,
                    instrument: widget.schedule.instrument,
                    teacherRateOverride: null as double?,
                  );
                }).toList();

            HapticFeedback.lightImpact();
            await widget.viewModel.recordGroupAttendance(
              entries: entries,
              topicNotes: _topicController.text,
              homework: _homeworkController.text,
            );
            if (context.mounted) {
              Navigator.of(context).pop();
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    'Asistencia grupal registrada para ${entries.length} alumnos',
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
          ...widget.enrolledStudents.map((student) {
            final currentStatus =
                _statusByStudent[student.id] ?? AttendanceStatus.vista;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${student.fullName} (${student.classesTaken}/${student.totalClasses})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children:
                        AttendanceStatus.values.map((st) {
                          return ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              st.shortLabel,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            selected: currentStatus == st,
                            onSelected: (_) {
                              setState(() => _statusByStudent[student.id] = st);
                            },
                          );
                        }).toList(),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 6),
          TextField(
            controller: _topicController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Tema visto en la clase',
              prefixIcon: Icon(Icons.menu_book_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _homeworkController,
            decoration: const InputDecoration(
              labelText: 'Tarea para practicar',
              prefixIcon: Icon(Icons.assignment_turned_in_outlined),
            ),
          ),
        ],
      ),
    );
  }
}
