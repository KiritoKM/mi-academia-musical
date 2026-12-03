import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../view_models/app_view_model.dart';

class ScheduleModals {
  static Future<void> showRoomsManagerModal(
    BuildContext context, {
    required AppViewModel viewModel,
  }) async {
    Future<void> showRoomEditor({Room? existing}) async {
      final ctrl = TextEditingController(text: existing?.name ?? '');
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) {
          return AlertDialog(
            title: Text(
              existing != null ? 'Renombrar Salón / Sede' : 'Nuevo Salón / Sede',
            ),
            content: TextField(
              controller: ctrl,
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
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () async {
                  if (ctrl.text.trim().isEmpty) return;
                  await viewModel.saveRoom(id: existing?.id, name: ctrl.text);
                  if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      );
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final rooms = viewModel.rooms;
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Salones y Lugares de Clase',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                    Text(
                      'Personaliza o renombra tus salones (ej. Iglesia, Escuelita, Domicilio). Al renombrar uno, todos los horarios asociados se actualizan automáticamente.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...rooms.map((room) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F7FB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E6F3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 20,
                              color: AppTheme.primaryColor,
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
                              onPressed: () => showRoomEditor(existing: room),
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
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.add_location_alt_outlined),
                        label: const Text('Agregar Nuevo Salón / Sede'),
                        onPressed: () => showRoomEditor(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  static Future<void> showClassScheduleFormModal(
    BuildContext context, {
    required AppViewModel viewModel,
    ClassSchedule? existing,
    int? initialDayOfWeek,
  }) async {
    int selectedDay =
        existing?.dayOfWeek ?? initialDayOfWeek ?? DateTime.now().weekday;
    int selectedDuration = existing?.durationMinutes ?? 60;
    int selectedTeacherId =
        existing?.teacherId ??
        (viewModel.teachers.isNotEmpty ? viewModel.teachers.first.id : 1);
    int? selectedRoomId = existing?.roomId;
    String selectedRoomName =
        existing?.roomName ??
        (viewModel.rooms.isNotEmpty ? viewModel.rooms.first.name : 'Salón 1');
    final timeController = TextEditingController(
      text: existing?.startTime ?? '17:00',
    );
    final titleController = TextEditingController(text: existing?.title ?? '');
    final instrumentController = TextEditingController(
      text: existing?.instrument ?? 'Guitarra',
    );
    final selectedStudentIds = <int>{
      if (existing != null) ...existing.enrollments.map((e) => e.studentId),
    };

    const commonHours = [
      '09:00',
      '10:00',
      '14:00',
      '15:00',
      '16:00',
      '17:00',
      '18:00',
      '19:00',
    ];
    const durations = [45, 60, 90, 120];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final rooms = viewModel.rooms;
            final students = viewModel.students;
            final endTime = PeriodHelper.computeEndTime(
              timeController.text.trim(),
              selectedDuration,
            );

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            existing != null
                                ? 'Editar Bloque de Horario'
                                : 'Crear Horario Semanal',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cerrar',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                    Text(
                      'Crea el bloque horario (ej. Lunes 17:00 - 18:00) y asigna uno o varios estudiantes.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del grupo / horario (opcional)',
                        hintText: 'Ej. Grupo Guitarra Tarde / Clase Personalizada',
                        prefixIcon: Icon(Icons.label_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Día de la semana:',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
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
                              selected: selectedDay == entry.key,
                              onSelected: (_) {
                                setModalState(() => selectedDay = entry.key);
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Hora (${timeController.text.trim()} - $endTime):',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          commonHours.map((h) {
                            return ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                h,
                                style: const TextStyle(fontSize: 12),
                              ),
                              selected: timeController.text.trim() == h,
                              onSelected: (_) {
                                setModalState(() => timeController.text = h);
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: timeController,
                            onChanged: (_) => setModalState(() {}),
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
                              setModalState(() {
                                timeController.text =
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
                          durations.map((dur) {
                            return ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                '$dur min',
                                style: const TextStyle(fontSize: 12),
                              ),
                              selected: selectedDuration == dur,
                              onSelected: (_) {
                                setModalState(() => selectedDuration = dur);
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Salón / Sede:',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.edit_location_alt, size: 16),
                          label: const Text('Editar salones'),
                          onPressed: () async {
                            await showRoomsManagerModal(
                              context,
                              viewModel: viewModel,
                            );
                            setModalState(() {
                              if (viewModel.rooms.isNotEmpty &&
                                  !viewModel.rooms.any(
                                    (r) => r.name == selectedRoomName,
                                  )) {
                                selectedRoomId = viewModel.rooms.first.id;
                                selectedRoomName = viewModel.rooms.first.name;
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
                                (selectedRoomId != null &&
                                    selectedRoomId == r.id) ||
                                selectedRoomName == r.name;
                            return ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                r.name,
                                style: const TextStyle(fontSize: 12),
                              ),
                              selected: selected,
                              onSelected: (_) {
                                setModalState(() {
                                  selectedRoomId = r.id;
                                  selectedRoomName = r.name;
                                });
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: selectedTeacherId,
                      decoration: const InputDecoration(
                        labelText: 'Profesor que dicta el horario',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items:
                          viewModel.teachers.map((t) {
                            return DropdownMenuItem<int>(
                              value: t.id,
                              child: Text(
                                t.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedTeacherId = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: instrumentController,
                      decoration: const InputDecoration(
                        labelText: 'Instrumento / Área del horario',
                        hintText: 'Ej. Guitarra, Piano, Técnica Vocal, Mixto',
                        prefixIcon: Icon(Icons.music_note_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Estudiantes en este horario (${selectedStudentIds.length} seleccionados):',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (students.isEmpty)
                      Text(
                        'Aún no hay alumnos registrados. Puedes guardar este horario vacío y asignar alumnos después.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade600,
                        ),
                      )
                    else
                      Material(
                        color: const Color(0xFFF8F9FD),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: Color(0xFFE3E6F0)),
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 210),
                          child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: students.length,
                          itemBuilder: (_, idx) {
                            final st = students[idx];
                            final checked = selectedStudentIds.contains(st.id);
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
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.event_available_rounded),
                        label: const Text('Guardar Horario en la Agenda'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          await viewModel.saveClassSchedule(
                            id: existing?.id,
                            title: titleController.text,
                            dayOfWeek: selectedDay,
                            startTime: timeController.text,
                            durationMinutes: selectedDuration,
                            roomId: selectedRoomId,
                            roomName: selectedRoomName,
                            teacherId: selectedTeacherId,
                            instrument: instrumentController.text,
                            enrolledStudentIds: selectedStudentIds.toList(),
                          );
                          if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  static Future<void> showManageEnrollmentsModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required ClassSchedule schedule,
  }) async {
    final selectedIds = <int>{
      ...schedule.enrollments.map((e) => e.studentId),
    };

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final students = viewModel.students;
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Asignar Alumnos • ${schedule.dayLabel} ${schedule.timeRangeLabel}',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                  Text(
                    '${schedule.roomName} • ${schedule.displayTitle}',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: students.length,
                      itemBuilder: (_, idx) {
                        final st = students[idx];
                        return CheckboxListTile(
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: selectedIds.contains(st.id),
                          title: Text(st.fullName),
                          subtitle: Text(st.instrumentsSummary),
                          onChanged: (v) {
                            setModalState(() {
                              if (v == true) {
                                selectedIds.add(st.id);
                              } else {
                                selectedIds.remove(st.id);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final list = selectedIds.map((sid) {
                          return (
                            studentId: sid,
                            instrument: schedule.instrument,
                          );
                        }).toList();
                        await viewModel.setScheduleEnrollments(
                          schedule.id,
                          list,
                        );
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                      },
                      child: Text(
                        'Guardar (${selectedIds.length} ${selectedIds.length == 1 ? "alumno" : "alumnos"})',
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

    final statusByStudent = <int, AttendanceStatus>{
      for (final s in enrolledStudents) s.id: AttendanceStatus.vista,
    };
    final topicController = TextEditingController();
    final homeworkController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Pasar Lista Grupal (${enrolledStudents.length})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                    Text(
                      '${schedule.dayLabel} ${schedule.timeRangeLabel} • ${schedule.roomName}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...enrolledStudents.map((student) {
                      final currentStatus =
                          statusByStudent[student.id] ?? AttendanceStatus.vista;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FD),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE3E6F0)),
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
                                        setModalState(() {
                                          statusByStudent[student.id] = st;
                                        });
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
                      controller: topicController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Tema visto en la clase',
                        prefixIcon: Icon(Icons.menu_book_rounded),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: homeworkController,
                      decoration: const InputDecoration(
                        labelText: 'Tarea para practicar',
                        prefixIcon: Icon(Icons.assignment_turned_in_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Guardar Asistencia del Grupo'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          final entries =
                              enrolledStudents.map((st) {
                                final status =
                                    statusByStudent[st.id] ??
                                    AttendanceStatus.vista;
                                return (
                                  cycleId: st.activeCycle!.id,
                                  studentId: st.id,
                                  teacherId: schedule.teacherId,
                                  status: status,
                                  countsAsTaken: status.defaultCountsAsTaken,
                                  instrument: schedule.instrument,
                                  teacherRateOverride: null as double?,
                                );
                              }).toList();

                          await viewModel.recordGroupAttendance(
                            entries: entries,
                            topicNotes: topicController.text,
                            homework: homeworkController.text,
                          );
                          if (sheetCtx.mounted) {
                            Navigator.of(sheetCtx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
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
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
