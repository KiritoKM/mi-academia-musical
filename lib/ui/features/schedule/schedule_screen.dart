import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/modals/action_modals.dart';
import '../../view_models/app_view_model.dart';
import '../students/student_detail_screen.dart';
import 'schedule_modals.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int? _selectedDayFilter; // null = Todos los días

  Future<void> _showAddScheduleModal() async {
    await ScheduleModals.showClassScheduleFormModal(
      context,
      viewModel: widget.viewModel,
      initialDayOfWeek: _selectedDayFilter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final daysToShow =
        _selectedDayFilter != null
            ? [_selectedDayFilter!]
            : [1, 2, 3, 4, 5, 6, 7];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      children: [
        // Selector de días + Botón Salones + Botón Agendar
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            const Text(
              'Agenda Semanal de Clases',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.meeting_room_outlined, size: 17),
                  label: const Text('Salones'),
                  onPressed:
                      () => ScheduleModals.showRoomsManagerModal(
                        context,
                        viewModel: widget.viewModel,
                      ),
                ),
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.add_alarm_rounded, size: 18),
                  label: const Text('Agendar Horario'),
                  onPressed: _showAddScheduleModal,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Filtro por día
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Toda la semana'),
                selected: _selectedDayFilter == null,
                onSelected: (_) {
                  setState(() {
                    _selectedDayFilter = null;
                  });
                },
              ),
              const SizedBox(width: 6),
              ...ScheduleSlot.dayNames.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: _selectedDayFilter == entry.key,
                    onSelected: (_) {
                      setState(() {
                        _selectedDayFilter =
                            _selectedDayFilter == entry.key ? null : entry.key;
                      });
                    },
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Filtro por profesor
        if (widget.viewModel.teachers.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Todos los profes'),
                  selected: widget.viewModel.teacherFilterId == null,
                  onSelected: (_) => widget.viewModel.setTeacherFilter(null),
                ),
                const SizedBox(width: 6),
                ...widget.viewModel.teachers.map((t) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text(t.name),
                      selected: widget.viewModel.teacherFilterId == t.id,
                      onSelected:
                          (v) => widget.viewModel.setTeacherFilter(
                            v ? t.id : null,
                          ),
                    ),
                  );
                }),
              ],
            ),
          ),

        const SizedBox(height: 12),

        if (widget.viewModel.classSchedules.isEmpty &&
            _selectedDayFilter == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Aún no tienes horarios semanales agendados',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pulsa "Agendar Horario" para crear bloques de clase (individuales o grupales) y asignar uno o varios estudiantes.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          ),

        // Bloques de horarios por día (soporta grupos e individuales)
        ...daysToShow.map((day) {
          final daySchedules = widget.viewModel.classSchedulesForDay(day);
          if (daySchedules.isEmpty && _selectedDayFilter == null) {
            return const SizedBox.shrink();
          }

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 17,
                        color: AppTheme.primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ScheduleSlot.dayNames[day] ?? 'Día',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                      Text(
                        '${daySchedules.length} ${daySchedules.length == 1 ? "bloque" : "bloques"}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 18),
                  if (daySchedules.isEmpty)
                    Text(
                      'Sin clases agendadas este día.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    )
                  else
                    ...daySchedules.map((sched) {
                      final enrolled = sched.enrollments;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FD),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE6E9F4)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8EAF6),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    sched.timeRangeLabel,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        sched.displayTitle,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.8,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        '${sched.roomName} • ${sched.teacherName ?? "Profe"}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Editar horario',
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  onPressed:
                                      () => ScheduleModals
                                          .showClassScheduleFormModal(
                                            context,
                                            viewModel: widget.viewModel,
                                            existing: sched,
                                          ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Eliminar horario',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  onPressed:
                                      () => widget.viewModel
                                          .deleteClassSchedule(sched.id),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (enrolled.isEmpty)
                              Text(
                                'Sin estudiantes asignados todavía.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                  fontStyle: FontStyle.italic,
                                ),
                              )
                            else
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    enrolled.map((e) {
                                      return ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        avatar: const Icon(
                                          Icons.person_outline_rounded,
                                          size: 15,
                                        ),
                                        label: Text(
                                          '${e.studentName ?? "Alumno"}${e.classesTaken != null && e.totalClasses != null ? " (${e.classesTaken}/${e.totalClasses})" : ""}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                          ),
                                        ),
                                        onPressed: () {
                                          final st = widget.viewModel
                                              .findStudentById(e.studentId);
                                          if (st == null) return;
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder:
                                                  (_) => StudentDetailScreen(
                                                    studentId: st.id,
                                                    viewModel: widget.viewModel,
                                                  ),
                                            ),
                                          );
                                        },
                                      );
                                    }).toList(),
                              ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(
                                    Icons.group_add_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    'Alumnos (${enrolled.length})',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  onPressed:
                                      () => ScheduleModals
                                          .showManageEnrollmentsModal(
                                            context,
                                            viewModel: widget.viewModel,
                                            schedule: sched,
                                          ),
                                ),
                                if (enrolled.isNotEmpty)
                                  FilledButton.tonalIcon(
                                    style: FilledButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    icon: const Icon(
                                      Icons.checklist_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      enrolled.length == 1
                                          ? '+ Asistencia'
                                          : 'Lista grupal (${enrolled.length})',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    onPressed: () {
                                      if (enrolled.length == 1) {
                                        final st = widget.viewModel
                                            .findStudentById(
                                              enrolled.first.studentId,
                                            );
                                        if (st != null) {
                                          ActionModals.showRecordClassModal(
                                            context,
                                            viewModel: widget.viewModel,
                                            student: st,
                                          );
                                        }
                                      } else {
                                        ScheduleModals.showGroupAttendanceModal(
                                          context,
                                          viewModel: widget.viewModel,
                                          schedule: sched,
                                        );
                                      }
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 12),

        // Historial reciente de sesiones / bitácora general
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Últimas Clases Registradas y Bitácora',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (widget.viewModel.recentSessions.isEmpty)
                  Text(
                    'Aún no se han registrado clases.',
                    style: TextStyle(color: Colors.grey.shade600),
                  )
                else
                  ...widget.viewModel.recentSessions.take(10).map((session) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor:
                            session.countsAsTaken
                                ? const Color(0xFFE8EAF6)
                                : const Color(0xFFFFF3E0),
                        child: Icon(
                          session.countsAsTaken
                              ? Icons.music_note_rounded
                              : Icons.event_busy_rounded,
                          color:
                              session.countsAsTaken
                                  ? AppTheme.primaryColor
                                  : AppTheme.warningColor,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        '${session.studentName ?? "Alumno"} (${session.instrument ?? ""})',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: Text(
                        '${session.sessionDate} • ${session.status.label}'
                        '${session.topicNotes.isNotEmpty ? "\n🎵 ${session.topicNotes}" : ""}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
