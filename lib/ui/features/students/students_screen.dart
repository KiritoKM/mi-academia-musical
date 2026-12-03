import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/student_card.dart';
import '../../view_models/app_view_model.dart';
import 'student_detail_screen.dart';

class StudentsScreen extends StatelessWidget {
  const StudentsScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  Future<void> _showFilterSheet(BuildContext context) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            return AppBottomSheet(
              title: 'Filtrar Estudiantes',
              subtitle: 'Combina modalidad, estado de pago e instrumento',
              icon: Icons.filter_list_rounded,
              footer: Row(
                children: [
                  OutlinedButton(
                    onPressed: () {
                      viewModel.setModalityFilter(null);
                      viewModel.clearStudentFilters();
                    },
                    child: const Text('Limpiar'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      child: Text(
                        'Ver ${viewModel.filteredStudents.length} alumnos',
                      ),
                    ),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Modalidad',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Todos'),
                        selected: viewModel.modalityFilter == null,
                        onSelected: (_) => viewModel.setModalityFilter(null),
                      ),
                      ChoiceChip(
                        label: const Text('Mi Academia'),
                        selected: viewModel.modalityFilter == Modality.academia,
                        onSelected:
                            (_) => viewModel.setModalityFilter(
                              viewModel.modalityFilter == Modality.academia
                                  ? null
                                  : Modality.academia,
                            ),
                      ),
                      ChoiceChip(
                        label: const Text('Particulares'),
                        selected:
                            viewModel.modalityFilter == Modality.particular,
                        onSelected:
                            (_) => viewModel.setModalityFilter(
                              viewModel.modalityFilter == Modality.particular
                                  ? null
                                  : Modality.particular,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Estado de pago y alertas',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('Al día'),
                        selected:
                            viewModel.paymentFilter == PaymentStatus.alDia,
                        onSelected:
                            (v) => viewModel.setPaymentFilter(
                              v ? PaymentStatus.alDia : null,
                            ),
                      ),
                      FilterChip(
                        label: const Text('Abono parcial'),
                        selected:
                            viewModel.paymentFilter ==
                            PaymentStatus.abonoParcial,
                        onSelected:
                            (v) => viewModel.setPaymentFilter(
                              v ? PaymentStatus.abonoParcial : null,
                            ),
                      ),
                      FilterChip(
                        label: const Text('Sin pagar'),
                        selected:
                            viewModel.paymentFilter == PaymentStatus.pendiente,
                        onSelected:
                            (v) => viewModel.setPaymentFilter(
                              v ? PaymentStatus.pendiente : null,
                            ),
                      ),
                      FilterChip(
                        label: const Text('Por renovar (≤1 clase)'),
                        selected: viewModel.onlyLowClassesFilter,
                        onSelected: viewModel.setOnlyLowClassesFilter,
                      ),
                      FilterChip(
                        avatar: const Icon(Icons.school_rounded, size: 16),
                        label: const Text('Becados'),
                        selected: viewModel.onlyScholarshipFilter,
                        onSelected: viewModel.setOnlyScholarshipFilter,
                      ),
                      if (viewModel.pausedStudents.isNotEmpty)
                        FilterChip(
                          avatar: const Icon(
                            Icons.pause_circle_outline_rounded,
                            size: 16,
                          ),
                          label: Text(
                            'Pausados (${viewModel.pausedStudents.length})',
                          ),
                          selected: viewModel.showPausedStudents,
                          onSelected: viewModel.setShowPausedStudents,
                        ),
                    ],
                  ),
                  if (viewModel.activeInstruments.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Instrumento',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          viewModel.activeInstruments.map((inst) {
                            final selected = viewModel.instrumentFilter == inst;
                            return FilterChip(
                              label: Text(inst),
                              selected: selected,
                              onSelected:
                                  (v) => viewModel.setInstrumentFilter(
                                    v ? inst : null,
                                  ),
                            );
                          }).toList(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final cs = Theme.of(context).colorScheme;
    final students = viewModel.filteredStudents;
    final activeFilters = viewModel.activeStudentFiltersCount;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            children: [
              // Buscador + botón de filtros
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: viewModel.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: 'Buscar alumno, instrumento o profe...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        isDense: true,
                        suffixIcon:
                            viewModel.searchQuery.isNotEmpty
                                ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () => viewModel.setSearchQuery(''),
                                )
                                : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: Text(
                      activeFilters > 0 ? 'Filtros ($activeFilters)' : 'Filtros',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    onPressed: () => _showFilterSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Una sola fila breve de atajos frecuentes + vista agrupada
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Lista'),
                      selected: !viewModel.groupStudentsByInstrument,
                      onSelected:
                          (_) => viewModel.setGroupStudentsByInstrument(false),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Por Instrumento'),
                      selected: viewModel.groupStudentsByInstrument,
                      onSelected:
                          (_) => viewModel.setGroupStudentsByInstrument(true),
                    ),
                    const SizedBox(width: 10),
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Sin pagar'),
                      selected:
                          viewModel.paymentFilter == PaymentStatus.pendiente,
                      onSelected:
                          (v) => viewModel.setPaymentFilter(
                            v ? PaymentStatus.pendiente : null,
                          ),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Abono parcial'),
                      selected:
                          viewModel.paymentFilter == PaymentStatus.abonoParcial,
                      onSelected:
                          (v) => viewModel.setPaymentFilter(
                            v ? PaymentStatus.abonoParcial : null,
                          ),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(
                        Icons.school_rounded,
                        size: 15,
                        color:
                            viewModel.onlyScholarshipFilter
                                ? cs.primary
                                : c.gold,
                      ),
                      label: const Text('Becados'),
                      selected: viewModel.onlyScholarshipFilter,
                      onSelected: viewModel.setOnlyScholarshipFilter,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child:
              students.isEmpty
                  ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: EmptyStateView(
                        icon: Icons.people_outline_rounded,
                        title: 'Sin estudiantes para estos filtros',
                        subtitle:
                            'Prueba limpiando los filtros activos o buscando con otro nombre.',
                        actionLabel: 'Limpiar filtros',
                        onAction: () {
                          viewModel.setModalityFilter(null);
                          viewModel.clearStudentFilters();
                        },
                      ),
                    ),
                  )
                  : (viewModel.groupStudentsByInstrument
                      ? _buildGroupedByInstrumentList(context)
                      : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: students.length,
                        itemBuilder: (context, index) {
                          final student = students[index];
                          return StudentCard(
                            student: student,
                            viewModel: viewModel,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder:
                                      (_) => StudentDetailScreen(
                                        studentId: student.id,
                                        viewModel: viewModel,
                                      ),
                                ),
                              );
                            },
                          );
                        },
                      )),
        ),
      ],
    );
  }

  Widget _buildGroupedByInstrumentList(BuildContext context) {
    final c = context.academyColors;
    final cs = Theme.of(context).colorScheme;
    final grouped = viewModel.studentsGroupedByInstrument;
    final entries = grouped.entries.toList();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final group = entries[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: EdgeInsets.only(top: index == 0 ? 2 : 10, bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    AppTheme.instrumentIcon(group.key),
                    size: 18,
                    color: cs.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      group.key,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: cs.primary,
                      ),
                    ),
                  ),
                  Text(
                    '${group.value.length} ${group.value.length == 1 ? "alumno" : "alumnos"}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            ...group.value.map(
              (student) => StudentCard(
                student: student,
                viewModel: viewModel,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder:
                          (_) => StudentDetailScreen(
                            studentId: student.id,
                            viewModel: viewModel,
                          ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
