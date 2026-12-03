import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/whatsapp_template_service.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';

class WhatsAppModal {
  static Future<void> show(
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
    final targetPhone =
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

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final c = context.academyColors;
            return AppBottomSheet(
              title: 'WhatsApp • ${student.fullName}',
              subtitle:
                  'Prefijo automático +${viewModel.settings.countryCode} (Colombia)',
              icon: Icons.chat_rounded,
              iconColor: c.whatsapp,
              iconBackgroundColor: c.whatsappContainer,
              footer: Row(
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
                            content: Text('Mensaje copiado al portapapeles'),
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
                        backgroundColor: c.whatsapp,
                        foregroundColor: Colors.white,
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
                                  'No se pudo abrir WhatsApp. El mensaje fue copiado al portapapeles.',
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Plantilla del mensaje',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Recordatorio de Pago'),
                        selected:
                            selectedTemplate ==
                            WhatsAppTemplateType.paymentReminder,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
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
                        label: const Text('Resumen de Clases'),
                        selected:
                            selectedTemplate ==
                            WhatsAppTemplateType.classProgressSummary,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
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
                        label: const Text('Renovación'),
                        selected:
                            selectedTemplate ==
                            WhatsAppTemplateType.cycleRenewalNotice,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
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
                      runSpacing: 6,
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
                            'Acudiente (${student.guardianPhone})',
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
                  const SizedBox(height: 12),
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
                      labelText: 'Mensaje listo para enviar (editable)',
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
