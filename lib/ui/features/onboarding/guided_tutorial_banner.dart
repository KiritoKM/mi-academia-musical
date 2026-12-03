import 'package:material_ui/material_ui.dart';
import '../../core/app_theme.dart';
import '../../view_models/app_view_model.dart';

class GuidedTutorialStepInfo {
  const GuidedTutorialStepInfo({
    required this.stepNumber,
    required this.tabIndex,
    required this.title,
    required this.description,
    required this.tip,
    required this.icon,
  });

  final int stepNumber;
  final int tabIndex;
  final String title;
  final String description;
  final String tip;
  final IconData icon;
}

class GuidedTutorialBanner extends StatefulWidget {
  const GuidedTutorialBanner({
    super.key,
    required this.viewModel,
    required this.onSelectTab,
  });

  final AppViewModel viewModel;
  final ValueChanged<int> onSelectTab;

  static const List<GuidedTutorialStepInfo> steps = [
    GuidedTutorialStepInfo(
      stepNumber: 1,
      tabIndex: 0,
      title: '1/5 • Panel de Inicio y Alertas del Día',
      description:
          'Aquí ves el resumen diario con datos de prueba: alumnos Al día, con Abono parcial o Sin pagar, cuánto falta por cobrar y las clases de hoy.',
      tip:
          'Usa "Todo | Academia | Particular" para separar tu academia de tus clases independientes.',
      icon: Icons.dashboard_rounded,
    ),
    GuidedTutorialStepInfo(
      stepNumber: 2,
      tabIndex: 1,
      title: '2/5 • Estudiantes, Clases del Mes y Abonos',
      description:
          'Observa las tarjetas de ejemplo: muestran instrumento, progreso visual de clases y saldo pendiente.',
      tip:
          'Con "+ Clase", "+ Abono" y "WhatsApp" registras asistencia, pagos o cobros en 1 toque.',
      icon: Icons.people_rounded,
    ),
    GuidedTutorialStepInfo(
      stepNumber: 3,
      tabIndex: 2,
      title: '3/5 • Agenda Semanal y Reglas de Asistencia',
      description:
          'Organiza tus horarios grupales o individuales de lunes a domingo y filtra por profesor o salón.',
      tip:
          'Usa "Agendar Horario" para elegir día, hora y salón sin complicaciones.',
      icon: Icons.calendar_month_rounded,
    ),
    GuidedTutorialStepInfo(
      stepNumber: 4,
      tabIndex: 3,
      title: '4/5 • Profesores de tu Academia y Liquidación',
      description:
          'Configura cuánto gana cada profe por clase dictada, registra pagos por adelantado y liquida con 1 toque.',
      tip:
          'Al liquidar o pagar adelantado, el gasto se registra automáticamente en Finanzas.',
      icon: Icons.school_rounded,
    ),
    GuidedTutorialStepInfo(
      stepNumber: 5,
      tabIndex: 4,
      title: '5/5 • Finanzas en COP y Copias de Seguridad',
      description:
          'Consulta tu Utilidad Neta, compara Academia vs. Particulares, gestiona salones, tema oscuro y copias de seguridad.',
      tip:
          'Presiona "¡Empezar en Cero!" para borrar estos datos de prueba y dejar tu perfil listo.',
      icon: Icons.account_balance_wallet_rounded,
    ),
  ];

  @override
  State<GuidedTutorialBanner> createState() => _GuidedTutorialBannerState();
}

class _GuidedTutorialBannerState extends State<GuidedTutorialBanner> {
  bool _isCompact = false;
  bool _isFinishing = false;

  Future<void> _finishAndClean({required String snackMessage}) async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    try {
      await widget.viewModel.finishTutorialAndStartClean();
      widget.onSelectTab(0);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(snackMessage)));
      }
    } finally {
      if (mounted) {
        setState(() => _isFinishing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final steps = GuidedTutorialBanner.steps;
    final currentIndex = widget.viewModel.tutorialStep.clamp(
      0,
      steps.length - 1,
    );
    final info = steps[currentIndex];
    final isLastStep = currentIndex == steps.length - 1;

    return RepaintBoundary(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: c.brandMidnight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFF0BC5E).withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0BC5E),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'TUTORIAL • DEMO',
                      style: TextStyle(
                        color: Color(0xFF171D4B),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => setState(() => _isCompact = !_isCompact),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Text(
                        _isCompact ? '▼ Ver guía' : '▲ Ocultar',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFF0BC5E),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed:
                        _isFinishing
                            ? null
                            : () => _finishAndClean(
                              snackMessage:
                                  '¡Datos de prueba eliminados! Tu academia está en cero y lista para empezar.',
                            ),
                    child: const Text(
                      'Saltar demo',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(info.icon, color: const Color(0xFFF0BC5E), size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      info.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              if (!_isCompact) ...[
                const SizedBox(height: 5),
                Text(
                  info.description,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lightbulb_outline_rounded,
                        color: Color(0xFFF0BC5E),
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          info.tip,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(steps.length, (i) {
                      final active = i == currentIndex;
                      return Container(
                        width: active ? 16 : 6,
                        height: 6,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color:
                              active
                                  ? const Color(0xFFF0BC5E)
                                  : Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),
                  if (currentIndex > 0)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed:
                          _isFinishing
                              ? null
                              : () {
                                final prev = currentIndex - 1;
                                widget.onSelectTab(steps[prev].tabIndex);
                              },
                      child: const Text(
                        '← Anterior',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  if (!isLastStep)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF0BC5E),
                        foregroundColor: const Color(0xFF171D4B),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                      label: const Text(
                        'Siguiente',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      onPressed:
                          _isFinishing
                              ? null
                              : () {
                                final next = currentIndex + 1;
                                widget.onSelectTab(steps[next].tabIndex);
                              },
                    )
                  else
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: c.success,
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      icon: const Icon(Icons.check_circle_outline, size: 15),
                      label: const Text(
                        '¡Empezar en Cero!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      onPressed:
                          _isFinishing
                              ? null
                              : () => _finishAndClean(
                                snackMessage:
                                    '¡Tutorial completado! Los datos de prueba se borraron y tu academia está lista en cero.',
                              ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
