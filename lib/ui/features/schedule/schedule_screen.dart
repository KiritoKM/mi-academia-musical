import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/modals/action_modals.dart';
import '../../core/widgets/academy_card.dart';
import '../../core/widgets/empty_state_view.dart';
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
  int? _selectedDayFilter; // null = Toda la semana
  int _selectedMode = 0; // 0 = Horarios, 1 = Bitácora

  static const Map<int, String> _shortDayLetters = {
    1: 'L',
    2: 'M',
    3: 'M',
    4: 'J',
    5: 'V',
    6: 'S',
    7: 'D',
  };

  Future<void> _showAddScheduleModal() async {
    await ScheduleModals.showClassScheduleFormModal(
      context,
      viewModel: widget.viewModel,
      initialDayOfWeek: _selectedDayFilter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final cs = Theme.of(context).colorScheme;
    final todayWeekday = DateTime.now().weekday;
    final daysToShow =
        _selectedDayFilter != null
            ? [_selectedDayFilter!]
            : [1, 2, 3, 4, 5, 6, 7];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // Selector Horarios | Bitácora + Salones + Agendar
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('Horarios')),
                ButtonSegment(value: 1, label: Text('Bitácora')),
              ],
              selected: {_selectedMode},
              onSelectionChanged: (v) {
                HapticFeedback.selectionClick();
                setState(() => _selectedMode = v.first);
              },
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.meeting_room_outlined, size: 17),
                  label: const Text('Salones'),
                  onPressed:
                      () => ScheduleModals.showRoomsManagerModal(
                        context,
                        viewModel: widget.viewModel,
                      ),
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.add_alarm_rounded, size: 17),
                  label: const Text('Agendar Horario'),
                  onPressed: _showAddScheduleModal,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_selectedMode == 1) ...[
          _buildSessionLogSection(context),
        ] else ...[
          // Cinta semanal interactiva (Todos + L M M J V S D)
          AcademyCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                _DayPill(
                  label: 'Todo',
                  isSelected: _selectedDayFilter == null,
                  hasClasses: widget.viewModel.classSchedules.isNotEmpty,
                  isToday: false,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedDayFilter = null);
                  },
                ),
                const SizedBox(width: 4),
                ..._shortDayLetters.entries.map((entry) {
                  final day = entry.key;
                  final hasClasses =
                      widget.viewModel.classSchedulesForDay(day).isNotEmpty;
                  return Expanded(
                    child: _DayPill(
                      label: entry.value,
                      isSelected: _selectedDayFilter == day,
                      hasClasses: hasClasses,
                      isToday: day == todayWeekday,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedDayFilter =
                              _selectedDayFilter == day ? null : day;
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),

          if (widget.viewModel.teachers.length > 1) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Todos los profes'),
                    selected: widget.viewModel.teacherFilterId == null,
                    onSelected: (_) => widget.viewModel.setTeacherFilter(null),
                  ),
                  const SizedBox(width: 6),
                  ...widget.viewModel.teachers.map((t) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        visualDensity: VisualDensity.compact,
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
          ],
          const SizedBox(height: 14),

          if (widget.viewModel.classSchedules.isEmpty &&
              _selectedDayFilter == null)
            EmptyStateView(
              icon: Icons.calendar_month_rounded,
              title: 'Sin horarios semanales todavía',
              subtitle:
                  'Crea bloques individuales o grupales (ej. Lunes 17:00) y asigna uno o varios alumnos.',
              actionLabel: 'Agendar Horario',
              onAction: _showAddScheduleModal,
            ),

          ...daysToShow.map((day) {
            final daySchedules = widget.viewModel.classSchedulesForDay(day);
            if (daySchedules.isEmpty && _selectedDayFilter == null) {
              return const SizedBox.shrink();
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, top: 4),
                  child: Row(
                    children: [
                      Text(
                        ScheduleSlot.dayNames[day] ?? 'Día',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (day == todayWeekday) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.goldContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Hoy',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: c.gold,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      Text(
                        '${daySchedules.length} ${daySchedules.length == 1 ? "clase" : "clases"}',
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (daySchedules.isEmpty)
                  AcademyCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Sin clases agendadas este día.',
                      style: TextStyle(fontSize: 13, color: c.textSecondary),
                    ),
                  )
                else
                  ...daySchedules.map((sched) {
                    final enrolled = sched.enrollments;
                    return AcademyCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.primaryContainer,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  sched.timeRangeLabel,
                                  style: AppTheme.tabular(
                                    TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      color: cs.primary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      sched.displayTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    Text(
                                      '${sched.roomName} • ${sched.teacherName ?? "Profe"}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Opciones del horario',
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  Icons.more_vert_rounded,
                                  size: 20,
                                  color: c.textSecondary,
                                ),
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    ScheduleModals.showClassScheduleFormModal(
                                      context,
                                      viewModel: widget.viewModel,
                                      existing: sched,
                                    );
                                  } else if (action == 'students') {
                                    ScheduleModals.showManageEnrollmentsModal(
                                      context,
                                      viewModel: widget.viewModel,
                                      schedule: sched,
                                    );
                                  } else if (action == 'delete') {
                                    widget.viewModel.deleteClassSchedule(
                                      sched.id,
                                    );
                                  }
                                },
                                itemBuilder:
                                    (_) => const [
                                      PopupMenuItem(
                                        value: 'students',
                                        child: Text('Gestionar alumnos'),
                                      ),
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Editar horario'),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Eliminar'),
                                      ),
                                    ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (enrolled.isEmpty)
                            Text(
                              'Sin alumnos asignados todavía.',
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textSecondary,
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
                                        style: const TextStyle(fontSize: 11.5),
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
                          Row(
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
                              if (enrolled.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton.tonalIcon(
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
                                      overflow: TextOverflow.ellipsis,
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
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 6),
              ],
            );
          }),
        ],
      ],
    );
  }

  Widget _buildSessionLogSection(BuildContext context) {
    final c = context.academyColors;
    final sessions = widget.viewModel.recentSessions;
    if (sessions.isEmpty) {
      return const EmptyStateView(
        icon: Icons.history_edu_rounded,
        title: 'Bitácora vacía',
        subtitle: 'Aquí aparecerán las clases y tareas que vayas registrando.',
      );
    }

    return Column(
      children:
          sessions.take(20).map((session) {
            final taken = session.countsAsTaken;
            return AcademyCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor:
                        taken ? c.academiaContainer : c.warningContainer,
                    child: Icon(
                      taken
                          ? Icons.music_note_rounded
                          : Icons.event_busy_rounded,
                      color: taken ? c.academia : c.warning,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${session.studentName ?? "Alumno"} (${session.instrument ?? ""})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          '${session.sessionDate} • ${session.status.label}',
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                        if (session.topicNotes.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              session.topicNotes,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.label,
    required this.isSelected,
    required this.hasClasses,
    required this.isToday,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool hasClasses;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final cs = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? cs.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border:
              isToday && !isSelected
                  ? Border.all(color: c.gold, width: 1.5)
                  : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? cs.onPrimary : c.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    hasClasses
                        ? (isSelected ? cs.onPrimary : cs.primary)
                        : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
