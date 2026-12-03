import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/whatsapp_template_service.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/brand_icons.dart';

class WhatsAppModal {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
    ClassSession? latestSession,
    WhatsAppTemplateType? initialType,
    double? initialAmount,
    String? initialMethod,
    String? initialPaymentDate,
    String? initialNotes,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder:
          (_) => _WhatsAppSheet(
            viewModel: viewModel,
            student: student,
            latestSession: latestSession,
            initialType: initialType,
            initialAmount: initialAmount,
            initialMethod: initialMethod,
            initialPaymentDate: initialPaymentDate,
            initialNotes: initialNotes,
          ),
    );
  }
}

class _WhatsAppSheet extends StatefulWidget {
  const _WhatsAppSheet({
    required this.viewModel,
    required this.student,
    this.latestSession,
    this.initialType,
    this.initialAmount,
    this.initialMethod,
    this.initialPaymentDate,
    this.initialNotes,
  });

  final AppViewModel viewModel;
  final Student student;
  final ClassSession? latestSession;
  final WhatsAppTemplateType? initialType;
  final double? initialAmount;
  final String? initialMethod;
  final String? initialPaymentDate;
  final String? initialNotes;

  @override
  State<_WhatsAppSheet> createState() => _WhatsAppSheetState();
}

class _WhatsAppSheetState extends State<_WhatsAppSheet> {
  late WhatsAppTemplateType _selectedTemplate;
  late final TextEditingController _messageController;
  late final TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    _selectedTemplate =
        widget.initialType ??
        (widget.student.balanceDue > 0
            ? WhatsAppTemplateType.paymentReminder
            : (widget.student.classesRemaining == 0
                ? WhatsAppTemplateType.cycleRenewalNotice
                : WhatsAppTemplateType.classProgressSummary));
    final hasGuardian = widget.student.guardianPhone.trim().isNotEmpty;
    final targetPhone =
        hasGuardian
            ? widget.student.guardianPhone.trim()
            : widget.student.phone.trim();
    _messageController = TextEditingController(
      text: _generateText(_selectedTemplate),
    );
    _phoneController = TextEditingController(text: targetPhone);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _generateText(WhatsAppTemplateType type) {
    final student = widget.student;
    final settings = widget.viewModel.settings;
    return switch (type) {
      WhatsAppTemplateType.paymentReminder =>
        WhatsAppTemplateService.buildPaymentReminderMessage(
          student: student,
          settings: settings,
        ),
      WhatsAppTemplateType.classProgressSummary =>
        WhatsAppTemplateService.buildClassSummaryMessage(
          student: student,
          settings: settings,
          latestSession: widget.latestSession,
        ),
      WhatsAppTemplateType.cycleRenewalNotice =>
        WhatsAppTemplateService.buildCycleRenewalMessage(
          student: student,
          settings: settings,
        ),
      WhatsAppTemplateType.paymentReceipt =>
        WhatsAppTemplateService.buildPaymentReceiptMessage(
          student: student,
          settings: settings,
          amount: widget.initialAmount ?? student.amountPaid,
          method: widget.initialMethod ?? 'Nequi / Transferencia',
          paymentDate:
              widget.initialPaymentDate ??
              DateTime.now().toIso8601String().substring(0, 10),
          notes: widget.initialNotes ?? '',
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final student = widget.student;
    final hasStudentPhone = student.phone.trim().isNotEmpty;
    final hasGuardianPhone = student.guardianPhone.trim().isNotEmpty;

    return AppBottomSheet(
      title: 'WhatsApp • ${student.fullName}',
      subtitle:
          'Prefijo automático +${widget.viewModel.settings.countryCode} (Colombia)',
      icon: Icons.chat_rounded,
      iconColor: c.whatsapp,
      iconBackgroundColor: c.whatsappContainer,
      footer: Row(
        children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copiar'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(
                ClipboardData(text: _messageController.text),
              );
              if (mounted) {
                messenger.showSnackBar(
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
              icon: const WhatsAppBrandIcon(size: 18),
              label: const Text('Abrir en WhatsApp'),
              style: FilledButton.styleFrom(
                backgroundColor: c.whatsapp,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final nav = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);
                final launched = await WhatsAppTemplateService.openWhatsApp(
                  rawPhone: _phoneController.text,
                  message: _messageController.text,
                  countryCode: widget.viewModel.settings.countryCode,
                );
                if (!launched && mounted) {
                  await Clipboard.setData(
                    ClipboardData(text: _messageController.text),
                  );
                  if (mounted) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'No se pudo abrir WhatsApp. El mensaje fue copiado al portapapeles.',
                        ),
                      ),
                    );
                  }
                } else if (mounted) {
                  nav.pop();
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
                    _selectedTemplate == WhatsAppTemplateType.paymentReminder,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedTemplate = WhatsAppTemplateType.paymentReminder;
                    _messageController.text = _generateText(_selectedTemplate);
                  });
                },
              ),
              ChoiceChip(
                label: const Text('Resumen de Clases'),
                selected:
                    _selectedTemplate ==
                    WhatsAppTemplateType.classProgressSummary,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedTemplate =
                        WhatsAppTemplateType.classProgressSummary;
                    _messageController.text = _generateText(_selectedTemplate);
                  });
                },
              ),
              ChoiceChip(
                label: const Text('Comprobante de Pago'),
                selected:
                    _selectedTemplate == WhatsAppTemplateType.paymentReceipt,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedTemplate = WhatsAppTemplateType.paymentReceipt;
                    _messageController.text = _generateText(_selectedTemplate);
                  });
                },
              ),
              ChoiceChip(
                label: const Text('Renovación'),
                selected:
                    _selectedTemplate ==
                    WhatsAppTemplateType.cycleRenewalNotice,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedTemplate = WhatsAppTemplateType.cycleRenewalNotice;
                    _messageController.text = _generateText(_selectedTemplate);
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
                  onPressed:
                      () => setState(
                        () => _phoneController.text = student.phone,
                      ),
                ),
                ActionChip(
                  label: Text('Acudiente (${student.guardianPhone})'),
                  onPressed:
                      () => setState(
                        () => _phoneController.text = student.guardianPhone,
                      ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Celular destino',
              prefixText: '+${widget.viewModel.settings.countryCode} ',
              prefixIcon: const Icon(Icons.phone_android_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _messageController,
            maxLines: 7,
            decoration: const InputDecoration(
              labelText: 'Mensaje listo para enviar (editable)',
            ),
          ),
        ],
      ),
    );
  }
}
