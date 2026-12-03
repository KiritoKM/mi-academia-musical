import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/brand_icons.dart';
import '../widgets/status_pill.dart';

class NewCycleModal {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _NewCycleSheet(viewModel: viewModel, student: student),
    );
  }
}

class _NewCycleSheet extends StatefulWidget {
  const _NewCycleSheet({required this.viewModel, required this.student});

  final AppViewModel viewModel;
  final Student student;

  @override
  State<_NewCycleSheet> createState() => _NewCycleSheetState();
}

class _NewCycleSheetState extends State<_NewCycleSheet> {
  late BillingType _billingType;
  late String _selectedMonth;
  late String _selectedStartDate;
  late bool _leaveAsPlanned;
  String _selectedMethod = PaymentTransaction.colombianMethods.first;

  late final TextEditingController _classesController;
  late final TextEditingController _priceController;
  late final TextEditingController _initialPaymentController;
  late final TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    final student = widget.student;
    _billingType = student.defaultBillingType;
    _selectedMonth = widget.viewModel.selectedPeriodMonth;
    _selectedStartDate = PeriodHelper.defaultStartDateForMonth(_selectedMonth);
    _leaveAsPlanned =
        _selectedMonth.compareTo(PeriodHelper.currentMonthIso()) > 0;
    _classesController = TextEditingController(
      text:
          (_billingType == BillingType.single ? 1 : student.defaultPackSize)
              .toString(),
    );
    _priceController = TextEditingController(
      text: student.netDefaultPrice.round().toString(),
    );
    _initialPaymentController = TextEditingController(text: '0');
    _titleController = TextEditingController(
      text:
          _billingType == BillingType.single
              ? 'Clase Suelta (${student.instrumentsSummary})'
              : '${PeriodHelper.formatMonth(_selectedMonth)} (${student.defaultPackSize} clases)',
    );
  }

  @override
  void dispose() {
    _classesController.dispose();
    _priceController.dispose();
    _initialPaymentController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final student = widget.student;

    return AppBottomSheet(
      title: 'Nuevo Ciclo • ${student.fullName}',
      subtitle: 'Inicia mensualidad, paquete o clase suelta',
      icon: Icons.autorenew_rounded,
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: const Icon(Icons.autorenew_rounded),
          label: const Text('Iniciar Ciclo'),
          onPressed: () async {
            final totalClasses =
                _billingType == BillingType.single
                    ? 1
                    : (int.tryParse(_classesController.text.trim()) ?? 4);
            final totalPrice =
                double.tryParse(_priceController.text.trim()) ?? 0.0;
            final initialPayment =
                double.tryParse(_initialPaymentController.text.trim()) ?? 0.0;
            final nav = Navigator.of(context);

            await widget.viewModel.startNewBillingCycle(
              studentId: student.id,
              title:
                  _titleController.text.trim().isNotEmpty
                      ? _titleController.text.trim()
                      : 'Ciclo de clases',
              billingType: _billingType,
              totalClasses: totalClasses,
              totalPrice: totalPrice,
              initialPayment: initialPayment,
              paymentMethod: _selectedMethod,
              periodMonth: _selectedMonth,
              startDate: _selectedStartDate,
              status:
                  _leaveAsPlanned
                      ? BillingCycleStatus.planned
                      : BillingCycleStatus.active,
              basePrice: student.defaultPrice,
              discountPercent:
                  student.isScholarship
                      ? student.effectiveScholarshipPercent
                      : 0.0,
            );
            if (mounted) nav.pop();
          },
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<BillingType>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: BillingType.pack,
                  icon: Icon(Icons.calendar_month_rounded, size: 17),
                  label: Text('Mensualidad'),
                ),
                ButtonSegment(
                  value: BillingType.single,
                  icon: Icon(Icons.looks_one_rounded, size: 17),
                  label: Text('Clase Suelta'),
                ),
              ],
              selected: {_billingType},
              onSelectionChanged: (val) {
                HapticFeedback.selectionClick();
                setState(() {
                  _billingType = val.first;
                  if (_billingType == BillingType.single) {
                    _classesController.text = '1';
                    _titleController.text =
                        'Clase Suelta (${student.instrument})';
                    _priceController.text =
                        student.pricePerClass.round().toString();
                  } else {
                    _classesController.text =
                        student.defaultPackSize.toString();
                    _titleController.text =
                        '${PeriodHelper.formatMonth(_selectedMonth)} (${student.defaultPackSize} clases)';
                    _priceController.text =
                        student.netDefaultPrice.round().toString();
                  }
                });
              },
            ),
          ),
          const SizedBox(height: 12),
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
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () {
                    setState(() {
                      _selectedMonth = PeriodHelper.addMonths(
                        _selectedMonth,
                        -1,
                      );
                      _selectedStartDate = PeriodHelper.defaultStartDateForMonth(
                        _selectedMonth,
                      );
                      _leaveAsPlanned =
                          _selectedMonth.compareTo(
                            PeriodHelper.currentMonthIso(),
                          ) >
                          0;
                      if (_billingType == BillingType.pack) {
                        _titleController.text =
                            '${PeriodHelper.formatMonth(_selectedMonth)} (${_classesController.text} clases)';
                      }
                    });
                  },
                ),
                Expanded(
                  child: Text(
                    PeriodHelper.formatMonth(_selectedMonth),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () {
                    setState(() {
                      _selectedMonth = PeriodHelper.addMonths(
                        _selectedMonth,
                        1,
                      );
                      _selectedStartDate = PeriodHelper.defaultStartDateForMonth(
                        _selectedMonth,
                      );
                      _leaveAsPlanned =
                          _selectedMonth.compareTo(
                            PeriodHelper.currentMonthIso(),
                          ) >
                          0;
                      if (_billingType == BillingType.pack) {
                        _titleController.text =
                            '${PeriodHelper.formatMonth(_selectedMonth)} (${_classesController.text} clases)';
                      }
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today_rounded, size: 15),
                label: Text(
                  'Inicio: $_selectedStartDate',
                  style: const TextStyle(fontSize: 12),
                ),
                onPressed: () async {
                  final parsed =
                      DateTime.tryParse(_selectedStartDate) ?? DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: parsed,
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2032),
                  );
                  if (picked != null && mounted) {
                    setState(() {
                      _selectedStartDate =
                          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                    });
                  }
                },
              ),
              if (student.isScholarship)
                StatusPill(
                  icon: Icons.school_rounded,
                  label: '${student.scholarshipBadgeLabel} aplicada',
                  foregroundColor: c.gold,
                  backgroundColor: c.goldContainer,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Dejar como mes planeado (sin cerrar el mes actual)',
                style: TextStyle(fontSize: 13),
              ),
              value: _leaveAsPlanned,
              onChanged: (v) => setState(() => _leaveAsPlanned = v),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Nombre del ciclo o paquete',
              hintText: 'Ej. Mensualidad Enero / Clase Suelta',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (_billingType == BillingType.pack) ...[
                Expanded(
                  child: TextField(
                    controller: _classesController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'N° de clases'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Precio Total (COP)',
                    prefixText: r'$ ',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _initialPaymentController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Abono hoy (COP)',
                    prefixText: r'$ ',
                    helperText: 'Pon 0 si queda pendiente',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  setState(() {
                    _initialPaymentController.text = _priceController.text;
                  });
                },
                child: const Text('Pagó todo'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                PaymentTransaction.colombianMethods.map((m) {
                  return ChoiceChip(
                    avatar:
                        isNequiMethod(m)
                            ? const NequiBrandIcon(size: 16)
                            : null,
                    label: Text(m),
                    selected: _selectedMethod == m,
                    onSelected: (_) => setState(() => _selectedMethod = m),
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }
}
