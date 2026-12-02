import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/modals/action_modals.dart';
import '../../view_models/app_view_model.dart';
import '../students/student_detail_screen.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int? _selectedDayFilter; // null = Todos los días

  Future<void> _showAddScheduleModal() async {
    await ActionModals.showAddScheduleModal(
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
        // Selector de días + Botón Agendar
        Row(
          children: [
            const Expanded(
              child: Text(
                'Agenda Semanal de Clases',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.add_alarm_rounded, size: 18),
              label: const Text('Agendar Horario'),
              onPressed: _showAddScheduleModal,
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

        if (widget.viewModel.scheduleSlots.isEmpty &&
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
                    'Pulsa el botón "Agendar Horario" arriba a la derecha para asignar día, hora y salón a tus estudiantes.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          ),

        // Bloques de horarios por día
        ...daysToShow.map((day) {
          final daySlots = widget.viewModel.slotsForDay(day);
          if (daySlots.isEmpty && _selectedDayFilter == null) {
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
                        '${daySlots.length} ${daySlots.length == 1 ? "clase" : "clases"}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 18),
                  if (daySlots.isEmpty)
                    Text(
                      'Sin clases agendadas este día.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    )
                  else
                    ...daySlots.map((slot) {
                      final student = widget.viewModel.findStudentById(
                        slot.studentId,
                      );
                      final mod = slot.modality ?? Modality.academia;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FD),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE6E9F4)),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap:
                              student != null
                                  ? () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder:
                                            (_) => StudentDetailScreen(
                                              studentId: student.id,
                                              viewModel: widget.viewModel,
                                            ),
                                      ),
                                    );
                                  }
                                  : null,
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.modalityBackground(mod),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  slot.startTime,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: AppTheme.modalityColor(mod),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${slot.studentName ?? "Alumno"} • ${slot.instrument ?? ""}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.8,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${slot.room} • ${slot.teacherName ?? "Profe"}'
                                      '${student != null ? " • Vistas: ${student.classesTaken}/${student.totalClasses}" : ""}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (student != null)
                                FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                  ),
                                  onPressed:
                                      () => ActionModals.showRecordClassModal(
                                        context,
                                        viewModel: widget.viewModel,
                                        student: student,
                                      ),
                                  child: const Text(
                                    '+ Clase',
                                    style: TextStyle(fontSize: 12),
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
                                    () => widget.viewModel.deleteScheduleSlot(
                                      slot.id,
                                    ),
                              ),
                            ],
                          ),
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
