import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/academy_card.dart';
import '../../view_models/app_view_model.dart';

class WelcomeSetupScreen extends StatefulWidget {
  const WelcomeSetupScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<WelcomeSetupScreen> createState() => _WelcomeSetupScreenState();
}

class _WelcomeSetupScreenState extends State<WelcomeSetupScreen> {
  late final TextEditingController _academyNameController;
  late final TextEditingController _ownerNameController;
  late final TextEditingController _ownerPhoneController;
  late final TextEditingController _ownerInstrumentsController;
  late final TextEditingController _paymentInstructionsController;
  late final TextEditingController _defaultClassesController;
  int _step = 0; // 0: Perfil, 1: Cobros y Arranque
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _academyNameController = TextEditingController(
      text: 'Mi Academia Musical',
    );
    _ownerNameController = TextEditingController(text: '');
    _ownerPhoneController = TextEditingController(text: '');
    _ownerInstrumentsController = TextEditingController(
      text: 'Guitarra, Piano, Técnica Vocal',
    );
    _paymentInstructionsController = TextEditingController(
      text: 'Nequi / Daviplata: ',
    );
    _defaultClassesController = TextEditingController(text: '4');
  }

  @override
  void dispose() {
    _academyNameController.dispose();
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    _ownerInstrumentsController.dispose();
    _paymentInstructionsController.dispose();
    _defaultClassesController.dispose();
    super.dispose();
  }

  AcademySettings _buildConfiguredSettings() {
    final academy =
        _academyNameController.text.trim().isNotEmpty
            ? _academyNameController.text.trim()
            : 'Mi Academia Musical';
    final owner =
        _ownerNameController.text.trim().isNotEmpty
            ? _ownerNameController.text.trim()
            : 'Profe Director';
    final phone = _ownerPhoneController.text.trim();
    final paymentInfo =
        _paymentInstructionsController.text.trim().isNotEmpty
            ? _paymentInstructionsController.text.trim()
            : (phone.isNotEmpty
                ? 'Nequi / Daviplata: $phone'
                : 'Nequi / Daviplata / Transferencia');
    final defaultClasses =
        int.tryParse(_defaultClassesController.text.trim()) ?? 4;

    return AcademySettings(
      academyName: academy,
      ownerTeacherName: owner,
      ownerPhone: phone,
      countryCode: '57',
      currencyCode: 'COP',
      paymentInstructions: paymentInfo,
      defaultMonthlyClasses: defaultClasses,
      onboardingCompleted: false,
      themeMode: widget.viewModel.settings.themeMode,
    );
  }

  String _configuredOwnerInstruments() {
    final text = _ownerInstrumentsController.text.trim();
    return text.isNotEmpty ? text : 'Guitarra, Piano';
  }

  Future<void> _handleStartTutorial() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);
    try {
      final settings = _buildConfiguredSettings();
      await widget.viewModel.saveProfileAndStartGuidedTutorial(
        settings,
        ownerInstruments: _configuredOwnerInstruments(),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleSkipAndStartClean() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);
    try {
      final settings = _buildConfiguredSettings();
      await widget.viewModel.finishTutorialAndStartClean(
        configuredSettings: settings,
        ownerInstruments: _configuredOwnerInstruments(),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;

    return Scaffold(
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cabecera limpia con logo y bienvenida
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
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: const Color(
                              0xFFF0BC5E,
                            ).withValues(alpha: 0.45),
                            width: 1.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13.5),
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            fit: BoxFit.cover,
                            errorBuilder:
                                (_, _, _) => const Icon(
                                  Icons.library_music_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '¡Bienvenido(a), Profe!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Paso ${_step + 1} de 2 • ${_step == 0 ? "Tu Academia" : "Cobros y Arranque"}',
                              style: TextStyle(
                                color: const Color(
                                  0xFFF0BC5E,
                                ).withValues(alpha: 0.95),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Indicador de progreso de 2 pasos
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        height: 4,
                        decoration: BoxDecoration(
                          color:
                              _step == 1
                                  ? Theme.of(context).colorScheme.primary
                                  : c.borderSubtle,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (_step == 0)
                  AcademyCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Datos de tu Academia',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Puedes cambiar estos datos cuando quieras desde Ajustes.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _academyNameController,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nombre de la Academia *',
                            hintText: 'Ej. Academia Musical Armonía',
                            prefixIcon: Icon(Icons.school_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _ownerNameController,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Tu Nombre (Profesor Director) *',
                            hintText: 'Ej. Profe Jose',
                            prefixIcon: Icon(Icons.person_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _ownerInstrumentsController,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Instrumentos que enseñas',
                            hintText: 'Ej. Guitarra, Piano, Técnica Vocal',
                            prefixIcon: Icon(Icons.music_note_rounded),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  AcademyCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cobros en Pesos (COP)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tus cuentas aparecerán en los recordatorios de WhatsApp.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _ownerPhoneController,
                          textInputAction: TextInputAction.next,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Tu Celular / WhatsApp',
                            hintText: 'Ej. 3001234567',
                            prefixText: '+57 ',
                            prefixIcon: Icon(Icons.phone_android_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _paymentInstructionsController,
                          textInputAction: TextInputAction.next,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Medios de pago (Nequi, Bancolombia...)',
                            hintText: 'Ej. Nequi / Daviplata: 300 123 4567',
                            prefixIcon: Icon(
                              Icons.account_balance_wallet_outlined,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _defaultClassesController,
                          textInputAction: TextInputAction.done,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Clases por mensualidad',
                            helperText: 'Normalmente 4 clases al mes',
                            prefixIcon: Icon(Icons.event_repeat_rounded),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 18),

                if (_step == 0)
                  FilledButton.icon(
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Continuar'),
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      setState(() => _step = 1);
                    },
                  )
                else ...[
                  FilledButton.icon(
                    icon:
                        _isSubmitting
                            ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Icon(Icons.play_circle_fill_rounded),
                    label: const Text(
                      'Ver Tutorial Guiado (Con Demo)',
                      textAlign: TextAlign.center,
                    ),
                    onPressed: _isSubmitting ? null : _handleStartTutorial,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.rocket_launch_outlined, size: 18),
                    label: const Text(
                      'Omitir tutorial e iniciar en cero',
                      textAlign: TextAlign.center,
                    ),
                    onPressed: _isSubmitting ? null : _handleSkipAndStartClean,
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    icon: const Icon(Icons.arrow_back_rounded, size: 17),
                    label: const Text('Volver al paso anterior'),
                    onPressed:
                        _isSubmitting ? null : () => setState(() => _step = 0),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
