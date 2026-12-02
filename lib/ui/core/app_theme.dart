import 'package:material_ui/material_ui.dart';
import '../../domain/models/models.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF3949AB); // Indigo musical
  static const Color academiaColor = Color(0xFF3949AB);
  static const Color particularColor = Color(0xFF00796B); // Teal
  static const Color successColor = Color(0xFF2E7D32);
  static const Color warningColor = Color(0xFFEF6C00);
  static const Color dangerColor = Color(0xFFC62828);
  static const Color whatsappColor = Color(0xFF1FAF54);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF6F7FB),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF1A1F36),
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE3E6F0)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8F9FC),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD5DAE7)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD5DAE7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 1.8),
        ),
      ),
    );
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
      PaymentStatus.alDia => const Color(0xFFE8F5E9),
      PaymentStatus.abonoParcial => const Color(0xFFFFF3E0),
      PaymentStatus.pendiente => const Color(0xFFFFEBEE),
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
        ? const Color(0xFFE8EAF6)
        : const Color(0xFFE0F2F1);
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
