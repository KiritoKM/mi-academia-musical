import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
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
                            'Pago por Adelantado • ${teacher.name}',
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
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: AppTheme.successColor,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Se registrará el gasto en Finanzas una sola vez y las clases de ese mes quedarán cubiertas automáticamente sin volver a cobrarse.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.successColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Mes que cubre el pago adelantado:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F7FB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E6F3)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: true,
                          label: Text('Mes completo pagado'),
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
                              label: Text(m, style: const TextStyle(fontSize: 12)),
                              selected: selectedMethod == m,
                              onSelected: (_) {
                                setModalState(() => selectedMethod = m);
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      decoration: const InputDecoration(
                        labelText: 'Nota (opcional)',
                        hintText: 'Ej. Pago total diciembre por adelantado',
                        prefixIcon: Icon(Icons.note_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Registrar Pago por Adelantado'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.successColor,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          final amount =
                              double.tryParse(amountController.text.trim()) ??
                              0.0;
                          if (amount <= 0) return;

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
