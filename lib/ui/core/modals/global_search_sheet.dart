import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../features/schedule/schedule_modals.dart';
import '../../features/students/student_detail_screen.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/status_pill.dart';

class GlobalSearchSheet {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
    required ValueChanged<int> onSelectTab,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder:
          (_) => _GlobalSearchBody(
            viewModel: viewModel,
            onSelectTab: onSelectTab,
          ),
    );
  }
}

class _GlobalSearchBody extends StatefulWidget {
  const _GlobalSearchBody({
    required this.viewModel,
    required this.onSelectTab,
  });

  final AppViewModel viewModel;
  final ValueChanged<int> onSelectTab;

  @override
  State<_GlobalSearchBody> createState() => _GlobalSearchBodyState();
}

class _GlobalSearchBodyState extends State<_GlobalSearchBody> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final cs = Theme.of(context).colorScheme;
    final q = _query.trim().toLowerCase();

    final allStudents = [
      ...widget.viewModel.students,
      ...widget.viewModel.pausedStudents,
    ];
    final matchedStudents =
        (q.isEmpty
                ? widget.viewModel.students.take(5)
                : allStudents.where(
                  (s) =>
                      s.fullName.toLowerCase().contains(q) ||
                      s.instrumentsSummary.toLowerCase().contains(q) ||
                      (s.teacherName ?? '').toLowerCase().contains(q),
                ))
            .take(8)
            .toList();

    final matchedTeachers =
        q.isEmpty
            ? const <Teacher>[]
            : widget.viewModel.teachers
                .where(
                  (t) =>
                      t.name.toLowerCase().contains(q) ||
                      t.instruments.toLowerCase().contains(q),
                )
                .take(4)
                .toList();

    final matchedSchedules =
        q.isEmpty
            ? const <ClassSchedule>[]
            : widget.viewModel.classSchedules
                .where(
                  (sc) =>
                      sc.displayTitle.toLowerCase().contains(q) ||
                      sc.roomName.toLowerCase().contains(q) ||
                      sc.dayLabel.toLowerCase().contains(q) ||
                      (sc.teacherName ?? '').toLowerCase().contains(q),
                )
                .take(5)
                .toList();

    final matchedRooms =
        q.isEmpty
            ? const <Room>[]
            : widget.viewModel.rooms
                .where((r) => r.name.toLowerCase().contains(q))
                .toList();

    final hasResults =
        matchedStudents.isNotEmpty ||
        matchedTeachers.isNotEmpty ||
        matchedSchedules.isNotEmpty ||
        matchedRooms.isNotEmpty;

    return AppBottomSheet(
      title: 'Búsqueda Rápida',
      subtitle: 'Alumnos, profesores, horarios y salones',
      icon: Icons.search_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Ej. Lucía, Piano, Iglesia, Andrés...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon:
                  _query.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                      )
                      : null,
            ),
          ),
          const SizedBox(height: 14),
          if (!hasResults)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  'Sin resultados para "$_query"',
                  style: TextStyle(color: c.textSecondary, fontSize: 13.5),
                ),
              ),
            ),
          if (matchedStudents.isNotEmpty) ...[
            Text(
              q.isEmpty ? 'Estudiantes recientes' : 'Estudiantes',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            ...matchedStudents.map((st) {
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 17,
                  backgroundColor: AppTheme.modalityContainerOf(
                    context,
                    st.modality,
                  ),
                  child: Icon(
                    AppTheme.instrumentIcon(st.instrument),
                    size: 17,
                    color: AppTheme.modalityColorOf(context, st.modality),
                  ),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        st.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (!st.isActive)
                      StatusPill(
                        label: 'Pausado',
                        foregroundColor: c.warning,
                        backgroundColor: c.warningContainer,
                        fontSize: 10.5,
                      ),
                  ],
                ),
                subtitle: Text(
                  '${st.instrumentsSummary} • ${st.teacherName ?? "Profe"}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () {
                  final nav = Navigator.of(context);
                  nav.pop();
                  nav.push(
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
            }),
          ],
          if (matchedTeachers.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Profesores', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            ...matchedTeachers.map((t) {
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 17,
                  backgroundColor: cs.primaryContainer,
                  child: Icon(
                    Icons.school_rounded,
                    size: 17,
                    color: cs.primary,
                  ),
                ),
                title: Text(
                  t.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(t.instruments),
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onSelectTab(3);
                },
              );
            }),
          ],
          if (matchedSchedules.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Horarios', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            ...matchedSchedules.map((sc) {
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 17,
                  backgroundColor: c.goldContainer,
                  child: Icon(
                    Icons.calendar_today_rounded,
                    size: 16,
                    color: c.gold,
                  ),
                ),
                title: Text(
                  '${sc.dayLabel} ${sc.timeRangeLabel} • ${sc.displayTitle}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${sc.roomName} • ${sc.teacherName ?? "Profe"}'),
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onSelectTab(2);
                },
              );
            }),
          ],
          if (matchedRooms.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Salones', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            ...matchedRooms.map((r) {
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.meeting_room_outlined, size: 20),
                title: Text(r.name),
                onTap: () {
                  final nav = Navigator.of(context);
                  nav.pop();
                  ScheduleModals.showRoomsManagerModal(
                    context,
                    viewModel: widget.viewModel,
                  );
                },
              );
            }),
          ],
        ],
      ),
    );
  }
}
