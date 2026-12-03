import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../view_models/app_view_model.dart';

class TeacherAdvanceModal {
  static Future<void> showTeacherAdvanceModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required Teacher teacher,
    String? initialPeriodMonth,
  }) async {
    String selectedMonth =
        initialPeriodMonth ?? viewModel.selectedPeriodMonth;
    bool coversFullMonth = true;
    String selectedMethod = PaymentTransaction.colombianMethods.first;
    final amountController = TextEditingController(
      text: (teacher.defaultRatePerClass * 4).round().toString(),
    );
    final classesController = TextEditingController(text: '4');
    final notesController = TextEditingController();

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final c = context.academyColors;
            return AppBottomSheet(
              title: 'Pago por Adelantado • ${teacher.name}',
              subtitle:
                  'Registra el gasto una sola vez y cubre las clases del mes',
              icon: Icons.event_available_rounded,
              iconColor: c.success,
              iconBackgroundColor: c.successContainer,
              footer: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Registrar Pago por Adelantado'),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.success,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final amount =
                        double.tryParse(amountController.text.trim()) ?? 0.0;
                    if (amount <= 0) return;

                    HapticFeedback.lightImpact();
                    await viewModel.recordTeacherAdvance(
                      teacher: teacher,
                      periodMonth: selectedMonth,
                      amount: amount,
                      prepaidClassesCount: int.tryParse(
                        classesController.text.trim(),
                      ),
                      coversFullMonth: coversFullMonth,
                      paymentMethod: selectedMethod,
                      notes: notesController.text,
                    );
                    if (sheetCtx.mounted) {
                      Navigator.of(sheetCtx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Pago adelantado de ${CopFormatter.format(amount)} registrado para ${teacher.name}',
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: c.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: () {
                            setModalState(() {
                              selectedMonth = PeriodHelper.addMonths(
                                selectedMonth,
                                -1,
                              );
                            });
                          },
                        ),
                        Expanded(
                          child: Text(
                            PeriodHelper.formatMonth(selectedMonth),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: () {
                            setModalState(() {
                              selectedMonth = PeriodHelper.addMonths(
                                selectedMonth,
                                1,
                              );
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: true,
                          label: Text('Mes completo'),
                        ),
                        ButtonSegment(
                          value: false,
                          label: Text('Anticipo parcial'),
                        ),
                      ],
                      selected: {coversFullMonth},
                      onSelectionChanged: (val) {
                        setModalState(() => coversFullMonth = val.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: amountController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Valor pagado (COP) *',
                            prefixText: r'$ ',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: classesController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Clases est.',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children:
                        PaymentTransaction.colombianMethods.map((m) {
                          return ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(m),
                            selected: selectedMethod == m,
                            onSelected: (_) {
                              setModalState(() => selectedMethod = m);
                            },
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'Nota (opcional)',
                      hintText: 'Ej. Pago total diciembre por adelantado',
                      prefixIcon: Icon(Icons.note_outlined),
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
