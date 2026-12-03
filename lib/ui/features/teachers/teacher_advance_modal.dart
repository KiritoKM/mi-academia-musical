import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../core/widgets/brand_icons.dart';
import '../../view_models/app_view_model.dart';

class TeacherAdvanceModal {
  static Future<void> showTeacherAdvanceModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required Teacher teacher,
    String? initialPeriodMonth,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _TeacherAdvanceSheet(
        viewModel: viewModel,
        teacher: teacher,
        initialPeriodMonth: initialPeriodMonth,
      ),
    );
  }
}

class _TeacherAdvanceSheet extends StatefulWidget {
  final AppViewModel viewModel;
  final Teacher teacher;
  final String? initialPeriodMonth;

  const _TeacherAdvanceSheet({
    required this.viewModel,
    required this.teacher,
    this.initialPeriodMonth,
  });

  @override
  State<_TeacherAdvanceSheet> createState() => _TeacherAdvanceSheetState();
}

class _TeacherAdvanceSheetState extends State<_TeacherAdvanceSheet> {
  late String _selectedMonth;
  bool _coversFullMonth = true;
  String _selectedMethod = PaymentTransaction.colombianMethods.first;
  late final TextEditingController _amountController;
  final TextEditingController _classesController = TextEditingController(
    text: '4',
  );
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedMonth =
        widget.initialPeriodMonth ?? widget.viewModel.selectedPeriodMonth;
    _amountController = TextEditingController(
      text: (widget.teacher.defaultRatePerClass * 4).round().toString(),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _classesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final messenger = ScaffoldMessenger.of(context);
    return AppBottomSheet(
      title: 'Pago por Adelantado • ${widget.teacher.name}',
      subtitle: 'Registra el gasto una sola vez y cubre las clases del mes',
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
                double.tryParse(_amountController.text.trim()) ?? 0.0;
            if (amount <= 0) return;

            HapticFeedback.lightImpact();
            await widget.viewModel.recordTeacherAdvance(
              teacher: widget.teacher,
              periodMonth: _selectedMonth,
              amount: amount,
              prepaidClassesCount: int.tryParse(_classesController.text.trim()),
              coversFullMonth: _coversFullMonth,
              paymentMethod: _selectedMethod,
              notes: _notesController.text,
            );
            if (context.mounted) {
              Navigator.of(context).pop();
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    'Pago adelantado de ${CopFormatter.format(amount)} registrado para ${widget.teacher.name}',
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
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                    setState(() {
                      _selectedMonth = PeriodHelper.addMonths(
                        _selectedMonth,
                        -1,
                      );
                    });
                  },
                ),
                Expanded(
                  child: Text(
                    PeriodHelper.formatMonth(_selectedMonth),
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
                    setState(() {
                      _selectedMonth = PeriodHelper.addMonths(
                        _selectedMonth,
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
                ButtonSegment(value: true, label: Text('Mes completo')),
                ButtonSegment(value: false, label: Text('Anticipo parcial')),
              ],
              selected: {_coversFullMonth},
              onSelectionChanged: (val) {
                setState(() => _coversFullMonth = val.first);
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Valor pagado (COP) *',
                    prefixText: r'$ ',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _classesController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Clases est.'),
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
                    avatar:
                        isNequiMethod(m) ? const NequiBrandIcon(size: 16) : null,
                    label: Text(m),
                    selected: _selectedMethod == m,
                    onSelected: (_) => setState(() => _selectedMethod = m),
                  );
                }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            decoration: const InputDecoration(
              labelText: 'Nota (opcional)',
              hintText: 'Ej. Pago total diciembre por adelantado',
              prefixIcon: Icon(Icons.note_outlined),
            ),
          ),
        ],
      ),
    );
  }
}
