import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../core/widgets/brand_icons.dart';
import '../../view_models/app_view_model.dart';

class FinanceMovementModal {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
    bool initialIsIncome = false,
    ExtraIncome? existingIncome,
    Expense? existingExpense,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder:
          (_) => _FinanceMovementSheet(
            viewModel: viewModel,
            initialIsIncome: initialIsIncome,
            existingIncome: existingIncome,
            existingExpense: existingExpense,
          ),
    );
  }
}

class _FinanceMovementSheet extends StatefulWidget {
  const _FinanceMovementSheet({
    required this.viewModel,
    required this.initialIsIncome,
    this.existingIncome,
    this.existingExpense,
  });

  final AppViewModel viewModel;
  final bool initialIsIncome;
  final ExtraIncome? existingIncome;
  final Expense? existingExpense;

  @override
  State<_FinanceMovementSheet> createState() => _FinanceMovementSheetState();
}

class _FinanceMovementSheetState extends State<_FinanceMovementSheet> {
  late bool _isIncome;
  late Modality _selectedModality;
  late String _selectedCategory;
  late String _selectedMethod;
  late String _selectedDate;
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;

  bool get _isEditing =>
      widget.existingIncome != null || widget.existingExpense != null;

  @override
  void initState() {
    super.initState();
    final inc = widget.existingIncome;
    final exp = widget.existingExpense;
    _isIncome = inc != null ? true : (exp != null ? false : widget.initialIsIncome);
    _selectedModality = inc?.modality ?? exp?.modality ?? Modality.academia;
    _selectedMethod =
        inc?.paymentMethod ??
        exp?.paymentMethod ??
        (_isIncome ? 'Nequi' : 'Efectivo');
    final now = DateTime.now();
    _selectedDate =
        inc?.incomeDate ??
        exp?.expenseDate ??
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final defaultCats = _categoriesFor(_isIncome);
    _selectedCategory =
        inc?.category ??
        exp?.category ??
        (defaultCats.isNotEmpty
            ? (_isIncome
                ? defaultCats.first
                : (defaultCats.length > 1 ? defaultCats[1] : defaultCats.first))
            : 'Otro');

    _amountController = TextEditingController(
      text:
          inc != null
              ? inc.amount.round().toString()
              : (exp != null ? exp.amount.round().toString() : ''),
    );
    _descriptionController = TextEditingController(
      text: inc?.description ?? exp?.description ?? '',
    );
  }

