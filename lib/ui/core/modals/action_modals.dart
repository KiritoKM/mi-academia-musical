import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/whatsapp_template_service.dart';
import '../../features/finance/month_planning_modal.dart';
import '../../features/schedule/schedule_modals.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';

class ActionModals {
  // ---------------------------------------------------------------------------
  // 1. MODAL: REGISTRAR CLASE / ASISTENCIA + BITÁCORA PEDAGÓGICA
  // ---------------------------------------------------------------------------
  static Future<void> showRecordClassModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
  }) async {
    final cycle = student.activeCycle;
    if (cycle == null) {
      await showNewCycleModal(
        context,
        viewModel: viewModel,
        student: student,
      );
      return;
    }

    final studentInstruments = student.instrumentList;
    String selectedInstrument = studentInstruments.first;

    ({Teacher? teacher, double defaultRate, bool isExternal, bool isPrepaidMonth})
    resolveTeacherInfo(String inst) {
      var teacherId = student.teacherId;
      double? customRate = student.customTeacherRate;
      for (final si in student.enrolledInstruments) {
        if (si.instrument == inst) {
          teacherId = si.teacherId;
          customRate = si.customTeacherRate ?? customRate;
          break;
        }
      }
      final t = viewModel.findTeacherById(teacherId);
      final isExt = t != null && !t.isOwner;
      final rate = isExt ? (customRate ?? t.defaultRatePerClass) : 0.0;
      var prepaid = false;
      if (isExt) {
        final currentMonth = PeriodHelper.currentMonthIso();
        for (final p in viewModel.teacherPayrolls) {
          if (p.teacher.id == t.id) {
            prepaid =
                p.isMonthPrepaidInFull(currentMonth) ||
                p.remainingAdvanceCreditForMonth(currentMonth) >= rate;
            break;
          }
        }
      }
      return (
        teacher: t,
        defaultRate: rate,
        isExternal: isExt,
        isPrepaidMonth: prepaid,
      );
    }

    var teacherInfo = resolveTeacherInfo(selectedInstrument);

    AttendanceStatus selectedStatus = AttendanceStatus.vista;
    bool countsAsTaken = selectedStatus.defaultCountsAsTaken;
    final topicController = TextEditingController();
    final homeworkController = TextEditingController();
    final teacherRateController = TextEditingController(
      text: teacherInfo.defaultRate.round().toString(),
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppTheme.modalityBackground(
                            student.modality,
                          ),
                          child: Icon(
                            AppTheme.instrumentIcon(student.instrument),
                            color: AppTheme.modalityColor(student.modality),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Registrar Clase • ${student.fullName}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${student.instrument} • ${cycle.title} '
                                '(Vistas: ${cycle.classesTaken}/${cycle.totalClasses} • Faltan: ${cycle.classesRemaining})',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (studentInstruments.length > 1) ...[
                      const Text(
                        'Instrumento visto en esta clase:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children:
                            studentInstruments.map((inst) {
                              return ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  inst,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                selected: selectedInstrument == inst,
                                onSelected: (_) {
                                  setModalState(() {
                                    selectedInstrument = inst;
                                    teacherInfo = resolveTeacherInfo(inst);
                                    if (teacherInfo.isExternal) {
                                      teacherRateController.text =
                                          (selectedStatus.defaultPaysTeacher
                                                  ? teacherInfo.defaultRate
                                                  : 0)
                                              .round()
                                              .toString();
                                    }
                                  });
                                },
                              );
                            }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const Text(
                      'Estado de asistencia de la clase',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          AttendanceStatus.values.map((status) {
                            final isSelected = selectedStatus == status;
                            return ChoiceChip(
                              label: Text(status.label),
                              selected: isSelected,
                              onSelected: (_) {
                                setModalState(() {
                                  selectedStatus = status;
                                  countsAsTaken = status.defaultCountsAsTaken;
                                  if (teacherInfo.isExternal) {
                                    teacherRateController.text =
                                        (status.defaultPaysTeacher
                                                ? teacherInfo.defaultRate
                                                : 0)
                                            .round()
                                            .toString();
                                  }
                                });
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color:
                            countsAsTaken
                                ? const Color(0xFFE8EAF6)
                                : const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SwitchListTile(
                        dense: true,
                        title: Text(
                          countsAsTaken
                              ? 'Sí descuenta 1 clase del paquete/mes'
                              : 'No descuenta clase (queda pendiente por reprogramar)',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: Text(
                          countsAsTaken
                              ? 'Pasará a ${cycle.classesTaken + 1} de ${cycle.totalClasses} clases vistas'
                              : 'Se mantiene en ${cycle.classesTaken} de ${cycle.totalClasses} clases vistas',
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: countsAsTaken,
                        onChanged: (val) {
                          setModalState(() {
                            countsAsTaken = val;
                          });
                        },
                      ),
                    ),
                    if (teacherInfo.isExternal && teacherInfo.teacher != null) ...[
                      const SizedBox(height: 12),
                      if (teacherInfo.isPrepaidMonth)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_rounded,
                                size: 17,
                                color: AppTheme.successColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${teacherInfo.teacher!.name} ya tiene este mes pagado por adelantado. Esta clase quedará cubierta automáticamente.',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.successColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      TextField(
                        controller: teacherRateController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText:
                              'Pago a ${teacherInfo.teacher!.name} por esta clase (COP)',
                          prefixText: r'$ ',
                          helperText:
                              teacherInfo.isPrepaidMonth
                                  ? 'Se descontará del pago adelantado del mes'
                                  : 'Se acumulará en la liquidación del profesor si es mayor a \$0',
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextField(
                      controller: topicController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText:
                            'Bitácora: ¿Qué vimos hoy en clase? (Canción, escala, técnica)',
                        hintText:
                            'Ej. Escala de Sol Mayor, acordes de canción X...',
                        prefixIcon: Icon(Icons.menu_book_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: homeworkController,
                      decoration: const InputDecoration(
                        labelText: 'Tarea / Ejercicio para practicar en casa',
                        hintText:
                            'Ej. Practicar cambio de acordes con metrónomo a 80 BPM',
                        prefixIcon: Icon(Icons.assignment_turned_in_outlined),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Guardar Registro de Clase'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          final rate =
                              teacherInfo.isExternal
                                  ? (double.tryParse(
                                        teacherRateController.text.trim(),
                                      ) ??
                                      0.0)
                                  : 0.0;
                          await viewModel.recordClassSession(
                            cycleId: cycle.id,
                            studentId: student.id,
                            teacherId:
                                teacherInfo.teacher?.id ?? student.teacherId,
                            status: selectedStatus,
                            countsAsTakenOverride: countsAsTaken,
                            topicNotes: topicController.text,
                            homework: homeworkController.text,
                            teacherRateOverride: rate,
                            instrument: selectedInstrument,
                          );
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Clase registrada para ${student.fullName}',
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

  // ---------------------------------------------------------------------------
  // 2. MODAL: REGISTRAR ABONO PARCIAL O PAGO TOTAL (COP)
  // ---------------------------------------------------------------------------
  static Future<void> showRecordPaymentModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
  }) async {
    final cycle = student.activeCycle;
    if (cycle == null) {
      await showNewCycleModal(
        context,
        viewModel: viewModel,
        student: student,
      );
      return;
    }

    final initialSuggested =
        cycle.balanceDue > 0 ? cycle.balanceDue.round() : cycle.totalPrice.round();
    final amountController = TextEditingController(
      text: initialSuggested.toString(),
    );
    final notesController = TextEditingController();
    String selectedMethod = PaymentTransaction.colombianMethods.first;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Registrar Pago o Abono • ${student.fullName}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F5FA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _SummaryColumn(
                            label: 'Valor Ciclo',
                            value: CopFormatter.format(cycle.totalPrice),
                          ),
                          _SummaryColumn(
                            label: 'Abonado',
                            value: CopFormatter.format(cycle.amountPaid),
                            valueColor: AppTheme.successColor,
                          ),
                          _SummaryColumn(
                            label: 'Falta por pagar',
                            value: CopFormatter.format(cycle.balanceDue),
                            valueColor:
                                cycle.balanceDue > 0
                                    ? AppTheme.dangerColor
                                    : AppTheme.successColor,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (cycle.balanceDue > 0) ...[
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
                                setModalState(() {
                                  amountController.text =
                                      (cycle.balanceDue / 2).round().toString();
                                  notesController.text = 'Abono parcial (50%)';
                                });
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Valor del abono o pago (COP)',
                        prefixText: r'$ ',
                        prefixIcon: Icon(Icons.attach_money_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Medio de pago',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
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
                                setModalState(() {
                                  selectedMethod = method;
                                });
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
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.savings_outlined),
                        label: const Text('Registrar Pago / Abono'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.successColor,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          final amount =
                              double.tryParse(amountController.text.trim()) ??
                              0;
                          if (amount <= 0) return;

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
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 3. MODAL: ENVIAR RECORDATORIO O RESUMEN POR WHATSAPP
  // ---------------------------------------------------------------------------
  static Future<void> showWhatsAppModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
    ClassSession? latestSession,
  }) async {
    WhatsAppTemplateType selectedTemplate =
        student.balanceDue > 0
            ? WhatsAppTemplateType.paymentReminder
            : (student.classesRemaining == 0
                ? WhatsAppTemplateType.cycleRenewalNotice
                : WhatsAppTemplateType.classProgressSummary);

    final hasStudentPhone = student.phone.trim().isNotEmpty;
    final hasGuardianPhone = student.guardianPhone.trim().isNotEmpty;
    String targetPhone =
        hasGuardianPhone ? student.guardianPhone.trim() : student.phone.trim();

    String generateText(WhatsAppTemplateType type) {
      return switch (type) {
        WhatsAppTemplateType.paymentReminder =>
          WhatsAppTemplateService.buildPaymentReminderMessage(
            student: student,
            settings: viewModel.settings,
          ),
        WhatsAppTemplateType.classProgressSummary =>
          WhatsAppTemplateService.buildClassSummaryMessage(
            student: student,
            settings: viewModel.settings,
            latestSession: latestSession,
          ),
        WhatsAppTemplateType.cycleRenewalNotice =>
          WhatsAppTemplateService.buildCycleRenewalMessage(
            student: student,
            settings: viewModel.settings,
          ),
      };
    }

    final messageController = TextEditingController(
      text: generateText(selectedTemplate),
    );
    final phoneController = TextEditingController(text: targetPhone);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: Color(0xFFE6F7ED),
                          child: Icon(
                            Icons.chat_rounded,
                            color: AppTheme.whatsappColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'WhatsApp para ${student.fullName}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Prefijo automático +${viewModel.settings.countryCode} (Colombia)',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Elige la plantilla del mensaje:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Recordatorio de Pago / Saldo'),
                          selected:
                              selectedTemplate ==
                              WhatsAppTemplateType.paymentReminder,
                          onSelected: (_) {
                            setModalState(() {
                              selectedTemplate =
                                  WhatsAppTemplateType.paymentReminder;
                              messageController.text = generateText(
                                selectedTemplate,
                              );
                            });
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Resumen de Clases y Tarea'),
                          selected:
                              selectedTemplate ==
                              WhatsAppTemplateType.classProgressSummary,
                          onSelected: (_) {
                            setModalState(() {
                              selectedTemplate =
                                  WhatsAppTemplateType.classProgressSummary;
                              messageController.text = generateText(
                                selectedTemplate,
                              );
                            });
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Renovación de Paquete'),
                          selected:
                              selectedTemplate ==
                              WhatsAppTemplateType.cycleRenewalNotice,
                          onSelected: (_) {
                            setModalState(() {
                              selectedTemplate =
                                  WhatsAppTemplateType.cycleRenewalNotice;
                              messageController.text = generateText(
                                selectedTemplate,
                              );
                            });
                          },
                        ),
                      ],
                    ),
                    if (hasStudentPhone && hasGuardianPhone) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          ActionChip(
                            label: Text('Alumno (${student.phone})'),
                            onPressed: () {
                              setModalState(() {
                                phoneController.text = student.phone;
                              });
                            },
                          ),
                          ActionChip(
                            label: Text(
                              'Acudiente: ${student.guardianName} (${student.guardianPhone})',
                            ),
                            onPressed: () {
                              setModalState(() {
                                phoneController.text = student.guardianPhone;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Celular destino',
                        prefixText: '+${viewModel.settings.countryCode} ',
                        prefixIcon: const Icon(Icons.phone_android_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: messageController,
                      maxLines: 7,
                      decoration: const InputDecoration(
                        labelText:
                            'Mensaje listo para enviar (puedes editarlo)',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copiar'),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: messageController.text),
                            );
                            if (sheetContext.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Mensaje copiado al portapapeles',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            icon: const Icon(Icons.send_rounded),
                            label: const Text('Abrir en WhatsApp'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.whatsappColor,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: () async {
                              final launched =
                                  await WhatsAppTemplateService.openWhatsApp(
                                    rawPhone: phoneController.text,
                                    message: messageController.text,
                                    countryCode: viewModel.settings.countryCode,
                                  );
                              if (!launched && sheetContext.mounted) {
                                await Clipboard.setData(
                                  ClipboardData(text: messageController.text),
                                );
                                if (sheetContext.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'No se pudo abrir WhatsApp directamente. El mensaje fue copiado al portapapeles.',
                                      ),
                                    ),
                                  );
                                }
                              } else if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            },
                          ),
                        ),
                      ],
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

  // ---------------------------------------------------------------------------
  // 4. MODAL: RENOVAR MENSUALIDAD / PAQUETE O AGREGAR CLASE SUELTA
  // ---------------------------------------------------------------------------
  static Future<void> showNewCycleModal(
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

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Nuevo Ciclo / Clase • ${student.fullName}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Inicia una nueva mensualidad, paquete de clases o una clase suelta conservando el historial anterior.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<BillingType>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: BillingType.pack,
                          icon: Icon(Icons.calendar_month_rounded, size: 18),
                          label: Text('Mensualidad / Paquete'),
                        ),
                        ButtonSegment(
                          value: BillingType.single,
                          icon: Icon(Icons.looks_one_rounded, size: 18),
                          label: Text('Clase Suelta'),
                        ),
                      ],
                      selected: {billingType},
                      onSelectionChanged: (val) {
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
                                'Mensualidad (${student.defaultPackSize} clases)';
                            priceController.text =
                                student.defaultPrice.round().toString();
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 12),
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
                    const SizedBox(height: 8),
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
                          Chip(
                            backgroundColor: const Color(0xFFE8EAF6),
                            label: Text(
                              '${student.scholarshipBadgeLabel} aplicada',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                    SwitchListTile(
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
                              labelText: 'Abono / Pago hoy (COP)',
                              prefixText: r'$ ',
                              helperText:
                                  'Pon 0 si aún queda pendiente de pago',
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
                                setModalState(() {
                                  selectedMethod = m;
                                });
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.autorenew_rounded),
                        label: const Text('Iniciar Ciclo'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          final totalClasses =
                              billingType == BillingType.single
                                  ? 1
                                  : (int.tryParse(
                                        classesController.text.trim(),
                                      ) ??
                                      4);
                          final totalPrice =
                              double.tryParse(priceController.text.trim()) ??
                              0.0;
                          final initialPayment =
                              double.tryParse(
                                initialPaymentController.text.trim(),
                              ) ??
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
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 5. MODAL: CREAR O EDITAR ESTUDIANTE
  // ---------------------------------------------------------------------------
  static Future<void> showStudentFormModal(
    BuildContext context, {
    required AppViewModel viewModel,
    Student? existingStudent,
  }) async {
    final isEditing = existingStudent != null;
    final nameController = TextEditingController(
      text: existingStudent?.fullName ?? '',
    );
    final phoneController = TextEditingController(
      text: existingStudent?.phone ?? '',
    );
    final guardianNameController = TextEditingController(
      text: existingStudent?.guardianName ?? '',
    );
    final guardianPhoneController = TextEditingController(
      text: existingStudent?.guardianPhone ?? '',
    );
    final instrumentController = TextEditingController(
      text: existingStudent?.instrument ?? 'Guitarra',
    );
    final packSizeController = TextEditingController(
      text:
          (existingStudent?.defaultPackSize ??
                  viewModel.settings.defaultMonthlyClasses)
              .toString(),
    );
    final priceController = TextEditingController(
      text: (existingStudent?.defaultPrice ?? 160000).round().toString(),
    );
    final customTeacherRateController = TextEditingController(
      text:
          existingStudent?.customTeacherRate != null
              ? existingStudent!.customTeacherRate!.round().toString()
              : '',
    );
    final notesController = TextEditingController(
      text: existingStudent?.generalNotes ?? '',
    );

    // Solo para creación inicial
    final initialPaymentController = TextEditingController(text: '0');
    String initialPaymentMethod = PaymentTransaction.colombianMethods.first;
    bool addInitialSchedule = true;
    final selectedDaysOfWeek = <int>{DateTime.now().weekday};
    final selectedExistingScheduleIds = <int>{};
    final scheduleTimeController = TextEditingController(text: '16:00');
    final scheduleRoomController = TextEditingController(
      text:
          viewModel.rooms.isNotEmpty
              ? viewModel.rooms.first.name
              : 'Salón 1',
    );
    int? selectedScheduleRoomId =
        viewModel.rooms.isNotEmpty ? viewModel.rooms.first.id : null;

    // Multi-instrumento y becas
    final selectedInstruments = <String>{
      if (existingStudent != null)
        ...existingStudent.instrumentList
      else
        'Guitarra',
    };
    final customInstrumentController = TextEditingController();
    final teacherByInstrument = <String, int>{
      if (existingStudent != null)
        for (final si in existingStudent.enrolledInstruments)
          si.instrument: si.teacherId,
    };

    bool isScholarship = existingStudent?.isScholarship ?? false;
    final scholarshipPercentController = TextEditingController(
      text:
          existingStudent != null && existingStudent.isScholarship
              ? existingStudent.scholarshipPercent.round().toString()
              : '100',
    );
    final scholarshipReasonController = TextEditingController(
      text: existingStudent?.scholarshipReason ?? '',
    );

    Modality selectedModality =
        existingStudent?.modality ??
        (viewModel.modalityFilter ?? Modality.academia);
    BillingType selectedBillingType =
        existingStudent?.defaultBillingType ?? BillingType.pack;
    int selectedTeacherId =
        existingStudent?.teacherId ??
        (viewModel.teachers.isNotEmpty ? viewModel.teachers.first.id : 1);
    bool updateActiveCycleOnEdit = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final selectedTeacher = viewModel.findTeacherById(
              selectedTeacherId,
            );
            final isExternalTeacher =
                selectedTeacher != null && !selectedTeacher.isOwner;

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isEditing ? 'Editar Estudiante' : 'Nuevo Estudiante',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<Modality>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: Modality.academia,
                          icon: Icon(Icons.school_rounded, size: 18),
                          label: Text('Mi Academia'),
                        ),
                        ButtonSegment(
                          value: Modality.particular,
                          icon: Icon(Icons.person_pin_circle_rounded, size: 18),
                          label: Text('Clase Particular'),
                        ),
                      ],
                      selected: {selectedModality},
                      onSelectionChanged: (val) {
                        setModalState(() {
                          selectedModality = val.first;
                          if (selectedModality == Modality.particular) {
                            final owner = viewModel.teachers.where(
                              (t) => t.isOwner,
                            );
                            if (owner.isNotEmpty) {
                              selectedTeacherId = owner.first.id;
                            }
                            scheduleRoomController.text = 'Domicilio / Virtual';
                          } else {
                            scheduleRoomController.text = 'Salón 1';
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nombre completo del estudiante *',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Celular Estudiante',
                              hintText: '3001234567',
                              prefixIcon: Icon(Icons.phone_iphone_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: guardianPhoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Celular Acudiente',
                              hintText: 'Opcional',
                              prefixIcon: Icon(Icons.family_restroom_rounded),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: guardianNameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText:
                            'Nombre del Acudiente / Padre (si es menor de edad)',
                        hintText: 'Ej. Marcela Gómez (Mamá)',
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Instrumentos / Áreas musicales (puedes elegir varios)',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          {
                            ...MusicInstruments.common,
                            ...selectedInstruments,
                          }.map((inst) {
                            final isSelected = selectedInstruments.contains(
                              inst,
                            );
                            return FilterChip(
                              label: Text(
                                inst,
                                style: const TextStyle(fontSize: 12.5),
                              ),
                              selected: isSelected,
                              onSelected: (checked) {
                                setModalState(() {
                                  if (checked) {
                                    selectedInstruments.add(inst);
                                    teacherByInstrument.putIfAbsent(
                                      inst,
                                      () => selectedTeacherId,
                                    );
                                  } else if (selectedInstruments.length > 1) {
                                    selectedInstruments.remove(inst);
                                  }
                                  instrumentController.text =
                                      selectedInstruments.join(' + ');
                                });
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: customInstrumentController,
                            decoration: const InputDecoration(
                              labelText: 'Agregar otro instrumento (opcional)',
                              hintText: 'Ej. Chelo, Flauta Traversa',
                              prefixIcon: Icon(Icons.music_note_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: () {
                            final extra = customInstrumentController.text.trim();
                            if (extra.isEmpty) return;
                            setModalState(() {
                              selectedInstruments.add(extra);
                              teacherByInstrument.putIfAbsent(
                                extra,
                                () => selectedTeacherId,
                              );
                              instrumentController.text = selectedInstruments
                                  .join(' + ');
                              customInstrumentController.clear();
                            });
                          },
                          child: const Text('Añadir'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: selectedTeacherId,
                      decoration: InputDecoration(
                        labelText:
                            selectedInstruments.length > 1
                                ? 'Profesor principal asignado'
                                : 'Profesor asignado',
                        prefixIcon: const Icon(Icons.badge_outlined),
                      ),
                      items:
                          viewModel.teachers.map((t) {
                            final suffix =
                                t.isOwner
                                    ? ' (Tú)'
                                    : ' (${CopFormatter.format(t.defaultRatePerClass)}/clase)';
                            return DropdownMenuItem<int>(
                              value: t.id,
                              child: Text(
                                '${t.name}$suffix',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedTeacherId = val;
                          });
                        }
                      },
                    ),
                    if (selectedInstruments.length > 1 &&
                        viewModel.teachers.length > 1) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Profesor por cada instrumento:',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...selectedInstruments.map((inst) {
                        final assignedId =
                            teacherByInstrument[inst] ?? selectedTeacherId;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: DropdownButtonFormField<int>(
                            isExpanded: true,
                            initialValue: assignedId,
                            decoration: InputDecoration(
                              labelText: inst,
                              isDense: true,
                            ),
                            items:
                                viewModel.teachers.map((t) {
                                  return DropdownMenuItem<int>(
                                    value: t.id,
                                    child: Text(
                                      t.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() {
                                  teacherByInstrument[inst] = val;
                                });
                              }
                            },
                          ),
                        );
                      }),
                    ],
                    if (isExternalTeacher) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: customTeacherRateController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText:
                              'Tarifa especial para ${selectedTeacher.name} con este alumno (opcional)',
                          prefixText: r'$ ',
                          helperText:
                              'Si lo dejas vacío se usará su tarifa base: ${CopFormatter.format(selectedTeacher.defaultRatePerClass)} por clase dictada',
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      'Modalidad de Cobro y Precio (COP)',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<BillingType>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: BillingType.pack,
                          label: Text('Mensualidad / Paquete'),
                        ),
                        ButtonSegment(
                          value: BillingType.single,
                          label: Text('Clase Suelta'),
                        ),
                      ],
                      selected: {selectedBillingType},
                      onSelectionChanged: (val) {
                        setModalState(() {
                          selectedBillingType = val.first;
                          if (selectedBillingType == BillingType.single) {
                            packSizeController.text = '1';
                          } else if (packSizeController.text == '1') {
                            packSizeController.text = '4';
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (selectedBillingType == BillingType.pack) ...[
                          Expanded(
                            child: TextField(
                              controller: packSizeController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Clases / mes',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: priceController,
                            onChanged: (_) => setModalState(() {}),
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: InputDecoration(
                              labelText:
                                  selectedBillingType == BillingType.single
                                      ? 'Precio Clase Suelta (COP)'
                                      : 'Precio Base Mensualidad (COP)',
                              prefixText: r'$ ',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Material(
                      color:
                          isScholarship
                              ? const Color(0xFFE8EAF6)
                              : const Color(0xFFF6F7FB),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFE2E6F3)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Estudiante con Beca (rendimiento, económica, etc.)',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            value: isScholarship,
                            onChanged: (val) {
                              setModalState(() {
                                isScholarship = val;
                                if (val &&
                                    scholarshipPercentController.text
                                        .trim()
                                        .isEmpty) {
                                  scholarshipPercentController.text = '100';
                                }
                              });
                            },
                          ),
                          if (isScholarship) ...[
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children:
                                  const ['100', '75', '50', '25'].map((pct) {
                                    return ChoiceChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        '$pct%',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      selected:
                                          scholarshipPercentController.text
                                              .trim() ==
                                          pct,
                                      onSelected: (_) {
                                        setModalState(() {
                                          scholarshipPercentController.text =
                                              pct;
                                        });
                                      },
                                    );
                                  }).toList(),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: scholarshipPercentController,
                                    onChanged: (_) => setModalState(() {}),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: '% Beca',
                                      suffixText: '%',
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    () {
                                      final base =
                                          double.tryParse(
                                            priceController.text.trim(),
                                          ) ??
                                          0.0;
                                      final pct =
                                          (double.tryParse(
                                                    scholarshipPercentController
                                                        .text
                                                        .trim(),
                                                  ) ??
                                                  0.0)
                                              .clamp(0.0, 100.0);
                                      final net =
                                          (base * (1.0 - pct / 100.0))
                                              .roundToDouble();
                                      return 'Neto a pagar: ${CopFormatter.format(net)}';
                                    }(),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children:
                                  ScholarshipReasons.common.map((r) {
                                    return ActionChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        r,
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                      onPressed: () {
                                        setModalState(() {
                                          scholarshipReasonController.text = r;
                                        });
                                      },
                                    );
                                  }).toList(),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: scholarshipReasonController,
                              decoration: const InputDecoration(
                                labelText: 'Motivo de la beca (opcional)',
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                        ],
                      ),
                    ),
                    ),
                    if (!isEditing) ...[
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
                                labelText: '¿Cuánto abonó o pagó hoy? (COP)',
                                prefixText: r'$ ',
                                helperText:
                                    'Escribe 0 si aún no ha pagado o el valor del abono',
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
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children:
                            PaymentTransaction.colombianMethods.map((m) {
                              return ChoiceChip(
                                label: Text(
                                  m,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                selected: initialPaymentMethod == m,
                                onSelected: (_) {
                                  setModalState(() {
                                    initialPaymentMethod = m;
                                  });
                                },
                              );
                            }).toList(),
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Asignar horario fijo semanal en la agenda',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        value: addInitialSchedule,
                        onChanged: (val) {
                          setModalState(() {
                            addInitialSchedule = val;
                          });
                        },
                      ),
                      if (addInitialSchedule)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6F7FB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE2E6F3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (viewModel.classSchedules.isNotEmpty) ...[
                                const Text(
                                  'Unir a horarios grupales existentes (opcional):',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children:
                                      viewModel.classSchedules.map((sched) {
                                        final picked =
                                            selectedExistingScheduleIds
                                                .contains(sched.id);
                                        return FilterChip(
                                          visualDensity: VisualDensity.compact,
                                          label: Text(
                                            '${sched.shortDayLabel} ${sched.startTime} • ${sched.roomName}',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                            ),
                                          ),
                                          selected: picked,
                                          onSelected: (v) {
                                            setModalState(() {
                                              if (v) {
                                                selectedExistingScheduleIds.add(
                                                  sched.id,
                                                );
                                              } else {
                                                selectedExistingScheduleIds
                                                    .remove(sched.id);
                                              }
                                            });
                                          },
                                        );
                                      }).toList(),
                                ),
                                const Divider(height: 16),
                              ],
                              const Text(
                                'Días de la semana (puedes elegir varios):',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    ScheduleSlot.dayNames.entries.map((entry) {
                                      final selected = selectedDaysOfWeek
                                          .contains(entry.key);
                                      return FilterChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          entry.value,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        selected: selected,
                                        onSelected: (v) {
                                          setModalState(() {
                                            if (v) {
                                              selectedDaysOfWeek.add(entry.key);
                                            } else {
                                              selectedDaysOfWeek.remove(
                                                entry.key,
                                              );
                                            }
                                          });
                                        },
                                      );
                                    }).toList(),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Salón / Sede:',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    viewModel.rooms.map((r) {
                                      final picked =
                                          selectedScheduleRoomId == r.id ||
                                          scheduleRoomController.text.trim() ==
                                              r.name;
                                      return ChoiceChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          r.name,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                          ),
                                        ),
                                        selected: picked,
                                        onSelected: (_) {
                                          setModalState(() {
                                            selectedScheduleRoomId = r.id;
                                            scheduleRoomController.text =
                                                r.name;
                                          });
                                        },
                                      );
                                    }).toList(),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Hora de inicio y Lugar:',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    const [
                                      '09:00',
                                      '10:00',
                                      '15:00',
                                      '16:00',
                                      '17:00',
                                      '18:00',
                                    ].map((h) {
                                      return ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          h,
                                          style: const TextStyle(fontSize: 11.5),
                                        ),
                                        onPressed: () {
                                          setModalState(() {
                                            scheduleTimeController.text = h;
                                          });
                                        },
                                      );
                                    }).toList(),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: scheduleTimeController,
                                      decoration: InputDecoration(
                                        labelText: 'Hora (HH:MM)',
                                        hintText: '16:00',
                                        suffixIcon: IconButton(
                                          tooltip: 'Elegir en reloj',
                                          icon: const Icon(
                                            Icons.access_time_rounded,
                                            size: 20,
                                          ),
                                          onPressed: () async {
                                            final picked = await showTimePicker(
                                              context: context,
                                              initialTime: const TimeOfDay(
                                                hour: 16,
                                                minute: 0,
                                              ),
                                            );
                                            if (picked != null) {
                                              final hh = picked.hour
                                                  .toString()
                                                  .padLeft(2, '0');
                                              final mm = picked.minute
                                                  .toString()
                                                  .padLeft(2, '0');
                                              setModalState(() {
                                                scheduleTimeController.text =
                                                    '$hh:$mm';
                                              });
                                            }
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: scheduleRoomController,
                                      decoration: const InputDecoration(
                                        labelText: 'Salón / Lugar',
                                        hintText: 'Salón 1',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ] else ...[
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Actualizar también el precio y total de clases del ciclo actual',
                          style: TextStyle(fontSize: 13),
                        ),
                        value: updateActiveCycleOnEdit,
                        onChanged: (val) {
                          setModalState(() {
                            updateActiveCycleOnEdit = val ?? true;
                          });
                        },
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText:
                            'Bitácora general (Repertorio actual, nivel, objetivos)',
                        prefixIcon: Icon(Icons.library_music_outlined),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.save_outlined),
                        label: Text(
                          isEditing
                              ? 'Guardar Cambios'
                              : 'Crear Estudiante e Iniciar Ciclo',
                        ),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          final fullName = nameController.text.trim();
                          if (fullName.isEmpty) return;

                          final packSize =
                              selectedBillingType == BillingType.single
                                  ? 1
                                  : (int.tryParse(
                                        packSizeController.text.trim(),
                                      ) ??
                                      4);
                          final price =
                              double.tryParse(priceController.text.trim()) ??
                              0.0;
                          final customRate =
                              customTeacherRateController.text.trim().isNotEmpty
                                  ? double.tryParse(
                                    customTeacherRateController.text.trim(),
                                  )
                                  : null;

                          final resolvedInstruments =
                              selectedInstruments
                                  .map(
                                    (inst) => (
                                      instrument: inst,
                                      teacherId:
                                          teacherByInstrument[inst] ??
                                          selectedTeacherId,
                                      customTeacherRate: customRate,
                                    ),
                                  )
                                  .toList();
                          final summaryInst = selectedInstruments.join(' + ');
                          final pct =
                              isScholarship
                                  ? (double.tryParse(
                                            scholarshipPercentController.text
                                                .trim(),
                                          ) ??
                                          100.0)
                                      .clamp(0.0, 100.0)
                                  : 0.0;

                          if (isEditing) {
                            await viewModel.updateStudent(
                              studentId: existingStudent.id,
                              fullName: fullName,
                              phone: phoneController.text,
                              guardianName: guardianNameController.text,
                              guardianPhone: guardianPhoneController.text,
                              modality: selectedModality,
                              instrument: summaryInst,
                              teacherId: selectedTeacherId,
                              defaultBillingType: selectedBillingType,
                              defaultPackSize: packSize,
                              defaultPrice: price,
                              customTeacherRate: customRate,
                              generalNotes: notesController.text,
                              updateCurrentCycleTotals: updateActiveCycleOnEdit,
                              instruments: resolvedInstruments,
                              isScholarship: isScholarship,
                              scholarshipPercent: pct,
                              scholarshipReason:
                                  scholarshipReasonController.text,
                            );
                          } else {
                            final initialPaid =
                                double.tryParse(
                                  initialPaymentController.text.trim(),
                                ) ??
                                0.0;
                            final multiSchedules =
                                addInitialSchedule &&
                                        selectedDaysOfWeek.isNotEmpty
                                    ? selectedDaysOfWeek
                                        .map(
                                          (day) => (
                                            dayOfWeek: day,
                                            startTime:
                                                scheduleTimeController.text
                                                        .trim()
                                                        .isNotEmpty
                                                    ? scheduleTimeController
                                                        .text
                                                        .trim()
                                                    : '16:00',
                                            durationMinutes: 60,
                                            roomId: selectedScheduleRoomId,
                                            roomName:
                                                scheduleRoomController.text
                                                        .trim()
                                                        .isNotEmpty
                                                    ? scheduleRoomController
                                                        .text
                                                        .trim()
                                                    : 'Salón 1',
                                            instrument: summaryInst,
                                          ),
                                        )
                                        .toList()
                                    : null;
                            await viewModel.createStudent(
                              fullName: fullName,
                              phone: phoneController.text,
                              guardianName: guardianNameController.text,
                              guardianPhone: guardianPhoneController.text,
                              modality: selectedModality,
                              instrument: summaryInst,
                              teacherId: selectedTeacherId,
                              billingType: selectedBillingType,
                              packSize: packSize,
                              price: price,
                              customTeacherRate: customRate,
                              generalNotes: notesController.text,
                              initialCycleTitle:
                                  selectedBillingType == BillingType.single
                                      ? 'Clase Suelta'
                                      : 'Mensualidad ($packSize clases)',
                              initialPaymentAmount: initialPaid,
                              initialPaymentMethod: initialPaymentMethod,
                              instruments: resolvedInstruments,
                              isScholarship: isScholarship,
                              scholarshipPercent: pct,
                              scholarshipReason:
                                  scholarshipReasonController.text,
                              existingScheduleIds:
                                  addInitialSchedule
                                      ? selectedExistingScheduleIds.toList()
                                      : null,
                              multipleSchedules: multiSchedules,
                            );
                          }

                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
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

  // ---------------------------------------------------------------------------
  // 6. MODAL: PERSONALIZAR ACADEMIA Y PERFIL (PARA TI Y TUS AMIGOS)
  // ---------------------------------------------------------------------------
  static Future<void> showAcademySettingsModal(
    BuildContext context, {
    required AppViewModel viewModel,
  }) async {
    final current = viewModel.settings;
    final academyNameController = TextEditingController(
      text: current.academyName,
    );
    final ownerNameController = TextEditingController(
      text: current.ownerTeacherName,
    );
    final ownerPhoneController = TextEditingController(
      text: current.ownerPhone,
    );
    final countryCodeController = TextEditingController(
      text: current.countryCode,
    );
    final paymentInstructionsController = TextEditingController(
      text: current.paymentInstructions,
    );
    final defaultClassesController = TextEditingController(
      text: current.defaultMonthlyClasses.toString(),
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Personalizar Academia y Perfil',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Configura el nombre de tu academia, tu nombre como profesor titular y tus cuentas de pago en Colombia (COP) para los mensajes de WhatsApp.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: academyNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de tu Academia Musical',
                    hintText: 'Ej. Academia Musical Armonía',
                    prefixIcon: Icon(Icons.school_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ownerNameController,
                  decoration: const InputDecoration(
                    labelText: 'Tu Nombre (Profesor Director / Independiente)',
                    hintText: 'Ej. Profe Jose',
                    prefixIcon: Icon(Icons.person_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: ownerPhoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Tu Celular / WhatsApp',
                          prefixIcon: Icon(Icons.phone_android_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: countryCodeController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prefijo País',
                          prefixText: '+',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: paymentInstructionsController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText:
                        'Cuentas de pago para recordatorios de WhatsApp',
                    hintText:
                        'Ej. Nequi / Daviplata: 300 123 4567 • Bancolombia Ahorros: 123-456789-00',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: defaultClassesController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Clases por defecto en cada mensualidad',
                    prefixIcon: Icon(Icons.event_repeat_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Guardar Personalización'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () async {
                      final updated = current.copyWith(
                        academyName:
                            academyNameController.text.trim().isNotEmpty
                                ? academyNameController.text.trim()
                                : 'Mi Academia Musical',
                        ownerTeacherName:
                            ownerNameController.text.trim().isNotEmpty
                                ? ownerNameController.text.trim()
                                : 'Profe Principal',
                        ownerPhone: ownerPhoneController.text.trim(),
                        countryCode:
                            countryCodeController.text.trim().isNotEmpty
                                ? countryCodeController.text.trim()
                                : '57',
                        paymentInstructions:
                            paymentInstructionsController.text.trim(),
                        defaultMonthlyClasses:
                            int.tryParse(
                              defaultClassesController.text.trim(),
                            ) ??
                            4,
                      );
                      await viewModel.updateSettings(updated);
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.meeting_room_outlined, size: 17),
                        label: const Text('Salones'),
                        onPressed: () {
                          ScheduleModals.showRoomsManagerModal(
                            context,
                            viewModel: viewModel,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_month_outlined, size: 17),
                        label: const Text('Mes de inicio'),
                        onPressed: () {
                          MonthPlanningModal.showMonthPlanningModal(
                            context,
                            viewModel: viewModel,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 7. MODAL: AGENDAR HORARIO SEMANAL (CON SELECTOR VISUAL SIN DESBORDAMIENTO)
  // ---------------------------------------------------------------------------
  static Future<void> showAddScheduleModal(
    BuildContext context, {
    required AppViewModel viewModel,
    Student? preselectedStudent,
    int? initialDayOfWeek,
  }) async {
    final students = viewModel.students;
    if (students.isEmpty && preselectedStudent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Primero crea un estudiante para poder asignarle un horario semanal.',
          ),
        ),
      );
      await showStudentFormModal(context, viewModel: viewModel);
      return;
    }

    int selectedStudentId =
        preselectedStudent?.id ?? students.first.id;
    int selectedDay = initialDayOfWeek ?? DateTime.now().weekday;
    final initialStudent =
        preselectedStudent ?? viewModel.findStudentById(selectedStudentId);
    final timeController = TextEditingController(text: '16:00');
    final roomController = TextEditingController(
      text:
          initialStudent?.modality == Modality.particular
              ? 'Domicilio / Virtual'
              : 'Salón 1',
    );

    const commonHours = [
      '09:00',
      '10:00',
      '11:00',
      '14:00',
      '15:00',
      '16:00',
      '17:00',
      '18:00',
      '19:00',
    ];
    final commonRooms =
        viewModel.rooms.isNotEmpty
            ? viewModel.rooms.map((r) => r.name).toList()
            : const ['Salón 1', 'Salón 2', 'Domicilio', 'Virtual'];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            preselectedStudent != null
                                ? 'Agendar Horario • ${preselectedStudent.fullName}'
                                : 'Agendar Horario Semanal',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cerrar',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(sheetContext).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (preselectedStudent == null) ...[
                      DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue: selectedStudentId,
                        decoration: const InputDecoration(
                          labelText: 'Estudiante',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        items:
                            students.map((s) {
                              return DropdownMenuItem<int>(
                                value: s.id,
                                child: Text(
                                  '${s.fullName} (${s.instrument})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            final st = viewModel.findStudentById(val);
                            setModalState(() {
                              selectedStudentId = val;
                              if (st != null) {
                                roomController.text =
                                    st.modality == Modality.particular
                                        ? 'Domicilio / Virtual'
                                        : 'Salón 1';
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                    ],
                    const Text(
                      'Día de la semana:',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          ScheduleSlot.dayNames.entries.map((entry) {
                            final isSelected = selectedDay == entry.key;
                            return ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                entry.value,
                                style: const TextStyle(fontSize: 12.5),
                              ),
                              selected: isSelected,
                              onSelected: (_) {
                                setModalState(() {
                                  selectedDay = entry.key;
                                });
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Hora de inicio (elige rápido o usa el reloj):',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          commonHours.map((h) {
                            final isSelected =
                                timeController.text.trim() == h;
                            return ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                h,
                                style: const TextStyle(fontSize: 12),
                              ),
                              selected: isSelected,
                              onSelected: (_) {
                                setModalState(() {
                                  timeController.text = h;
                                });
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: timeController,
                            decoration: const InputDecoration(
                              labelText: 'Hora (ej. 16:00)',
                              prefixIcon: Icon(Icons.schedule_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.access_time_rounded, size: 18),
                          label: const Text('Reloj'),
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: const TimeOfDay(
                                hour: 16,
                                minute: 0,
                              ),
                            );
                            if (picked != null) {
                              final hh = picked.hour.toString().padLeft(2, '0');
                              final mm = picked.minute
                                  .toString()
                                  .padLeft(2, '0');
                              setModalState(() {
                                timeController.text = '$hh:$mm';
                              });
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Salón o Lugar:',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          commonRooms.map((r) {
                            return ActionChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                r,
                                style: const TextStyle(fontSize: 12),
                              ),
                              onPressed: () {
                                setModalState(() {
                                  roomController.text = r;
                                });
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: roomController,
                      decoration: const InputDecoration(
                        labelText: 'Salón / Domicilio / Virtual',
                        prefixIcon: Icon(Icons.meeting_room_outlined),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.event_available_rounded),
                        label: const Text('Guardar Horario en la Agenda'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          final student =
                              preselectedStudent ??
                              viewModel.findStudentById(selectedStudentId);
                          if (student == null) return;
                          await viewModel.addScheduleSlot(
                            studentId: student.id,
                            teacherId: student.teacherId,
                            dayOfWeek: selectedDay,
                            startTime:
                                timeController.text.trim().isNotEmpty
                                    ? timeController.text.trim()
                                    : '16:00',
                            room:
                                roomController.text.trim().isNotEmpty
                                    ? roomController.text.trim()
                                    : 'Salón 1',
                          );
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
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

class _SummaryColumn extends StatelessWidget {
  const _SummaryColumn({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.bold,
            color: valueColor ?? Colors.black87,
          ),
        ),
      ],
    );
  }
}
