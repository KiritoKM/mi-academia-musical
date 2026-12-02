import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/widgets/student_card.dart';
import '../../view_models/app_view_model.dart';
import 'student_detail_screen.dart';

class StudentsScreen extends StatelessWidget {
  const StudentsScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final students = viewModel.filteredStudents;

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Buscador por nombre, instrumento, acudiente o profesor
              TextField(
                onChanged: viewModel.setSearchQuery,
                decoration: InputDecoration(
                  hintText:
                      'Buscar estudiante, instrumento, acudiente o profe...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon:
                      viewModel.searchQuery.isNotEmpty
                          ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () => viewModel.setSearchQuery(''),
                          )
                          : null,
                ),
              ),
              const SizedBox(height: 10),

              // Filtros rápidos combinables
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Todos'),
                      selected: viewModel.modalityFilter == null,
                      onSelected: (_) => viewModel.setModalityFilter(null),
                    ),
                    const SizedBox(width: 6),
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
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('Particulares'),
                      selected: viewModel.modalityFilter == Modality.particular,
                      onSelected:
                          (_) => viewModel.setModalityFilter(
                            viewModel.modalityFilter == Modality.particular
                                ? null
                                : Modality.particular,
                          ),
                    ),
                    const SizedBox(width: 10),
                    FilterChip(
                      label: const Text('Al día'),
                      selected: viewModel.paymentFilter == PaymentStatus.alDia,
                      onSelected:
                          (v) => viewModel.setPaymentFilter(
                            v ? PaymentStatus.alDia : null,
                          ),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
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
                      label: const Text('Por renovar (≤1 clase)'),
                      selected: viewModel.onlyLowClassesFilter,
                      onSelected: viewModel.setOnlyLowClassesFilter,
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
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.people_outline_rounded,
                            size: 48,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No se encontraron estudiantes con estos filtros',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              viewModel.setModalityFilter(null);
                              viewModel.clearStudentFilters();
                            },
                            child: const Text('Limpiar filtros'),
                          ),
                        ],
                      ),
                    ),
                  )
                  : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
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
                  ),
        ),
      ],
    );
  }
}
