import 'package:material_ui/material_ui.dart';
import '../../domain/models/models.dart';

@immutable
class AcademyColors extends ThemeExtension<AcademyColors> {
  const AcademyColors({
    required this.canvas,
    required this.surfaceCard,
    required this.surfaceSubtle,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.brandMidnight,
    required this.brandMidnightEnd,
    required this.gold,
    required this.goldContainer,
    required this.academia,
    required this.academiaContainer,
    required this.particular,
    required this.particularContainer,
    required this.success,
    required this.successContainer,
    required this.warning,
    required this.warningContainer,
    required this.danger,
    required this.dangerContainer,
    required this.whatsapp,
    required this.whatsappContainer,
  });

  final Color canvas;
  final Color surfaceCard;
  final Color surfaceSubtle;
  final Color borderSubtle;
  final Color textPrimary;
  final Color textSecondary;
  final Color brandMidnight;
  final Color brandMidnightEnd;
  final Color gold;
  final Color goldContainer;
  final Color academia;
  final Color academiaContainer;
  final Color particular;
  final Color particularContainer;
  final Color success;
  final Color successContainer;
  final Color warning;
  final Color warningContainer;
  final Color danger;
  final Color dangerContainer;
  final Color whatsapp;
  final Color whatsappContainer;

  static const light = AcademyColors(
    canvas: Color(0xFFFAF8F4),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF3EFE6),
    borderSubtle: Color(0xFFEAE4D9),
    textPrimary: Color(0xFF171B2E),
    textSecondary: Color(0xFF5D637A),
    brandMidnight: Color(0xFF171D4B),
    brandMidnightEnd: Color(0xFF28357A),
    gold: Color(0xFFC98A24),
    goldContainer: Color(0xFFFCF2DC),
    academia: Color(0xFF1F2A6B),
    academiaContainer: Color(0xFFE9ECF8),
    particular: Color(0xFF0F766E),
    particularContainer: Color(0xFFE2F4F1),
    success: Color(0xFF1E7A4C),
    successContainer: Color(0xFFE6F4EC),
    warning: Color(0xFFB45309),
    warningContainer: Color(0xFFFEF3E2),
    danger: Color(0xFFB91C1C),
    dangerContainer: Color(0xFFFDECEC),
    whatsapp: Color(0xFF15803D),
    whatsappContainer: Color(0xFFE5F6EC),
  );

  static const dark = AcademyColors(
    canvas: Color(0xFF11131C),
    surfaceCard: Color(0xFF1A1E2D),
    surfaceSubtle: Color(0xFF22273B),
    borderSubtle: Color(0xFF2A314A),
    textPrimary: Color(0xFFF3F4F8),
    textSecondary: Color(0xFFA6AFC9),
    brandMidnight: Color(0xFF1A2256),
    brandMidnightEnd: Color(0xFF2B387C),
    gold: Color(0xFFF0BC5E),
    goldContainer: Color(0xFF332917),
    academia: Color(0xFF8FA2FF),
    academiaContainer: Color(0xFF232B52),
    particular: Color(0xFF4FD1C5),
    particularContainer: Color(0xFF163331),
    success: Color(0xFF5CD695),
    successContainer: Color(0xFF143124),
    warning: Color(0xFFF6B756),
    warningContainer: Color(0xFF342614),
    danger: Color(0xFFF87171),
    dangerContainer: Color(0xFF35191D),
    whatsapp: Color(0xFF4ADE80),
    whatsappContainer: Color(0xFF143122),
  );

  @override
  AcademyColors copyWith({
    Color? canvas,
    Color? surfaceCard,
    Color? surfaceSubtle,
    Color? borderSubtle,
    Color? textPrimary,
    Color? textSecondary,
    Color? brandMidnight,
    Color? brandMidnightEnd,
    Color? gold,
    Color? goldContainer,
    Color? academia,
    Color? academiaContainer,
    Color? particular,
    Color? particularContainer,
    Color? success,
    Color? successContainer,
    Color? warning,
    Color? warningContainer,
    Color? danger,
    Color? dangerContainer,
    Color? whatsapp,
    Color? whatsappContainer,
  }) {
    return AcademyColors(
      canvas: canvas ?? this.canvas,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      brandMidnight: brandMidnight ?? this.brandMidnight,
      brandMidnightEnd: brandMidnightEnd ?? this.brandMidnightEnd,
      gold: gold ?? this.gold,
      goldContainer: goldContainer ?? this.goldContainer,
      academia: academia ?? this.academia,
      academiaContainer: academiaContainer ?? this.academiaContainer,
      particular: particular ?? this.particular,
      particularContainer: particularContainer ?? this.particularContainer,
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      danger: danger ?? this.danger,
      dangerContainer: dangerContainer ?? this.dangerContainer,
      whatsapp: whatsapp ?? this.whatsapp,
      whatsappContainer: whatsappContainer ?? this.whatsappContainer,
    );
  }

  @override
  AcademyColors lerp(ThemeExtension<AcademyColors>? other, double t) {
    if (other is! AcademyColors) return this;
    return AcademyColors(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t) ?? surfaceCard,
      surfaceSubtle:
          Color.lerp(surfaceSubtle, other.surfaceSubtle, t) ?? surfaceSubtle,
      borderSubtle:
          Color.lerp(borderSubtle, other.borderSubtle, t) ?? borderSubtle,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      brandMidnight:
          Color.lerp(brandMidnight, other.brandMidnight, t) ?? brandMidnight,
      brandMidnightEnd:
          Color.lerp(brandMidnightEnd, other.brandMidnightEnd, t) ??
          brandMidnightEnd,
      gold: Color.lerp(gold, other.gold, t) ?? gold,
      goldContainer:
          Color.lerp(goldContainer, other.goldContainer, t) ?? goldContainer,
      academia: Color.lerp(academia, other.academia, t) ?? academia,
      academiaContainer:
          Color.lerp(academiaContainer, other.academiaContainer, t) ??
          academiaContainer,
      particular: Color.lerp(particular, other.particular, t) ?? particular,
      particularContainer:
          Color.lerp(particularContainer, other.particularContainer, t) ??
          particularContainer,
      success: Color.lerp(success, other.success, t) ?? success,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t) ??
          successContainer,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t) ??
          warningContainer,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      dangerContainer:
          Color.lerp(dangerContainer, other.dangerContainer, t) ??
          dangerContainer,
      whatsapp: Color.lerp(whatsapp, other.whatsapp, t) ?? whatsapp,
      whatsappContainer:
          Color.lerp(whatsappContainer, other.whatsappContainer, t) ??
          whatsappContainer,
    );
  }
}