  List<String> _categoriesFor(bool isIncome) {
    final cats =
        isIncome
            ? widget.viewModel.incomeCategories
            : widget.viewModel.expenseCategories;
    final names = cats.map((c) => c.name).toList();
    if (names.isEmpty) {
      return isIncome
          ? List<String>.from(ExtraIncome.standardCategories)
          : List<String>.from(Expense.standardCategories);
    }
    return names;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_selectedDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _createCategoryInline() async {
    final createdName = await showDialog<String>(
      context: context,
      builder:
          (_) => _NewCategoryInlineDialog(
            type: _isIncome ? 'income' : 'expense',
            viewModel: widget.viewModel,
          ),
    );
    if (createdName != null && createdName.trim().isNotEmpty && mounted) {
      setState(() => _selectedCategory = createdName.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final categories = _categoriesFor(_isIncome);
    if (!categories.contains(_selectedCategory)) {
      categories.insert(0, _selectedCategory);
    }

    return AppBottomSheet(
      title:
          _isEditing
              ? (_isIncome ? 'Editar Ingreso Extra' : 'Editar Gasto / Egreso')
              : (_isIncome
                  ? 'Registrar Ingreso Extra'
                  : 'Registrar Gasto / Egreso'),
      subtitle:
          _isIncome
              ? 'Matrículas, ventas, alquileres, conciertos u otros'
              : 'Arriendo, nómina, instrumentos o servicios',
      icon:
          _isIncome ? Icons.south_west_rounded : Icons.add_card_rounded,
      iconColor: _isIncome ? c.success : c.warning,
      iconBackgroundColor:
          _isIncome ? c.successContainer : c.warningContainer,
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: const Icon(Icons.save_outlined),
          label: Text(
            _isEditing
                ? 'Guardar Cambios'
                : (_isIncome ? 'Guardar Ingreso' : 'Guardar Gasto'),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: _isIncome ? c.success : null,
            foregroundColor: _isIncome ? Colors.white : null,
          ),
          onPressed: () async {
            final amount =
                double.tryParse(_amountController.text.trim()) ?? 0.0;
            if (amount <= 0) return;

            HapticFeedback.lightImpact();
            final desc =
                _descriptionController.text.trim().isNotEmpty
                    ? _descriptionController.text.trim()
                    : _selectedCategory;
            final nav = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);

            if (_isIncome) {
              if (widget.existingIncome != null) {
                await widget.viewModel.updateExtraIncome(
                  incomeId: widget.existingIncome!.id,
                  category: _selectedCategory,
                  description: desc,
                  amount: amount,
                  modality: _selectedModality,
                  paymentMethod: _selectedMethod,
                  incomeDate: _selectedDate,
                );
              } else {
                await widget.viewModel.addExtraIncome(
                  category: _selectedCategory,
                  description: desc,
                  amount: amount,
                  modality: _selectedModality,
                  paymentMethod: _selectedMethod,
                  incomeDate: _selectedDate,
                );
              }
            } else {
              if (widget.existingExpense != null) {
                await widget.viewModel.updateExpense(
                  expenseId: widget.existingExpense!.id,
                  category: _selectedCategory,
                  description: desc,
                  amount: amount,
                  modality: _selectedModality,
                  expenseDate: _selectedDate,
                  paymentMethod: _selectedMethod,
                );
              } else {
                await widget.viewModel.addExpense(
                  category: _selectedCategory,
                  description: desc,
                  amount: amount,
                  modality: _selectedModality,
                  paymentMethod: _selectedMethod,
                  expenseDate: _selectedDate,
                );
              }
            }

            if (!mounted) return;
            nav.pop();
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  '${_isIncome ? "Ingreso" : "Gasto"} de ${CopFormatter.format(amount)} guardado',
                ),
              ),
            );
          },
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_isEditing) ...[
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.north_east_rounded, size: 16),
                    label: Text('Gasto / Egreso'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.south_west_rounded, size: 16),
                    label: Text('Ingreso Extra'),
                  ),
                ],
                selected: {_isIncome},
                onSelectionChanged: (val) {
                  HapticFeedback.selectionClick();
                  final nextIsIncome = val.first;
                  final nextCats = _categoriesFor(nextIsIncome);
                  setState(() {
                    _isIncome = nextIsIncome;
                    _selectedCategory =
                        nextCats.isNotEmpty
                            ? (nextIsIncome
                                ? nextCats.first
                                : (nextCats.length > 1
                                    ? nextCats[1]
                                    : nextCats.first))
                            : 'Otro';
                    _selectedMethod = nextIsIncome ? 'Nequi' : 'Efectivo';
                  });
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<Modality>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: Modality.academia,
                  label: Text('Academia'),
                ),
                ButtonSegment(
                  value: Modality.particular,
                  label: Text('Particulares'),
                ),
              ],
              selected: {_selectedModality},
              onSelectionChanged: (val) {
                setState(() => _selectedModality = val.first);
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                  ),
                  items:
                      categories.map((cat) {
                        return DropdownMenuItem<String>(
                          value: cat,
                          child: Text(cat, overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedCategory = val);
                    }
                  },
                ),
              ),
              const SizedBox(width: 6),
              TextButton.icon(
                onPressed: _createCategoryInline,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nueva'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Valor en COP *',
              prefixText: r'$ ',
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: c.surfaceSubtle,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: c.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              dense: true,
              leading: const Icon(Icons.calendar_month_outlined, size: 18),
              title: const Text(
                'Fecha del movimiento',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              trailing: Text(
                _selectedDate,
                style: AppTheme.tabular(
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
              onTap: _pickDate,
            ),
          ),
          const SizedBox(height: 12),
          Text('Método de pago', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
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
            controller: _descriptionController,
            decoration: InputDecoration(
              labelText: 'Descripción (opcional)',
              hintText:
                  _isIncome
                      ? 'Ej. Venta encordado guitarra / Matrícula'
                      : 'Ej. Arriendo local / Cuerdas de guitarra',
            ),
          ),
        ],
      ),
    );
  }
}

class _NewCategoryInlineDialog extends StatefulWidget {
  const _NewCategoryInlineDialog({
    required this.type,
    required this.viewModel,
  });

  final String type;
  final AppViewModel viewModel;

  @override
  State<_NewCategoryInlineDialog> createState() =>
      _NewCategoryInlineDialogState();
}

class _NewCategoryInlineDialogState extends State<_NewCategoryInlineDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.type == 'income'
            ? 'Nueva Categoría de Ingreso'
            : 'Nueva Categoría de Gasto',
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Nombre de la categoría',
          hintText:
              widget.type == 'income'
                  ? 'Ej. Venta de libros / Partituras'
                  : 'Ej. Papelería / Refrigerios',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () async {
            final name = _controller.text.trim();
            if (name.isEmpty) return;
            await widget.viewModel.saveFinanceCategory(
              type: widget.type,
              name: name,
            );
            if (context.mounted) {
              Navigator.of(context).pop(name);
            }
          },
          child: const Text('Crear'),
        ),
      ],
    );
  }
}
