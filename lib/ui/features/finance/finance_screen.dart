import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/monthly_report_service.dart';
import '../../../domain/services/whatsapp_template_service.dart';
import '../../core/app_theme.dart';
import '../../core/modals/action_modals.dart';
import '../../core/widgets/academy_card.dart';
import '../../core/widgets/animated_cop_text.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../core/widgets/brand_icons.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/status_pill.dart';
import '../../view_models/app_view_model.dart';
import '../../view_models/update_view_model.dart';
import '../schedule/schedule_modals.dart';
import 'month_planning_modal.dart';
import 'monthly_finance_chart.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({
    super.key,
    required this.viewModel,
    this.updateViewModel,
  });

  final AppViewModel viewModel;
  final UpdateViewModel? updateViewModel;

  static Future<void> showAddExpenseModal(
    BuildContext context, {
    required AppViewModel viewModel,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _AddExpenseSheet(viewModel: viewModel),
    );
  }

  static Future<void> showBackupModal(
    BuildContext context, {
    required AppViewModel viewModel,
  }) async {
    final jsonBackup = await viewModel.exportBackupJson();
    if (!context.mounted) return;
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _BackupSheet(
        viewModel: viewModel,
        jsonBackup: jsonBackup,
      ),
    );
  }

  static Future<void> showMonthlyReportModal(
    BuildContext context, {
    required AppViewModel viewModel,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _MonthlyReportSheet(viewModel: viewModel),
    );
  }

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _AddExpenseSheet extends StatefulWidget {
  const _AddExpenseSheet({required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  String _selectedCategory = Expense.standardCategories[1];
  Modality _selectedModality = Modality.academia;
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Registrar Gasto / Egreso',
      subtitle: 'Arriendo, nómina, instrumentos o servicios',
      icon: Icons.add_card_rounded,
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: const Icon(Icons.save_outlined),
          label: const Text('Guardar Gasto'),
          onPressed: () async {
            final amount =
                double.tryParse(_amountController.text.trim()) ?? 0;
            if (amount <= 0) return;

            await widget.viewModel.addExpense(
              category: _selectedCategory,
              description:
                  _descriptionController.text.trim().isNotEmpty
                      ? _descriptionController.text.trim()
                      : _selectedCategory,
              amount: amount,
              modality: _selectedModality,
            );
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedCategory,
            decoration: const InputDecoration(
              labelText: 'Categoría del gasto',
            ),
            items:
                Expense.standardCategories.map((cat) {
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
          TextField(
            controller: _descriptionController,
            decoration: const InputDecoration(
              labelText: 'Descripción (opcional)',
              hintText: 'Ej. Arriendo local / Cuerdas de guitarra',
            ),
          ),
        ],
      ),
    );
  }
}

class _BackupSheet extends StatefulWidget {
  const _BackupSheet({required this.viewModel, required this.jsonBackup});

  final AppViewModel viewModel;
  final String jsonBackup;

  @override
  State<_BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends State<_BackupSheet> {
  final TextEditingController _importController = TextEditingController();

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    return AppBottomSheet(
      title: 'Copia de Seguridad (JSON)',
      subtitle: 'Tus datos viven 100% en tu teléfono sin internet',
      icon: Icons.backup_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.copy_all_rounded),
              label: const Text('Copiar Respaldo Completo'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: widget.jsonBackup));
                if (context.mounted) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Copia de seguridad copiada al portapapeles',
                      ),
                    ),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Text(
            'Restaurar desde una copia de seguridad',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _importController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Pega aquí el contenido JSON de tu respaldo...',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonal(
              onPressed: () async {
                final raw = _importController.text.trim();
                if (raw.isEmpty) return;
                try {
                  await widget.viewModel.importBackupJson(raw);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Copia de seguridad restaurada'),
                      ),
                    );
                  }
                } catch (_) {
                  if (context.mounted) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'El formato JSON no es válido. Verifica el texto pegado.',
                        ),
                      ),
                    );
                  }
                }
              },
              child: const Text('Restaurar JSON'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyReportSheet extends StatelessWidget {
  const _MonthlyReportSheet({required this.viewModel});

  final AppViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final periodLabel = PeriodHelper.formatMonth(viewModel.selectedPeriodMonth);
    final summaryText = MonthlyReportService.buildWhatsAppSummary(
      settings: viewModel.settings,
      periodLabel: periodLabel,
      summary: viewModel.financialSummary,
      payrolls: viewModel.teacherPayrolls,
      activeStudentsCount: viewModel.students.length,
      pausedStudentsCount: viewModel.pausedStudents.length,
    );
    final csvText = MonthlyReportService.buildCsvReport(
      periodLabel: periodLabel,
      payments: viewModel.allPayments,
      expenses: viewModel.expenses,
      summary: viewModel.financialSummary,
    );

    return AppBottomSheet(
      title: 'Cierre del Mes • $periodLabel',
      subtitle: 'Comparte el resumen o copia la tabla para Excel / Sheets',
      icon: Icons.summarize_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.borderSubtle),
            ),
            child: SelectableText(
              summaryText,
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.whatsapp,
                    foregroundColor: Colors.white,
                  ),
                  icon: const WhatsAppBrandIcon(size: 18),
                  label: const Text('Enviar Resumen'),
                  onPressed: () async {
                    final opened = await WhatsAppTemplateService.openWhatsApp(
                      rawPhone: viewModel.settings.ownerPhone,
                      message: summaryText,
                      countryCode: viewModel.settings.countryCode,
                    );
                    if (!opened && context.mounted) {
                      await Clipboard.setData(ClipboardData(text: summaryText));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Resumen copiado al portapapeles para compartir',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.table_chart_outlined, size: 18),
                  label: const Text('Copiar CSV'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: csvText));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Reporte CSV copiado (listo para pegar en Excel o Sheets)',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FinanceScreenState extends State<FinanceScreen> {
  int _selectedSection = 0; // 0 = Resumen, 1 = Movimientos, 2 = Sistema
  int _movementsFilter = 0; // 0 = Todos, 1 = Ingresos, 2 = Gastos

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final summary = widget.viewModel.financialSummary;
    final totalFlow = summary.totalIncome + summary.totalExpenses;
    final incomeRatio =
        totalFlow > 0 ? (summary.totalIncome / totalFlow).clamp(0.0, 1.0) : 0.5;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // 1. Tira de periodo + Planificar Meses
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                visualDensity: VisualDensity.compact,
                label: const Text('Todo el historial'),
                selected: widget.viewModel.financeMonthFilter == null,
                onSelected: (_) => widget.viewModel.setFinanceMonthFilter(null),
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  PeriodHelper.formatMonth(
                    widget.viewModel.selectedPeriodMonth,
                  ),
                ),
                selected:
                    widget.viewModel.financeMonthFilter ==
                    widget.viewModel.selectedPeriodMonth,
                onSelected:
                    (_) => widget.viewModel.setFinanceMonthFilter(
                      widget.viewModel.selectedPeriodMonth,
                    ),
              ),
              const SizedBox(width: 6),
              ActionChip(
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.event_note_rounded, size: 16),
                label: const Text('Planificar Meses'),
                onPressed:
                    () => MonthPlanningModal.showMonthPlanningModal(
                      context,
                      viewModel: widget.viewModel,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 2. Tarjeta Ejecutiva de Utilidad Neta
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [c.brandMidnight, c.brandMidnightEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Utilidad Neta Total (Ingresos - Gastos)',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedCopText(
                amount: summary.netProfit,
                style: AppTheme.tabular(
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 6,
                  child: Row(
                    children: [
                      Expanded(
                        flex: (incomeRatio * 100).round().clamp(1, 99),
                        child: Container(color: const Color(0xFF5CD695)),
                      ),
                      Expanded(
                        flex: ((1 - incomeRatio) * 100).round().clamp(1, 99),
                        child: Container(color: const Color(0xFFF0BC5E)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _DarkStat(
                      label: 'Recaudado',
                      value: CopFormatter.format(summary.totalIncome),
                      color: const Color(0xFF5CD695),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _DarkStat(
                      label: 'Gastos',
                      value: CopFormatter.format(summary.totalExpenses),
                      color: const Color(0xFFF0BC5E),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _DarkStat(
                      label: 'Por Cobrar',
                      value: CopFormatter.format(
                        summary.totalPendingReceivables,
                      ),
                      color: const Color(0xFFF87171),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Navegación interna en 3 pestañas limpias
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 0, label: Text('Resumen')),
            ButtonSegment(value: 1, label: Text('Movimientos')),
            ButtonSegment(value: 2, label: Text('Sistema')),
          ],
          selected: {_selectedSection},
          onSelectionChanged: (val) {
            HapticFeedback.selectionClick();
            setState(() => _selectedSection = val.first);
          },
        ),
        const SizedBox(height: 14),

        if (_selectedSection == 0) _buildSummaryTab(context, summary),
        if (_selectedSection == 1) _buildMovementsTab(context),
        if (_selectedSection == 2) _buildSystemTab(context),
      ],
    );
  }

  Widget _buildSummaryTab(BuildContext context, FinancialSummary summary) {
    final c = context.academyColors;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AcademyCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.school_rounded, size: 18, color: c.academia),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Mi Academia',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: c.academia,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _RowLine(
                      label: 'Recaudado',
                      value: CopFormatter.format(summary.academiaIncome),
                      color: c.success,
                    ),
                    const SizedBox(height: 4),
                    _RowLine(
                      label: 'Por cobrar',
                      value: CopFormatter.format(
                        summary.academiaPendingReceivables,
                      ),
                      color: c.danger,
                    ),
                    const SizedBox(height: 4),
                    _RowLine(
                      label: 'Gastos',
                      value: CopFormatter.format(summary.academiaExpenses),
                      color: c.textSecondary,
                    ),
                    const Divider(height: 16),
                    _RowLine(
                      label: 'Neto',
                      value: CopFormatter.format(summary.academiaNetProfit),
                      color: c.academia,
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AcademyCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.person_pin_circle_rounded,
                          size: 18,
                          color: c.particular,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Particulares',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: c.particular,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _RowLine(
                      label: 'Recaudado',
                      value: CopFormatter.format(summary.particularIncome),
                      color: c.success,
                    ),
                    const SizedBox(height: 4),
                    _RowLine(
                      label: 'Por cobrar',
                      value: CopFormatter.format(
                        summary.particularPendingReceivables,
                      ),
                      color: c.danger,
                    ),
                    const SizedBox(height: 4),
                    _RowLine(
                      label: 'Gastos',
                      value: CopFormatter.format(summary.particularExpenses),
                      color: c.textSecondary,
                    ),
                    const Divider(height: 16),
                    _RowLine(
                      label: 'Neto',
                      value: CopFormatter.format(summary.particularNetProfit),
                      color: c.particular,
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        MonthlyFinanceChart(points: widget.viewModel.monthlyFinanceSeries),
        const SizedBox(height: 12),
        AcademyCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.summarize_outlined, size: 18),
                  label: const Text('Exportar Cierre del Mes'),
                  onPressed:
                      () => FinanceScreen.showMonthlyReportModal(
                        context,
                        viewModel: widget.viewModel,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.backup_outlined, size: 18),
                label: const Text('JSON'),
                onPressed:
                    () => FinanceScreen.showBackupModal(
                      context,
                      viewModel: widget.viewModel,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMovementsTab(BuildContext context) {
    final c = context.academyColors;
    final payments = widget.viewModel.allPayments;
    final expenses = widget.viewModel.expenses;

    final showPayments = _movementsFilter == 0 || _movementsFilter == 1;
    final showExpenses = _movementsFilter == 0 || _movementsFilter == 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(
              visualDensity: VisualDensity.compact,
              label: Text('Todos (${payments.length + expenses.length})'),
              selected: _movementsFilter == 0,
              onSelected: (_) => setState(() => _movementsFilter = 0),
            ),
            ChoiceChip(
              visualDensity: VisualDensity.compact,
              label: Text('Ingresos (${payments.length})'),
              selected: _movementsFilter == 1,
              onSelected: (_) => setState(() => _movementsFilter = 1),
            ),
            ChoiceChip(
              visualDensity: VisualDensity.compact,
              label: Text('Gastos (${expenses.length})'),
              selected: _movementsFilter == 2,
              onSelected: (_) => setState(() => _movementsFilter = 2),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if ((showPayments && payments.isEmpty) &&
            (showExpenses && expenses.isEmpty))
          EmptyStateView(
            icon: Icons.receipt_long_rounded,
            title: 'Sin movimientos registrados',
            subtitle:
                'Aquí verás los abonos de estudiantes y tus gastos operativos.',
            actionLabel: 'Registrar Gasto',
            onAction:
                () => FinanceScreen.showAddExpenseModal(
                  context,
                  viewModel: widget.viewModel,
                ),
          )
        else ...[
          if (showExpenses)
            ...expenses.map((expense) {
              return AcademyCard(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: c.warningContainer,
                      child: Icon(
                        Icons.north_east_rounded,
                        color: c.warning,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            expense.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            '${expense.expenseDate} • ${expense.modality.label} • ${expense.description}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '-${CopFormatter.format(expense.amount)}',
                          style: AppTheme.tabular(
                            TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: c.warning,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap:
                              () => widget.viewModel.deleteExpense(expense.id),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Text(
                              'Eliminar',
                              style: TextStyle(
                                fontSize: 11,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          if (showPayments)
            ...payments.take(20).map((p) {
              return AcademyCard(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: c.successContainer,
                      child:
                          isNequiMethod(p.method)
                              ? const NequiBrandIcon(size: 18)
                              : Icon(
                                Icons.south_west_rounded,
                                color: c.success,
                                size: 18,
                              ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.studentName ?? 'Estudiante',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            '${p.paymentDate} • ${p.method}${p.notes.isNotEmpty ? " • ${p.notes}" : ""}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+${CopFormatter.format(p.amount)}',
                      style: AppTheme.tabular(
                        TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: c.success,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ],
    );
  }

  Widget _buildSystemTab(BuildContext context) {
    final c = context.academyColors;
    return Column(
      children: [
        AcademyCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.tune_rounded),
                title: const Text(
                  'Personalizar Academia y Tema',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${widget.viewModel.settings.academyName} • Tema: ${_themeLabel(widget.viewModel.themeModeKey)}',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap:
                    () => ActionModals.showAcademySettingsModal(
                      context,
                      viewModel: widget.viewModel,
                    ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.meeting_room_outlined),
                title: const Text(
                  'Salones y Lugares de Clase',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${widget.viewModel.rooms.length} salones configurados',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap:
                    () => ScheduleModals.showRoomsManagerModal(
                      context,
                      viewModel: widget.viewModel,
                    ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: const Text(
                  'Copia de Seguridad Local (JSON)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Exporta o restaura toda tu base de datos',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap:
                    () => FinanceScreen.showBackupModal(
                      context,
                      viewModel: widget.viewModel,
                    ),
              ),
            ],
          ),
        ),
        if (widget.updateViewModel != null) ...[
          const SizedBox(height: 12),
          _RemoteUpdateCard(updateViewModel: widget.updateViewModel!),
        ],
      ],
    );
  }

  String _themeLabel(String mode) {
    return switch (mode) {
      'light' => 'Claro',
      'dark' => 'Oscuro',
      _ => 'Sistema',
    };
  }
}

class _DarkStat extends StatelessWidget {
  const _DarkStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.72),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.tabular(
            TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _RowLine extends StatelessWidget {
  const _RowLine({
    required this.label,
    required this.value,
    required this.color,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: c.textSecondary,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: AppTheme.tabular(
              TextStyle(
                fontSize: 12.5,
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RemoteUpdateCard extends StatelessWidget {
  const _RemoteUpdateCard({required this.updateViewModel});

  final UpdateViewModel updateViewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: updateViewModel,
      builder: (context, _) {
        final c = context.academyColors;
        final cs = Theme.of(context).colorScheme;
        final state = updateViewModel.state;
        final isBusy =
            state == AppUpdateState.checking ||
            state == AppUpdateState.downloading;

        final String statusText = switch (state) {
          AppUpdateState.checking => 'Buscando actualizaciones disponibles...',
          AppUpdateState.upToDate => 'Tu aplicación está al día.',
          AppUpdateState.available =>
            'Hay una nueva actualización lista para descargar.',
          AppUpdateState.downloading => 'Descargando actualización remota...',
          AppUpdateState.restartRequired =>
            'Actualización descargada. Cierra y vuelve a abrir la app para aplicarla.',
          AppUpdateState.error =>
            updateViewModel.errorMessage ??
                'No se pudo comprobar actualizaciones.',
          AppUpdateState.unavailable =>
            'Las actualizaciones remotas aplican en la versión compilada con Shorebird.',
          AppUpdateState.idle =>
            'Recibe mejoras y nuevas funciones sin reinstalar el APK.',
        };

        return AcademyCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.system_update_rounded,
                    size: 19,
                    color: cs.primary,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Actualizaciones Remotas (Shorebird)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: StatusPill(
                      label: updateViewModel.versionLabel,
                      foregroundColor: cs.primary,
                      backgroundColor: cs.primaryContainer,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                statusText,
                style: TextStyle(
                  fontSize: 12.5,
                  color:
                      state == AppUpdateState.error
                          ? c.danger
                          : (state == AppUpdateState.restartRequired
                              ? c.success
                              : c.textSecondary),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child:
                    state == AppUpdateState.available
                        ? FilledButton.icon(
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: const Text('Descargar actualización ahora'),
                          onPressed: () => updateViewModel.downloadUpdate(),
                        )
                        : OutlinedButton.icon(
                          icon:
                              isBusy
                                  ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(
                            isBusy
                                ? 'Comprobando...'
                                : 'Buscar actualizaciones',
                          ),
                          onPressed:
                              isBusy
                                  ? null
                                  : () async {
                                    final result =
                                        await updateViewModel
                                            .checkForUpdateManually();
                                    if (!context.mounted) return;
                                    final msg = switch (result) {
                                      AppUpdateState.upToDate =>
                                        'Ya tienes la versión más reciente.',
                                      AppUpdateState.available =>
                                        '¡Hay una actualización disponible! Puedes descargarla arriba.',
                                      AppUpdateState.restartRequired =>
                                        'Actualización lista. Reinicia la app para aplicarla.',
                                      AppUpdateState.unavailable =>
                                        'Las actualizaciones OTA solo funcionan en el APK release de Shorebird.',
                                      AppUpdateState.error =>
                                        updateViewModel.errorMessage ??
                                            'Error al comprobar actualizaciones.',
                                      _ => 'Comprobación finalizada.',
                                    };
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(msg)),
                                    );
                                  },
                        ),
              ),
            ],
          ),
        );
      },
    );
  }
}
