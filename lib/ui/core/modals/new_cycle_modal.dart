import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/status_pill.dart';

class NewCycleModal {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
  }) async {
    BillingType billingType = student.defaultBillingType;
    String selectedMonth = viewModel.selectedPeriodMonth;
    String selectedStartDate = PeriodHelper.defaultStartDateForMonth(
      selectedMonth,
    );
    bool leaveAsPlanned =
        selectedMonth.compareTo(PeriodHelper.currentMonthIso()) > 0;
    final classesController = TextEditingController(
      text:
          (billingType == BillingType.single ? 1 : student.defaultPackSize)
              .toString(),
    );
    final priceController = TextEditingController(
      text: student.netDefaultPrice.round().toString(),
    );
    final initialPaymentController = TextEditingController(text: '0');
    final titleController = TextEditingController(
      text:
          billingType == BillingType.single
              ? 'Clase Suelta (${student.instrumentsSummary})'
              : '${PeriodHelper.formatMonth(selectedMonth)} (${student.defaultPackSize} clases)',
    );
    String selectedMethod = PaymentTransaction.colombianMethods.first;

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final c = context.academyColors;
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
                        billingType == BillingType.single
                            ? 1
                            : (int.tryParse(classesController.text.trim()) ??
                                4);
                    final totalPrice =
                        double.tryParse(priceController.text.trim()) ?? 0.0;
                    final initialPayment =
                        double.tryParse(initialPaymentController.text.trim()) ??
                        0.0;

                    await viewModel.startNewBillingCycle(
                      studentId: student.id,
                      title:
                          titleController.text.trim().isNotEmpty
                              ? titleController.text.trim()
                              : 'Ciclo de clases',
                      billingType: billingType,
                      totalClasses: totalClasses,
                      totalPrice: totalPrice,
                      initialPayment: initialPayment,
                      paymentMethod: selectedMethod,
                      periodMonth: selectedMonth,
                      startDate: selectedStartDate,
                      status:
                          leaveAsPlanned
                              ? BillingCycleStatus.planned
                              : BillingCycleStatus.active,
                      basePrice: student.defaultPrice,
                      discountPercent:
                          student.isScholarship
                              ? student.scholarshipPercent
                              : 0.0,
                    );
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                    }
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
                      selected: {billingType},
                      onSelectionChanged: (val) {
                        HapticFeedback.selectionClick();
                        setModalState(() {
                          billingType = val.first;
                          if (billingType == BillingType.single) {
                            classesController.text = '1';
                            titleController.text =
                                'Clase Suelta (${student.instrument})';
                            priceController.text =
                                student.pricePerClass.round().toString();
                          } else {
                            classesController.text =
                                student.defaultPackSize.toString();
                            titleController.text =
                                '${PeriodHelper.formatMonth(selectedMonth)} (${student.defaultPackSize} clases)';
                            priceController.text =
                                student.netDefaultPrice.round().toString();
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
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
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: () {
                            setModalState(() {
                              selectedMonth = PeriodHelper.addMonths(
                                selectedMonth,
                                -1,
                              );
                              selectedStartDate =
                                  PeriodHelper.defaultStartDateForMonth(
                                    selectedMonth,
                                  );
                              leaveAsPlanned =
                                  selectedMonth.compareTo(
                                    PeriodHelper.currentMonthIso(),
                                  ) >
                                  0;
                              if (billingType == BillingType.pack) {
                                titleController.text =
                                    '${PeriodHelper.formatMonth(selectedMonth)} (${classesController.text} clases)';
                              }
                            });
                          },
                        ),
                        Expanded(
                          child: Text(
                            PeriodHelper.formatMonth(selectedMonth),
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
                            setModalState(() {
                              selectedMonth = PeriodHelper.addMonths(
                                selectedMonth,
                                1,
                              );
                              selectedStartDate =
                                  PeriodHelper.defaultStartDateForMonth(
                                    selectedMonth,
                                  );
                              leaveAsPlanned =
                                  selectedMonth.compareTo(
                                    PeriodHelper.currentMonthIso(),
                                  ) >
                                  0;
                              if (billingType == BillingType.pack) {
                                titleController.text =
                                    '${PeriodHelper.formatMonth(selectedMonth)} (${classesController.text} clases)';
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
                        icon: const Icon(
                          Icons.calendar_today_rounded,
                          size: 15,
                        ),
                        label: Text(
                          'Inicio: $selectedStartDate',
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () async {
                          final parsed =
                              DateTime.tryParse(selectedStartDate) ??
                              DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: parsed,
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2032),
                          );
                          if (picked != null) {
                            setModalState(() {
                              selectedStartDate =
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
                      value: leaveAsPlanned,
                      onChanged: (v) {
                        setModalState(() => leaveAsPlanned = v);
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del ciclo o paquete',
                      hintText: 'Ej. Mensualidad Enero / Clase Suelta',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (billingType == BillingType.pack) ...[
                        Expanded(
                          child: TextField(
                            controller: classesController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'N° de clases',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: priceController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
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
                          controller: initialPaymentController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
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
                          setModalState(() {
                            initialPaymentController.text =
                                priceController.text;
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
                            label: Text(m),
                            selected: selectedMethod == m,
                            onSelected: (_) {
                              setModalState(() => selectedMethod = m);
                            },
                          );
                        }).toList(),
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
