import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/app_theme.dart';
import '../../view_models/app_view_model.dart';

class GuidedTutorialStepInfo {
  const GuidedTutorialStepInfo({
    required this.stepNumber,
    required this.tabIndex,
    required this.shortLabel,
    required this.title,
    required this.description,
    required this.tip,
    required this.icon,
  });

  final int stepNumber;
  final int tabIndex;
  final String shortLabel;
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
      shortLabel: 'Inicio',
      title: '1/5 • Panel de Inicio y Alertas del Día',
      description:
          'Resumen diario con alumnos Al día, Abono parcial o Sin pagar, cartera por cobrar y clases de hoy.',
      tip:
          'Cambia entre Todo, Academia y Particular o navega entre meses arriba.',
      icon: Icons.dashboard_rounded,
    ),
    GuidedTutorialStepInfo(
      stepNumber: 2,
      tabIndex: 1,
      shortLabel: 'Alumnos',
      title: '2/5 • Estudiantes, Clases del Mes y Abonos',
      description:
          'Cada tarjeta muestra instrumento, progreso por clase y saldo. Desliza a la derecha para marcar asistencia en 1 toque.',
      tip:
          'Usa "+ Clase", "+ Abono" y "WhatsApp" o filtra becados y pausados.',
      icon: Icons.people_rounded,
    ),
    GuidedTutorialStepInfo(
      stepNumber: 3,
      tabIndex: 2,
      shortLabel: 'Agenda',
      title: '3/5 • Agenda Semanal y Reglas de Asistencia',
      description:
          'Organiza horarios grupales o individuales, renombra salones y detecta cruces de hora automáticamente.',
      tip:
          'Toca cualquier día en la cinta semanal L-D o pasa lista grupal en 1 toque.',
      icon: Icons.calendar_month_rounded,
    ),
    GuidedTutorialStepInfo(
      stepNumber: 4,
      tabIndex: 3,
      shortLabel: 'Profes',
      title: '4/5 • Profesores de tu Academia y Liquidación',
      description:
          'Configura tarifas por clase, registra pagos por adelantado y liquida nómina con comprobante.',
      tip:
          'Al liquidar o pagar adelantado, el gasto se registra solo en Finanzas.',
      icon: Icons.school_rounded,
    ),
    GuidedTutorialStepInfo(
      stepNumber: 5,
      tabIndex: 4,
      shortLabel: 'Finanzas',
      title: '5/5 • Finanzas en COP y Copias de Seguridad',
      description:
          'Visualiza tu gráfica de 6 meses, compara Academia vs. Particulares y exporta el cierre mensual.',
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
  final Set<int> _visitedSteps = {0};

  Future<void> _finishAndClean({required String snackMessage}) async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    HapticFeedback.mediumImpact();
    try {
      await widget.viewModel.finishTutorialAndStartClean();
      widget.onSelectTab(0);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(snackMessage)));
      }
    } finally {
      if (mounted) setState(() => _isFinishing = false);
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
    _visitedSteps.add(currentIndex);
    final info = steps[currentIndex];
    final isLastStep = currentIndex == steps.length - 1;
    final progress = (currentIndex + 1) / steps.length;

    return RepaintBoundary(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: _isCompact ? 8 : 10,
          ),
          decoration: BoxDecoration(
            color: c.brandMidnight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFF0BC5E).withValues(alpha: 0.4),
            ),
          ),
          child:
              _isCompact
                  ? Row(
                    children: [
                      Icon(info.icon, color: const Color(0xFFF0BC5E), size: 17),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              info.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 3,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.18,
                                ),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFFF0BC5E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFF0BC5E),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => setState(() => _isCompact = false),
                        child: const Text(
                          'Expandir',
                          style: TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ],
                  )
                  : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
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
                                'GUÍA RÁPIDA',
                                style: TextStyle(
                                  color: Color(0xFF171D4B),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () => setState(() => _isCompact = true),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    child: Text(
                                      'Minimizar',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFFF0BC5E),
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed:
                                      _isFinishing
                                          ? null
                                          : () => _finishAndClean(
                                            snackMessage:
                                                '¡Datos de prueba eliminados! Tu academia está en cero.',
                                          ),
                                  child: const Text(
                                    'Saltar demo',
                                    style: TextStyle(fontSize: 11.5),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            info.icon,
                            color: const Color(0xFFF0BC5E),
                            size: 18,
                          ),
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
                      const SizedBox(height: 4),
                      Text(
                        info.description,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Checklist interactivo de los 5 módulos
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List.generate(steps.length, (i) {
                            final s = steps[i];
                            final active = i == currentIndex;
                            final done = _visitedSteps.contains(i) && !active;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => widget.onSelectTab(s.tabIndex),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        active
                                            ? const Color(0xFFF0BC5E)
                                            : Colors.white.withValues(
                                              alpha: 0.1,
                                            ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (done)
                                        const Padding(
                                          padding: EdgeInsets.only(right: 3),
                                          child: Icon(
                                            Icons.check_rounded,
                                            size: 12,
                                            color: Color(0xFF5CD695),
                                          ),
                                        ),
                                      Text(
                                        s.shortLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              active
                                                  ? const Color(0xFF171D4B)
                                                  : Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment:
                              currentIndex > 0
                                  ? WrapAlignment.spaceBetween
                                  : WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (currentIndex > 0)
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed:
                                    _isFinishing
                                        ? null
                                        : () {
                                          final prev = currentIndex - 1;
                                          widget.onSelectTab(
                                            steps[prev].tabIndex,
                                          );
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                ),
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
                                          widget.onSelectTab(
                                            steps[next].tabIndex,
                                          );
                                        },
                              )
                            else
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: c.success,
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.check_circle_outline,
                                  size: 15,
                                ),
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
                                              '¡Tutorial completado! Tu academia quedó limpia y lista en cero.',
                                        ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
        ),
      ),
    );
  }
}
