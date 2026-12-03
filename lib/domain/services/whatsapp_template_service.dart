import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';

enum WhatsAppTemplateType {
  paymentReminder,
  classProgressSummary,
  cycleRenewalNotice,
  paymentReceipt,
}

class WhatsAppTemplateService {
  /// Normaliza un número de teléfono agregando el código de país (por defecto 57 - Colombia)
  /// si el usuario solo escribió los 10 dígitos del celular (ej. 3001234567 -> 573001234567).
  static String normalizePhone(String rawPhone, {String countryCode = '57'}) {
    final digitsOnly = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return '';

    final cleanCode = countryCode.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length == 10 && cleanCode.isNotEmpty) {
      return '$cleanCode$digitsOnly';
    }
    return digitsOnly;
  }

  static String buildPaymentReminderMessage({
    required Student student,
    required AcademySettings settings,
  }) {
    final cycle = student.activeCycle;
    final recipient = student.contactNameForMessage;
    final senderLabel =
        student.modality == Modality.academia
            ? '${settings.academyName} (${settings.ownerTeacherName})'
            : settings.ownerTeacherName;

    if (cycle == null) {
      return 'Hola $recipient, te saluda $senderLabel. '
          'Te escribo respecto a las clases de ${student.instrumentsSummary} de ${student.fullName}.';
    }

    if (student.isFullScholarship || cycle.totalPrice <= 0) {
      final reasonSuffix =
          student.scholarshipReason.trim().isNotEmpty
              ? ' (${student.scholarshipReason.trim()})'
              : '';
      return 'Hola *$recipient* 👋, te saluda *$senderLabel*.\n\n'
          'Te comparto el estado del ciclo *${cycle.title}* de *${student.instrumentsSummary}* de *${student.fullName}* ($reasonSuffix):\n'
          '• *Clases vistas:* ${cycle.classesTaken} de ${cycle.totalClasses} (faltan ${cycle.classesRemaining})\n'
          '• *Estado:* Estudiante becado (100% cubierto)\n\n'
          '¡Seguimos avanzando con toda la energía musical! 🎵';
    }

    final totalFormatted = CopFormatter.format(cycle.totalPrice);
    final paidFormatted = CopFormatter.format(cycle.amountPaid);
    final dueFormatted = CopFormatter.format(cycle.balanceDue);

    final buffer = StringBuffer()
      ..writeln('Hola *$recipient* 👋, te saluda *$senderLabel*.')
      ..writeln()
      ..writeln(
        'Te comparto el estado actual del ciclo *${cycle.title}* de clases de *${student.instrumentsSummary}* (${student.fullName}):',
      )
      ..writeln('• *Clases vistas:* ${cycle.classesTaken} de ${cycle.totalClasses} (faltan ${cycle.classesRemaining})');
    if (student.hasPartialScholarship) {
      buffer.writeln(
        '• *Beca aplicada:* ${student.scholarshipBadgeLabel}${student.scholarshipReason.isNotEmpty ? " (${student.scholarshipReason})" : ""}',
      );
    }
    buffer
      ..writeln('• *Valor neto del ciclo:* $totalFormatted')
      ..writeln('• *Total abonado:* $paidFormatted')
      ..writeln('• *Saldo pendiente:* *$dueFormatted*');

    if (settings.paymentInstructions.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('💳 *Medios de pago:* ${settings.paymentInstructions.trim()}');
    }

    buffer
      ..writeln()
      ..write('¡Muchas gracias por tu confianza! 🎵');

    return buffer.toString();
  }

  static String buildClassSummaryMessage({
    required Student student,
    required AcademySettings settings,
    ClassSession? latestSession,
  }) {
    final cycle = student.activeCycle;
    final recipient = student.contactNameForMessage;
    final senderLabel =
        student.modality == Modality.academia
            ? settings.academyName
            : settings.ownerTeacherName;

    final buffer = StringBuffer()
      ..writeln('Hola *$recipient* 🎶, te saluda *$senderLabel*.')
      ..writeln();

    if (cycle != null) {
      buffer.writeln(
        'Resumen de progreso de *${student.fullName}* en *${student.instrument}* (${cycle.title}):',
      );
      buffer.writeln(
        '• *Clases completadas en el ciclo:* ${cycle.classesTaken} de ${cycle.totalClasses} (le quedan *${cycle.classesRemaining}*)',
      );
    }

    if (latestSession != null) {
      buffer.writeln('• *Última sesión (${latestSession.sessionDate}):* ${latestSession.status.label}');
      if (latestSession.topicNotes.trim().isNotEmpty) {
        buffer.writeln('• *Tema / Repertorio visto:* ${latestSession.topicNotes.trim()}');
      }
      if (latestSession.homework.trim().isNotEmpty) {
        buffer.writeln('• *Tarea para practicar en casa:* ${latestSession.homework.trim()}');
      }
    } else if (student.generalNotes.trim().isNotEmpty) {
      buffer.writeln('• *Repertorio / Notas:* ${student.generalNotes.trim()}');
    }

    if (cycle != null && cycle.balanceDue > 0) {
      buffer.writeln(
        '• *Saldo pendiente del ciclo:* ${CopFormatter.format(cycle.balanceDue)}',
      );
    }

    buffer
      ..writeln()
      ..write('¡Seguimos avanzando con toda la energía musical! 🎸🎹');

    return buffer.toString();
  }

  static String buildCycleRenewalMessage({
    required Student student,
    required AcademySettings settings,
  }) {
    final cycle = student.activeCycle;
    final recipient = student.contactNameForMessage;
    final senderLabel =
        student.modality == Modality.academia
            ? settings.academyName
            : settings.ownerTeacherName;
    final nextPrice = CopFormatter.format(student.defaultPrice);

    final buffer = StringBuffer()
      ..writeln('Hola *$recipient* 👋, te saluda *$senderLabel*.')
      ..writeln()
      ..writeln(
        'Te cuento que *${student.fullName}* ya completó las *${cycle?.totalClasses ?? student.defaultPackSize} clases* de su ciclo actual de *${student.instrument}* 🎉.',
      )
      ..writeln()
      ..writeln(
        'Para dar continuidad al proceso e iniciar el nuevo ciclo (${student.defaultPackSize} clases - *$nextPrice*), quedo atento(a) a la renovación.',
      );

    if (settings.paymentInstructions.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('💳 *Datos de pago:* ${settings.paymentInstructions.trim()}');
    }

    buffer
      ..writeln()
      ..write('¡Gracias por hacer parte de nuestra familia musical! 🎵');

    return buffer.toString();
  }

  static String buildPaymentReceiptMessage({
    required Student student,
    required AcademySettings settings,
    required double amount,
    required String method,
    required String paymentDate,
    String notes = '',
  }) {
    final cycle = student.activeCycle;
    final recipient = student.contactNameForMessage;
    final senderLabel =
        student.modality == Modality.academia
            ? settings.academyName
            : settings.ownerTeacherName;

    final buffer = StringBuffer()
      ..writeln('Hola *$recipient* 🙌, te saluda *$senderLabel*.')
      ..writeln()
      ..writeln('Confirmamos tu *comprobante de pago* para *${student.fullName}*:')
      ..writeln('• *Valor recibido:* ${CopFormatter.format(amount)}')
      ..writeln('• *Medio de pago:* $method')
      ..writeln('• *Fecha:* $paymentDate');

    if (notes.trim().isNotEmpty) {
      buffer.writeln('• *Concepto:* ${notes.trim()}');
    }

    if (cycle != null) {
      buffer.writeln(
        '• *Clases del ciclo:* ${cycle.classesTaken} de ${cycle.totalClasses} (quedan ${cycle.classesRemaining})',
      );
      if (cycle.balanceDue > 0) {
        buffer.writeln(
          '• *Saldo restante:* ${CopFormatter.format(cycle.balanceDue)}',
        );
      } else {
        buffer.writeln('• *Estado del ciclo:* ¡Al día (100% pagado)!');
      }
    }

    buffer
      ..writeln()
      ..write('¡Muchas gracias por tu pago! 🎵');

    return buffer.toString();
  }

  static Future<bool> openWhatsApp({
    required String rawPhone,
    required String message,
    String countryCode = '57',
  }) async {
    final normalized = normalizePhone(rawPhone, countryCode: countryCode);
    if (normalized.isEmpty) return false;

    final encodedMessage = Uri.encodeComponent(message);
    final uri = Uri.parse('https://wa.me/$normalized?text=$encodedMessage');

    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }
}