extension AcademyThemeX on BuildContext {
  AcademyColors get academyColors =>
      Theme.of(this).extension<AcademyColors>() ?? AcademyColors.light;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}

class AppTheme {
  static const Color primaryColor = Color(0xFF1F2A6B);
  static const Color academiaColor = Color(0xFF1F2A6B);
  static const Color particularColor = Color(0xFF0F766E);
  static const Color goldAccent = Color(0xFFC98A24);
  static const Color successColor = Color(0xFF1E7A4C);
  static const Color warningColor = Color(0xFFB45309);
  static const Color dangerColor = Color(0xFFB91C1C);
  static const Color whatsappColor = Color(0xFF15803D);

  static ThemeMode parseThemeMode(String mode) {
    return switch (mode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static TextStyle tabular(TextStyle base) {
    return base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  }

  static ThemeData get lightTheme {
    const colors = AcademyColors.light;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.light,
    ).copyWith(
      primary: primaryColor,
      onPrimary: Colors.white,
      primaryContainer: colors.academiaContainer,
      onPrimaryContainer: primaryColor,
      secondary: goldAccent,
      onSecondary: Colors.white,
      secondaryContainer: colors.goldContainer,
      onSecondaryContainer: const Color(0xFF5A3B08),
      tertiary: particularColor,
      onTertiary: Colors.white,
      tertiaryContainer: colors.particularContainer,
      onTertiaryContainer: particularColor,
      surface: colors.surfaceCard,
      onSurface: colors.textPrimary,
      onSurfaceVariant: colors.textSecondary,
      surfaceContainerHighest: colors.surfaceSubtle,
      outline: colors.borderSubtle,
      outlineVariant: colors.borderSubtle,
      error: dangerColor,
      onError: Colors.white,
      errorContainer: colors.dangerContainer,
    );

    return _buildThemeData(
      colorScheme: colorScheme,
      academyColors: colors,
      brightness: Brightness.light,
    );
  }

  static ThemeData get darkTheme {
    const colors = AcademyColors.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.dark,
    ).copyWith(
      primary: colors.academia,
      onPrimary: const Color(0xFF0E1436),
      primaryContainer: colors.academiaContainer,
      onPrimaryContainer: const Color(0xFFDCE2FF),
      secondary: colors.gold,
      onSecondary: const Color(0xFF2B1D04),
      secondaryContainer: colors.goldContainer,
      onSecondaryContainer: colors.gold,
      tertiary: colors.particular,
      onTertiary: const Color(0xFF062522),
      tertiaryContainer: colors.particularContainer,
      onTertiaryContainer: colors.particular,
      surface: colors.surfaceCard,
      onSurface: colors.textPrimary,
      onSurfaceVariant: colors.textSecondary,
      surfaceContainerHighest: colors.surfaceSubtle,
      outline: colors.borderSubtle,
      outlineVariant: colors.borderSubtle,
      error: colors.danger,
      onError: const Color(0xFF330A0A),
      errorContainer: colors.dangerContainer,
    );

    return _buildThemeData(
      colorScheme: colorScheme,
      academyColors: colors,
      brightness: Brightness.dark,
    );
  }

