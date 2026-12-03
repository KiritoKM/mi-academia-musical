import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../features/finance/month_planning_modal.dart';
import '../../features/schedule/schedule_modals.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/brand_icons.dart';

class AcademySettingsModal {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _AcademySettingsSheet(viewModel: viewModel),
    );
  }
}

class _AcademySettingsSheet extends StatefulWidget {
  final AppViewModel viewModel;

  const _AcademySettingsSheet({required this.viewModel});

  @override
  State<_AcademySettingsSheet> createState() => _AcademySettingsSheetState();
}

class _AcademySettingsSheetState extends State<_AcademySettingsSheet> {
  late final TextEditingController _academyNameController;
  late final TextEditingController _ownerNameController;
  late final TextEditingController _ownerPhoneController;
  late final TextEditingController _countryCodeController;
  late final TextEditingController _paymentInstructionsController;
  late final TextEditingController _defaultClassesController;
  late String _selectedThemeMode;

  @override
  void initState() {
    super.initState();
    final current = widget.viewModel.settings;
    _academyNameController = TextEditingController(text: current.academyName);
    _ownerNameController = TextEditingController(
      text: current.ownerTeacherName,
    );
    _ownerPhoneController = TextEditingController(text: current.ownerPhone);
    _countryCodeController = TextEditingController(text: current.countryCode);
    _paymentInstructionsController = TextEditingController(
      text: current.paymentInstructions,
    );
    _defaultClassesController = TextEditingController(
      text: current.defaultMonthlyClasses.toString(),
    );
    _selectedThemeMode = current.themeMode;
  }

  @override
  void dispose() {
    _academyNameController.dispose();
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    _countryCodeController.dispose();
    _paymentInstructionsController.dispose();
    _defaultClassesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                final updated = widget.viewModel.settings.copyWith(
                  academyName:
                      _academyNameController.text.trim().isNotEmpty
                          ? _academyNameController.text.trim()
                          : 'Mi Academia Musical',
                  ownerTeacherName:
                      _ownerNameController.text.trim().isNotEmpty
                          ? _ownerNameController.text.trim()
                          : 'Profe Principal',
                  ownerPhone: _ownerPhoneController.text.trim(),
                  countryCode:
                      _countryCodeController.text.trim().isNotEmpty
                          ? _countryCodeController.text.trim()
                          : '57',
                  paymentInstructions:
                      _paymentInstructionsController.text.trim(),
                  defaultMonthlyClasses:
                      int.tryParse(_defaultClassesController.text.trim()) ?? 4,
                  themeMode: _selectedThemeMode,
                );
                await widget.viewModel.updateSettings(updated);
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.meeting_room_outlined, size: 17),
                  label: const Text('Salones'),
                  onPressed: () {
                    ScheduleModals.showRoomsManagerModal(
                      context,
                      viewModel: widget.viewModel,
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
                      viewModel: widget.viewModel,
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
          Text('Apariencia', style: Theme.of(context).textTheme.titleSmall),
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
              selected: {_selectedThemeMode},
              onSelectionChanged: (val) {
                HapticFeedback.selectionClick();
                final mode = val.first;
                setState(() => _selectedThemeMode = mode);
                widget.viewModel.setThemeMode(mode);
              },
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _academyNameController,
            decoration: const InputDecoration(
              labelText: 'Nombre de tu Academia Musical',
              hintText: 'Ej. Academia Musical Armonía',
              prefixIcon: Icon(Icons.school_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ownerNameController,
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
                  controller: _ownerPhoneController,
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
                  controller: _countryCodeController,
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
            controller: _paymentInstructionsController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Cuentas de pago para WhatsApp',
              hintText: 'Ej. Nequi / Daviplata: 300 123 4567',
              prefixIcon: Padding(
                padding: EdgeInsets.all(12),
                child: NequiBrandIcon(size: 20),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _defaultClassesController,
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
  }
}
