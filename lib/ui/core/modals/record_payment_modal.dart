import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/whatsapp_template_service.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/brand_icons.dart';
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

    await showAppBottomSheet<void>(
      context: context,
      builder:
          (_) => _RecordPaymentSheet(
            viewModel: viewModel,
            student: student,
            cycle: cycle,
          ),
    );
  }
}

class _RecordPaymentSheet extends StatefulWidget {
  const _RecordPaymentSheet({
    required this.viewModel,
    required this.student,
    required this.cycle,
  });

  final AppViewModel viewModel;
  final Student student;
  final BillingCycle cycle;

  @override
  State<_RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends State<_RecordPaymentSheet> {
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;
  String _selectedMethod = PaymentTransaction.colombianMethods.first;

  @override
  void initState() {
    super.initState();
    final initialSuggested =
        widget.cycle.balanceDue > 0
            ? widget.cycle.balanceDue.round()
            : widget.cycle.totalPrice.round();
    _amountController = TextEditingController(
      text: initialSuggested.toString(),
    );
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final cycle = widget.cycle;
    final student = widget.student;
    final typedAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;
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
            final amount = double.tryParse(_amountController.text.trim()) ?? 0;
            if (amount <= 0) return;

            HapticFeedback.lightImpact();
            final notes =
                _notesController.text.trim().isNotEmpty
                    ? _notesController.text.trim()
                    : (amount >= cycle.balanceDue
                        ? 'Pago completado'
                        : 'Abono parcial');
            final nav = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);

            await widget.viewModel.recordPayment(
              cycleId: cycle.id,
              studentId: student.id,
              amount: amount,
              method: _selectedMethod,
              notes: notes,
            );

            if (!mounted) return;
            nav.pop();

            final updatedStudent =
                widget.viewModel.findStudentById(student.id) ?? student;
            final now = DateTime.now();
            final today =
                '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  'Abono de ${CopFormatter.format(amount)} registrado para ${student.fullName}',
                ),
                action: SnackBarAction(
                  label: 'Enviar Recibo',
                  onPressed: () async {
                    final receipt =
                        WhatsAppTemplateService.buildPaymentReceiptMessage(
                          student: updatedStudent,
                          settings: widget.viewModel.settings,
                          amount: amount,
                          method: _selectedMethod,
                          paymentDate: today,
                          notes: notes,
                        );
                    final phone =
                        updatedStudent.guardianPhone.trim().isNotEmpty
                            ? updatedStudent.guardianPhone.trim()
                            : updatedStudent.phone.trim();
                    final opened = await WhatsAppTemplateService.openWhatsApp(
                      rawPhone: phone,
                      message: receipt,
                      countryCode: widget.viewModel.settings.countryCode,
                    );
                    if (!opened) {
                      await Clipboard.setData(ClipboardData(text: receipt));
                    }
                  },
                ),
              ),
            );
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
                    setState(() {
                      _amountController.text =
                          cycle.balanceDue.round().toString();
                      _notesController.text = 'Pago saldo completo';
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
                      setState(() {
                        _amountController.text =
                            (cycle.balanceDue / 2).round().toString();
                        _notesController.text = 'Abono parcial (50%)';
                      });
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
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
          Text('Medio de pago', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                PaymentTransaction.colombianMethods.map((method) {
                  return ChoiceChip(
                    avatar:
                        isNequiMethod(method)
                            ? const NequiBrandIcon(size: 16)
                            : null,
                    label: Text(method),
                    selected: _selectedMethod == method,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedMethod = method);
                    },
                  );
                }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            decoration: const InputDecoration(
              labelText: 'Nota o concepto (opcional)',
              hintText: 'Ej. Abono primera quincena / Pago total',
              prefixIcon: Icon(Icons.receipt_long_outlined),
            ),
          ),
        ],
      ),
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
