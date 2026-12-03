import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/modals/action_modals.dart';
import '../../view_models/app_view_model.dart';
import '../../view_models/update_view_model.dart';
import 'month_planning_modal.dart';

class FinanceScreen extends StatelessWidget {
  const FinanceScreen({
    super.key,
    required this.viewModel,
    this.updateViewModel,
  });

  final AppViewModel viewModel;
  final UpdateViewModel? updateViewModel;

  Future<void> _showAddExpenseDialog(BuildContext context) async {
    String selectedCategory = Expense.standardCategories[1]; // Arriendo
    Modality selectedModality = Modality.academia;
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Registrar Gasto / Egreso'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SegmentedButton<Modality>(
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
                      selected: {selectedModality},
                      onSelectionChanged: (val) {
                        setDialogState(() {
                          selectedModality = val.first;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Categoría del gasto',
                      ),
                      items:
                          Expense.standardCategories.map((cat) {
                            return DropdownMenuItem<String>(
                              value: cat,
                              child: Text(
                                cat,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedCategory = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Valor en COP *',
                        prefixText: r'$ ',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        hintText: 'Ej. Arriendo local / Cuerdas de guitarra',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () async {
                    final amount =
                        double.tryParse(amountController.text.trim()) ?? 0;
                    if (amount <= 0) return;

                    await viewModel.addExpense(
                      category: selectedCategory,
                      description:
                          descriptionController.text.trim().isNotEmpty
                              ? descriptionController.text.trim()
                              : selectedCategory,
                      amount: amount,
                      modality: selectedModality,
                    );
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: const Text('Guardar Gasto'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showBackupDialog(BuildContext context) async {
    final jsonBackup = await viewModel.exportBackupJson();
    if (!context.mounted) return;

    final importController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Copia de Seguridad Local (JSON)'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Tus datos se guardan 100% en tu teléfono sin necesidad de internet. Puedes copiar este respaldo para guardarlo en tus notas, Drive o WhatsApp:',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.copy_all_rounded),
                    label: const Text('Copiar Respaldo Completo'),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: jsonBackup));
                      if (dialogContext.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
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
                const Divider(height: 24),
                const Text(
                  'Restaurar desde una copia de seguridad:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: importController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Pega aquí el contenido JSON de tu respaldo...',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cerrar'),
            ),
            if (importController.text.isNotEmpty || true)
              FilledButton.tonal(
                onPressed: () async {
                  final raw = importController.text.trim();
                  if (raw.isEmpty) return;
                  try {
                    await viewModel.importBackupJson(raw);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Copia de seguridad restaurada'),
                        ),
                      );
                    }
                  } catch (e) {
                    if (dialogContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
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
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = viewModel.financialSummary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      children: [
        // Filtro por Mes + Planificador de Meses Próximos
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                visualDensity: VisualDensity.compact,
                label: const Text('Todo el historial'),
                selected: viewModel.financeMonthFilter == null,
                onSelected: (_) => viewModel.setFinanceMonthFilter(null),
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  PeriodHelper.formatMonth(viewModel.selectedPeriodMonth),
                ),
                selected:
                    viewModel.financeMonthFilter ==
                    viewModel.selectedPeriodMonth,
                onSelected:
                    (_) => viewModel.setFinanceMonthFilter(
                      viewModel.selectedPeriodMonth,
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
                      viewModel: viewModel,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Tarjeta Principal de Utilidad Neta y Balance General (COP)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A237E), Color(0xFF283593)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Utilidad Neta Total (Ingresos - Gastos)',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                CopFormatter.format(summary.netProfit),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Divider(color: Colors.white24, height: 24),
              Row(
                children: [
                  Expanded(
                    child: _DarkStat(
                      label: 'Total Recaudado',
                      value: CopFormatter.format(summary.totalIncome),
                      color: const Color(0xFF81C784),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _DarkStat(
                      label: 'Total Gastos',
                      value: CopFormatter.format(summary.totalExpenses),
                      color: const Color(0xFFFFB74D),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _DarkStat(
                      label: 'Falta por Cobrar',
                      value: CopFormatter.format(summary.totalPendingReceivables),
                      color: const Color(0xFFEF9A9A),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Comparativa: Mi Academia vs Clases Particulares
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.school_rounded,
                            size: 18,
                            color: AppTheme.academiaColor,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Mi Academia',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                                color: AppTheme.academiaColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _RowLine(
                        label: 'Recaudado:',
                        value: CopFormatter.format(summary.academiaIncome),
                        color: AppTheme.successColor,
                      ),
                      const SizedBox(height: 4),
                      _RowLine(
                        label: 'Por cobrar:',
                        value: CopFormatter.format(
                          summary.academiaPendingReceivables,
                        ),
                        color: AppTheme.dangerColor,
                      ),
                      const SizedBox(height: 4),
                      _RowLine(
                        label: 'Gastos:',
                        value: CopFormatter.format(summary.academiaExpenses),
                        color: Colors.grey.shade800,
                      ),
                      const Divider(height: 16),
                      _RowLine(
                        label: 'Neto:',
                        value: CopFormatter.format(summary.academiaNetProfit),
                        color: AppTheme.academiaColor,
                        isBold: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.person_pin_circle_rounded,
                            size: 18,
                            color: AppTheme.particularColor,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Particulares',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                                color: AppTheme.particularColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _RowLine(
                        label: 'Recaudado:',
                        value: CopFormatter.format(summary.particularIncome),
                        color: AppTheme.successColor,
                      ),
                      const SizedBox(height: 4),
                      _RowLine(
                        label: 'Por cobrar:',
                        value: CopFormatter.format(
                          summary.particularPendingReceivables,
                        ),
                        color: AppTheme.dangerColor,
                      ),
                      const SizedBox(height: 4),
                      _RowLine(
                        label: 'Gastos:',
                        value: CopFormatter.format(summary.particularExpenses),
                        color: Colors.grey.shade800,
                      ),
                      const Divider(height: 16),
                      _RowLine(
                        label: 'Neto:',
                        value: CopFormatter.format(summary.particularNetProfit),
                        color: AppTheme.particularColor,
                        isBold: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Acciones de Administración y Personalización
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.add_card_rounded, size: 18),
                label: const Text('Registrar Gasto'),
                onPressed: () => _showAddExpenseDialog(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.backup_outlined, size: 18),
                label: const Text('Copia Seguridad'),
                onPressed: () => _showBackupDialog(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: Text(
              'Personalizar Nombre de Academia (${viewModel.settings.academyName}) y Cuentas Nequi/Daviplata',
            ),
            onPressed:
                () => ActionModals.showAcademySettingsModal(
                  context,
                  viewModel: viewModel,
                ),
          ),
        ),
        if (updateViewModel != null) ...[
          const SizedBox(height: 12),
          _RemoteUpdateCard(updateViewModel: updateViewModel!),
        ],

        const SizedBox(height: 16),

        // Gastos Operativos y Pagos a Profesores
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gastos y Liquidaciones Registradas (${viewModel.expenses.length})',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (viewModel.expenses.isEmpty)
                  Text(
                    'No hay gastos registrados.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  )
                else
                  ...viewModel.expenses.map((expense) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFFFF3E0),
                        child: Icon(
                          Icons.outbox_rounded,
                          color: AppTheme.warningColor,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        '${CopFormatter.format(expense.amount)} • ${expense.category}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        '${expense.expenseDate} (${expense.modality.label}) • ${expense.description}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => viewModel.deleteExpense(expense.id),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Últimos Abonos y Pagos Recibidos
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Últimos Pagos y Abonos Recibidos (${viewModel.allPayments.length})',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (viewModel.allPayments.isEmpty)
                  Text(
                    'Aún no hay pagos registrados.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  )
                else
                  ...viewModel.allPayments.take(15).map((p) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE8F5E9),
                        child: Icon(
                          Icons.south_west_rounded,
                          color: AppTheme.successColor,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        '${CopFormatter.format(p.amount)} • ${p.studentName ?? "Estudiante"}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: Text(
                        '${p.paymentDate} • ${p.method}${p.notes.isNotEmpty ? " • ${p.notes}" : ""}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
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
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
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
              color: Colors.grey.shade700,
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
            style: TextStyle(
              fontSize: 12.5,
              color: color,
              fontWeight: FontWeight.bold,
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

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.system_update_rounded,
                      size: 19,
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Actualizaciones Remotas (Shorebird)',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8EAF6),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        updateViewModel.versionLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryColor,
                        ),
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
                            ? AppTheme.dangerColor
                            : (state == AppUpdateState.restartRequired
                                ? AppTheme.successColor
                                : Colors.grey.shade700),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child:
                      state == AppUpdateState.available
                          ? FilledButton.icon(
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: const Text('Descargar actualización'),
                            onPressed: () async {
                              final ok = await updateViewModel.downloadUpdate();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'Actualización lista. Reinicia la app para aplicarla.'
                                          : (updateViewModel.errorMessage ??
                                              'Error al descargar la actualización.'),
                                    ),
                                  ),
                                );
                              }
                            },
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
                              state == AppUpdateState.checking
                                  ? 'Buscando...'
                                  : (state == AppUpdateState.downloading
                                      ? 'Descargando...'
                                      : 'Buscar actualizaciones'),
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
                                          'Tu aplicación ya tiene la última versión.',
                                        AppUpdateState.available =>
                                          '¡Hay una nueva actualización disponible!',
                                        AppUpdateState.restartRequired =>
                                          'Actualización lista. Cierra y vuelve a abrir la app.',
                                        AppUpdateState.unavailable =>
                                          'Solo disponible en la APK compilada con Shorebird.',
                                        AppUpdateState.error =>
                                          updateViewModel.errorMessage ??
                                              'Sin conexión para verificar.',
                                        _ => 'Verificación completada.',
                                      };
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(SnackBar(content: Text(msg)));
                                    },
                          ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
