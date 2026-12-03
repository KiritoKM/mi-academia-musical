import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../features/finance/month_planning_modal.dart';
import '../../features/schedule/schedule_modals.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';

class AcademySettingsModal {
  static Future<void> show(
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
    String selectedThemeMode = current.themeMode;

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final c = context.academyColors;
            return AppBottomSheet(
              title: 'Personalizar Academia y Tema',
              subtitle: 'Apariencia, perfil titular y cuentas de cobro (COP)',
              icon: Icons.tune_rounded,
              footer: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text('Guardar Personalización'),
                      onPressed: () async {
                        final updated = viewModel.settings.copyWith(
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
                          themeMode: selectedThemeMode,
                        );
                        await viewModel.updateSettings(updated);
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(
                            Icons.meeting_room_outlined,
                            size: 17,
                          ),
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
                          icon: const Icon(
                            Icons.calendar_month_outlined,
                            size: 17,
                          ),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Apariencia',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: 'system',
                          icon: Icon(Icons.brightness_auto_rounded, size: 16),
                          label: Text('Sistema'),
                        ),
                        ButtonSegment(
                          value: 'light',
                          icon: Icon(Icons.light_mode_rounded, size: 16),
                          label: Text('Claro'),
                        ),
                        ButtonSegment(
                          value: 'dark',
                          icon: Icon(Icons.dark_mode_rounded, size: 16),
                          label: Text('Oscuro'),
                        ),
                      ],
                      selected: {selectedThemeMode},
                      onSelectionChanged: (val) {
                        HapticFeedback.selectionClick();
                        final mode = val.first;
                        setModalState(() => selectedThemeMode = mode);
                        viewModel.setThemeMode(mode);
                      },
                    ),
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
                      labelText: 'Tu Nombre (Profesor Director)',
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
                            labelText: 'Prefijo',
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
                      labelText: 'Cuentas de pago para WhatsApp',
                      hintText: 'Ej. Nequi / Daviplata: 300 123 4567',
                      prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: defaultClassesController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Clases por defecto en mensualidad',
                      prefixIcon: const Icon(Icons.event_repeat_rounded),
                      helperStyle: TextStyle(color: c.textSecondary),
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
