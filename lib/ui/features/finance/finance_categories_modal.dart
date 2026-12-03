import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../view_models/app_view_model.dart';

class FinanceCategoriesModal {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
    String initialType = 'expense',
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder:
          (_) => _FinanceCategoriesSheet(
            viewModel: viewModel,
            initialType: initialType,
          ),
    );
  }
}

class _FinanceCategoriesSheet extends StatefulWidget {
  const _FinanceCategoriesSheet({
    required this.viewModel,
    required this.initialType,
  });

  final AppViewModel viewModel;
  final String initialType;

  @override
  State<_FinanceCategoriesSheet> createState() =>
      _FinanceCategoriesSheetState();
}

class _FinanceCategoriesSheetState extends State<_FinanceCategoriesSheet> {
  late String _selectedType;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
  }

  Future<void> _openEditor({FinanceCategory? existing}) async {
    await showDialog<void>(
      context: context,
      builder:
          (_) => _CategoryEditorDialog(
            viewModel: widget.viewModel,
            type: _selectedType,
            existing: existing,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final items =
            _selectedType == 'income'
                ? widget.viewModel.incomeCategories
                : widget.viewModel.expenseCategories;

        return AppBottomSheet(
          title: 'Categorías de Finanzas',
          subtitle:
              'Personaliza categorías para clasificar tus ingresos extra y egresos',
          icon: Icons.label_outline_rounded,
          footer: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.add_rounded),
              label: Text(
                _selectedType == 'income'
                    ? 'Agregar Categoría de Ingreso'
                    : 'Agregar Categoría de Gasto',
              ),
              onPressed: () => _openEditor(),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'expense', label: Text('Egresos')),
                    ButtonSegment(
                      value: 'income',
                      label: Text('Ingresos Extra'),
                    ),
                  ],
                  selected: {_selectedType},
                  onSelectionChanged: (val) {
                    setState(() => _selectedType = val.first);
                  },
                ),
              ),
              const SizedBox(height: 12),
              ...items.map((cat) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: c.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _selectedType == 'income'
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        size: 18,
                        color: _selectedType == 'income' ? c.success : cs.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          cat.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Renombrar',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _openEditor(existing: cat),
                      ),
                      if (items.length > 1)
                        IconButton(
                          tooltip: 'Eliminar',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          onPressed:
                              () => widget.viewModel.deleteFinanceCategory(
                                cat.id,
                              ),
                        ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryEditorDialog extends StatefulWidget {
  const _CategoryEditorDialog({
    required this.viewModel,
    required this.type,
    this.existing,
  });

  final AppViewModel viewModel;
  final String type;
  final FinanceCategory? existing;

  @override
  State<_CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<_CategoryEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.existing?.name ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing != null ? 'Renombrar Categoría' : 'Nueva Categoría',
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Nombre',
          hintText: 'Ej. Publicidad / Venta de libros',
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
              id: widget.existing?.id,
              type: widget.type,
              name: name,
            );
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
