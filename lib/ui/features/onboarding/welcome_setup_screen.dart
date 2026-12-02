import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../domain/models/models.dart';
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
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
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
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Banner de Bienvenida (estático y aislado con RepaintBoundary)
                const RepaintBoundary(child: _WelcomeHeaderBanner()),

                const SizedBox(height: 16),

                // Formulario de Configuración Inicial
                RepaintBoundary(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '1. Datos de tu Academia y Perfil Personal',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _academyNameController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Nombre de tu Academia Musical *',
                              hintText: 'Ej. Academia Musical Armonía',
                              prefixIcon: Icon(Icons.school_rounded),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _ownerNameController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText:
                                  'Tu Nombre (Profesor Director / Titular) *',
                              hintText: 'Ej. Profe Jose',
                              prefixIcon: Icon(Icons.person_rounded),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _ownerPhoneController,
                            textInputAction: TextInputAction.next,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Tu Celular / WhatsApp (+57 Colombia)',
                              hintText: 'Ej. 3001234567',
                              prefixText: '+57 ',
                              prefixIcon: Icon(Icons.phone_android_rounded),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _ownerInstrumentsController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Instrumentos que tú enseñas',
                              hintText: 'Ej. Guitarra, Piano, Técnica Vocal',
                              prefixIcon: Icon(Icons.music_note_rounded),
                            ),
                          ),
                          const Divider(height: 24),
                          const Text(
                            '2. Configuración de Cobros en Pesos (COP)',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _paymentInstructionsController,
                            textInputAction: TextInputAction.next,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText:
                                  'Tus medios de pago (saldrán en los recordatorios de WhatsApp)',
                              hintText:
                                  'Ej. Nequi / Daviplata: 300 123 4567 • Bancolombia Ahorros: 123-456789-00',
                              prefixIcon: Icon(
                                Icons.account_balance_wallet_outlined,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _defaultClassesController,
                            textInputAction: TextInputAction.done,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText:
                                  'Clases por defecto en cada mensualidad',
                              helperText:
                                  'Normalmente 4 clases al mes (puedes cambiarlo por alumno)',
                              prefixIcon: Icon(Icons.event_repeat_rounded),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Botón principal: Guardar e Iniciar Tutorial Guiado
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
                    'Guardar y Ver Tutorial Guiado (Con Datos de Prueba)',
                    textAlign: TextAlign.center,
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 15,
                      horizontal: 14,
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _handleStartTutorial,
                ),
                const SizedBox(height: 10),

                // Botón secundario: Omitir tutorial y empezar en blanco de inmediato
                OutlinedButton.icon(
                  icon: const Icon(Icons.rocket_launch_outlined, size: 18),
                  label: const Text(
                    'Omitir tutorial e iniciar en cero ahora',
                    textAlign: TextAlign.center,
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                      horizontal: 14,
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _handleSkipAndStartClean,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeHeaderBanner extends StatelessWidget {
  const _WelcomeHeaderBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A237E), Color(0xFF3949AB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14.5),
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    fit: BoxFit.cover,
                    errorBuilder:
                        (_, _, _) => const Icon(
                          Icons.library_music_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '¡Bienvenido(a), Profe!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Configura los datos de tu academia y tu perfil personal para comenzar.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFFFFD54F),
                  size: 18,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Después de guardar tus datos, verás un recorrido guiado con datos de ejemplo y al finalizar la app quedará limpia en cero para que empieces a usarla.',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