  static ThemeData _buildThemeData({
    required ColorScheme colorScheme,
    required AcademyColors academyColors,
    required Brightness brightness,
  }) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: academyColors.canvas,
      extensions: [academyColors],
    );

    final textTheme = base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: academyColors.textPrimary,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
        color: academyColors.textPrimary,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: academyColors.textPrimary,
      ),
      titleSmall: base.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: academyColors.textPrimary,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        color: academyColors.textPrimary,
      ),
      bodySmall: base.textTheme.bodySmall?.copyWith(
        color: academyColors.textSecondary,
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: academyColors.canvas,
        foregroundColor: academyColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: academyColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: academyColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: academyColors.borderSubtle),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: academyColors.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: academyColors.surfaceSubtle.withValues(
          alpha: brightness == Brightness.light ? 0.65 : 0.85,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        hintStyle: TextStyle(color: academyColors.textSecondary, fontSize: 14),
        labelStyle: TextStyle(color: academyColors.textSecondary, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: academyColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: academyColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.7),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: academyColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 66,
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.primary
                : academyColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected
                ? colorScheme.primary
                : academyColors.textSecondary,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: academyColors.surfaceCard,
        indicatorColor: colorScheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: colorScheme.primary),
        unselectedIconTheme: IconThemeData(color: academyColors.textSecondary),
        selectedLabelTextStyle: TextStyle(
          color: colorScheme.primary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: academyColors.textSecondary,
          fontSize: 12,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: academyColors.surfaceCard,
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide(color: academyColors.borderSubtle),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: academyColors.textPrimary,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: academyColors.borderSubtle),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          side: BorderSide(color: academyColors.borderSubtle),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: academyColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: academyColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  static Color statusColorOf(BuildContext context, PaymentStatus status) {
    final c = context.academyColors;
    return switch (status) {
      PaymentStatus.alDia => c.success,
      PaymentStatus.abonoParcial => c.warning,
      PaymentStatus.pendiente => c.danger,
    };
  }

  static Color statusContainerOf(BuildContext context, PaymentStatus status) {
    final c = context.academyColors;
    return switch (status) {
      PaymentStatus.alDia => c.successContainer,
      PaymentStatus.abonoParcial => c.warningContainer,
      PaymentStatus.pendiente => c.dangerContainer,
    };
  }

  static Color modalityColorOf(BuildContext context, Modality modality) {
    final c = context.academyColors;
    return modality == Modality.academia ? c.academia : c.particular;
  }

  static Color modalityContainerOf(BuildContext context, Modality modality) {
    final c = context.academyColors;
    return modality == Modality.academia
        ? c.academiaContainer
        : c.particularContainer;
  }

  static Color paymentStatusColor(PaymentStatus status) {
    return switch (status) {
      PaymentStatus.alDia => successColor,
      PaymentStatus.abonoParcial => warningColor,
      PaymentStatus.pendiente => dangerColor,
    };
  }

  static Color paymentStatusBackground(PaymentStatus status) {
    return switch (status) {
      PaymentStatus.alDia => const Color(0xFFE6F4EC),
      PaymentStatus.abonoParcial => const Color(0xFFFEF3E2),
      PaymentStatus.pendiente => const Color(0xFFFDECEC),
    };
  }

  static IconData paymentStatusIcon(PaymentStatus status) {
    return switch (status) {
      PaymentStatus.alDia => Icons.check_circle_rounded,
      PaymentStatus.abonoParcial => Icons.timelapse_rounded,
      PaymentStatus.pendiente => Icons.warning_amber_rounded,
    };
  }

  static Color modalityColor(Modality modality) {
    return modality == Modality.academia ? academiaColor : particularColor;
  }

  static Color modalityBackground(Modality modality) {
    return modality == Modality.academia
        ? const Color(0xFFE9ECF8)
        : const Color(0xFFE2F4F1);
  }

  static IconData instrumentIcon(String instrument) {
    final lower = instrument.toLowerCase();
    if (lower.contains('piano') || lower.contains('teclado')) {
      return Icons.piano_rounded;
    }
    if (lower.contains('vocal') || lower.contains('canto')) {
      return Icons.mic_external_on_rounded;
    }
    if (lower.contains('bater')) {
      return Icons.album_rounded;
    }
    return Icons.music_note_rounded;
  }
}
