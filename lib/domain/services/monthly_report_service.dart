import '../models/models.dart';

class MonthlyReportService {
  static String buildWhatsAppSummary({
    required AcademySettings settings,
    required String periodLabel,
    required FinancialSummary summary,
    required List<TeacherPayrollSummary> payrolls,
    required int activeStudentsCount,
    required int pausedStudentsCount,
  }) {
    final buffer = StringBuffer()
      ..writeln('*Cierre Financiero — ${settings.academyName}*')
      ..writeln('*Periodo:* $periodLabel')
      ..writeln()
      ..writeln('*Resumen General (COP)*')
      ..writeln('• Recaudado: ${CopFormatter.format(summary.totalIncome)}');

    if (summary.totalExtraIncome > 0) {
      buffer.writeln(
        '  (Clases: ${CopFormatter.format(summary.totalStudentPaymentsIncome)} | Otros ingresos: ${CopFormatter.format(summary.totalExtraIncome)})',
      );
    }

    buffer
      ..writeln('• Gastos: ${CopFormatter.format(summary.totalExpenses)}')
      ..writeln('• *Utilidad Neta:* ${CopFormatter.format(summary.netProfit)}')
      ..writeln(
        '• Por cobrar: ${CopFormatter.format(summary.totalPendingReceivables)}',
      )
      ..writeln()
      ..writeln('*Desglose por Modalidad*')
      ..writeln(
        '• Mi Academia: Neto ${CopFormatter.format(summary.academiaNetProfit)} '
        '(Ingresos ${CopFormatter.format(summary.academiaIncome)} | Gastos ${CopFormatter.format(summary.academiaExpenses)})',
      )
      ..writeln(
        '• Particulares: Neto ${CopFormatter.format(summary.particularNetProfit)} '
        '(Ingresos ${CopFormatter.format(summary.particularIncome)} | Gastos ${CopFormatter.format(summary.particularExpenses)})',
      )
      ..writeln()
      ..writeln(
        '• Alumnos activos: $activeStudentsCount${pausedStudentsCount > 0 ? " ($pausedStudentsCount pausados)" : ""}',
      )
      ..writeln(
        '• Liquidación pendiente a profes: ${CopFormatter.format(summary.unpaidTeachersTotal)}',
      );

    final externalPending = payrolls.where(
      (p) => !p.teacher.isOwner && p.unpaidTotalAmount > 0,
    );
    if (externalPending.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('*Profesores con saldo pendiente:*');
      for (final p in externalPending) {
        buffer.writeln(
          '• ${p.teacher.name}: ${CopFormatter.format(p.unpaidTotalAmount)} (${p.unpaidClassesCount} ${p.unpaidClassesCount == 1 ? "clase" : "clases"})',
        );
      }
    }

    return buffer.toString();
  }

  static String buildCsvReport({
    required String periodLabel,
    required List<PaymentTransaction> payments,
    required List<Expense> expenses,
    required FinancialSummary summary,
    List<ExtraIncome> extraIncomes = const [],
  }) {
    final buffer = StringBuffer()
      ..writeln('Tipo,Fecha,Concepto/Estudiante,Categoria/Metodo,Modalidad,Valor')
      ..writeln(
        'RESUMEN,$periodLabel,Total Recaudado,,General,${summary.totalIncome.round()}',
      )
      ..writeln(
        'RESUMEN,$periodLabel,Total Gastos,,General,${summary.totalExpenses.round()}',
      )
      ..writeln(
        'RESUMEN,$periodLabel,Utilidad Neta,,General,${summary.netProfit.round()}',
      );

    String escapeCsv(String v) => '"${v.replaceAll('"', '""')}"';

    for (final p in payments) {
      buffer.writeln(
        'Ingreso,${p.paymentDate},${escapeCsv(p.studentName ?? "Estudiante")},${escapeCsv(p.method)},,${p.amount.round()}',
      );
    }
    for (final inc in extraIncomes) {
      buffer.writeln(
        'Ingreso Extra,${inc.incomeDate},${escapeCsv(inc.description)},${escapeCsv("${inc.category} (${inc.paymentMethod})")},${inc.modality.label},${inc.amount.round()}',
      );
    }
    for (final e in expenses) {
      buffer.writeln(
        'Gasto,${e.expenseDate},${escapeCsv(e.description)},${escapeCsv("${e.category} (${e.paymentMethod})")},${e.modality.label},${e.amount.round()}',
      );
    }

    return buffer.toString();
  }
}
