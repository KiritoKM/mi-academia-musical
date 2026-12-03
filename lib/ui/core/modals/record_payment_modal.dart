import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';
import 'new_cycle_modal.dart';

class RecordPaymentModal {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
  }) async {
    final cycle = student.activeCycle;
    if (cycle == null) {
      await NewCycleModal.show(
        context,
        viewModel: viewModel,
        student: student,
      );
      return;
    }

    final initialSuggested =
        cycle.balanceDue > 0
            ? cycle.balanceDue.round()
            : cycle.totalPrice.round();
    final amountController = TextEditingController(
      text: initialSuggested.toString(),
    );
    final notesController = TextEditingController();
    String selectedMethod = PaymentTransaction.colombianMethods.first;

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final c = context.academyColors;
            final typedAmount =
                double.tryParse(amountController.text.trim()) ?? 0.0;
            final projectedBalance = (cycle.balanceDue - typedAmount).clamp(
              0.0,
              cycle.totalPrice,
            );

            return AppBottomSheet(
              title: 'Registrar Pago o Abono',
              subtitle: '${student.fullName} • ${cycle.title}',
              icon: Icons.payments_outlined,
              iconColor: c.success,
              iconBackgroundColor: c.successContainer,
              footer: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.savings_outlined),
                  label: const Text('Registrar Pago / Abono'),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.success,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final amount =
                        double.tryParse(amountController.text.trim()) ?? 0;
                    if (amount <= 0) return;

                    HapticFeedback.lightImpact();
                    await viewModel.recordPayment(
                      cycleId: cycle.id,
                      studentId: student.id,
                      amount: amount,
                      method: selectedMethod,
                      notes:
                          notesController.text.trim().isNotEmpty
                              ? notesController.text.trim()
                              : (amount >= cycle.balanceDue
                                  ? 'Pago completado'
                                  : 'Abono parcial'),
                    );
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Abono de ${CopFormatter.format(amount)} registrado para ${student.fullName}',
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
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _PaymentMetric(
                            label: 'Total ciclo',
                            value: CopFormatter.format(cycle.totalPrice),
                            color: c.textPrimary,
                          ),
                        ),
                        Expanded(
                          child: _PaymentMetric(
                            label: 'Abonado',
                            value: CopFormatter.format(cycle.amountPaid),
                            color: c.success,
                          ),
                        ),
                        Expanded(
                          child: _PaymentMetric(
                            label: 'Saldo actual',
                            value: CopFormatter.format(cycle.balanceDue),
                            color: cycle.balanceDue > 0 ? c.danger : c.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (cycle.balanceDue > 0) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.paid_outlined, size: 16),
                          label: Text(
                            'Saldo total (${CopFormatter.format(cycle.balanceDue)})',
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setModalState(() {
                              amountController.text =
                                  cycle.balanceDue.round().toString();
                              notesController.text = 'Pago saldo completo';
                            });
                          },
                        ),
                        if (cycle.balanceDue >= 20000)
                          ActionChip(
                            label: Text(
                              'Mitad (${CopFormatter.format(cycle.balanceDue / 2)})',
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setModalState(() {
                                amountController.text =
                                    (cycle.balanceDue / 2).round().toString();
                                notesController.text = 'Abono parcial (50%)';
                              });
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Valor del abono o pago (COP)',
                      prefixText: r'$ ',
                      prefixIcon: const Icon(Icons.attach_money_rounded),
                      helperText:
                          typedAmount > 0
                              ? (projectedBalance <= 0
                                  ? 'El ciclo quedará Al día (\$ 0 pendiente)'
                                  : 'Nuevo saldo pendiente: ${CopFormatter.format(projectedBalance)}')
                              : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Medio de pago',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children:
                        PaymentTransaction.colombianMethods.map((method) {
                          return ChoiceChip(
                            label: Text(method),
                            selected: selectedMethod == method,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setModalState(() => selectedMethod = method);
                            },
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'Nota o concepto (opcional)',
                      hintText: 'Ej. Abono primera quincena / Pago total',
                      prefixIcon: Icon(Icons.receipt_long_outlined),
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

class _PaymentMetric extends StatelessWidget {
  const _PaymentMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11.5, color: c.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.tabular(
            TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ],
    );
  }
}
