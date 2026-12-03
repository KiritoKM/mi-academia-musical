import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/whatsapp_template_service.dart';
import '../../core/app_theme.dart';
import '../../view_models/app_view_model.dart';
import 'teacher_advance_modal.dart';

class TeachersScreen extends StatelessWidget {
  const TeachersScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  Future<void> _showTeacherFormDialog(
    BuildContext context, {
    Teacher? existing,
  }) async {
    final isOwner = existing?.isOwner ?? false;
    final nameController = TextEditingController(text: existing?.name ?? '');
    final phoneController = TextEditingController(text: existing?.phone ?? '');
    final instrumentsController = TextEditingController(
      text: existing?.instruments ?? 'Guitarra, Piano',
    );
    final rateController = TextEditingController(
      text: (existing?.defaultRatePerClass ?? 25000).round().toString(),
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            existing != null ? 'Editar Profesor' : 'Nuevo Profesor de Academia',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del profesor *',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Celular / WhatsApp',
                    prefixIcon: Icon(Icons.phone_android_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: instrumentsController,
                  decoration: const InputDecoration(
                    labelText: 'Instrumentos que enseña',
                    hintText: 'Ej. Técnica Vocal, Piano, Violín',
                    prefixIcon: Icon(Icons.music_note_rounded),
                  ),
                ),
                if (!isOwner) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: rateController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Pago fijo por clase dictada (COP)',
                      prefixText: r'$ ',
                      helperText:
                          'Se sumará cada vez que dicte una clase a sus alumnos',
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) return;
                final rate =
                    isOwner
                        ? 0.0
                        : (double.tryParse(rateController.text.trim()) ?? 0.0);
                await viewModel.saveTeacher(
                  id: existing?.id,
                  name: nameController.text,
                  phone: phoneController.text,
                  instruments: instrumentsController.text,
                  defaultRatePerClass: rate,
                  isOwner: isOwner,
                );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final payrolls = viewModel.teacherPayrolls;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profesores y Liquidación',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Cálculo automático por cada clase efectivamente dictada',
                    style: TextStyle(fontSize: 12.5, color: Colors.black54),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('Agregar Profe'),
              onPressed: () => _showTeacherFormDialog(context),
            ),
          ],
        ),
        const SizedBox(height: 14),

        ...payrolls.map((summary) {
          final teacher = summary.teacher;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor:
                            teacher.isOwner
                                ? const Color(0xFFE8EAF6)
                                : const Color(0xFFE0F2F1),
                        child: Icon(
                          teacher.isOwner
                              ? Icons.workspace_premium_rounded
                              : Icons.school_rounded,
                          color:
                              teacher.isOwner
                                  ? AppTheme.primaryColor
                                  : AppTheme.particularColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  teacher.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        teacher.isOwner
                                            ? const Color(0xFFE8EAF6)
                                            : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    teacher.isOwner
                                        ? 'Director / Titular'
                                        : '${CopFormatter.format(teacher.defaultRatePerClass)} / clase',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${teacher.instruments} • ${summary.assignedStudentsCount} ${summary.assignedStudentsCount == 1 ? "alumno activo" : "alumnos activos"}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed:
                            () => _showTeacherFormDialog(
                              context,
                              existing: teacher,
                            ),
                      ),
                    ],
                  ),

                  if (!teacher.isOwner) ...[
                    const Divider(height: 22),
                    Builder(
                      builder: (context) {
                        final activeMonth = viewModel.selectedPeriodMonth;
                        final monthLabel = PeriodHelper.formatMonth(
                          activeMonth,
                        );
                        final isPrepaidFull = summary.isMonthPrepaidInFull(
                          activeMonth,
                        );
                        final advanceCredit = summary
                            .remainingAdvanceCreditForMonth(activeMonth);
                        final monthAdvance = summary.advanceForMonth(
                          activeMonth,
                        );

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isPrepaidFull && monthAdvance != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F5E9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 18,
                                      color: AppTheme.successColor,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '$monthLabel pagado por adelantado (${CopFormatter.format(monthAdvance.amount)})',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.successColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (advanceCredit > 0)
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8EAF6),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.account_balance_wallet_outlined,
                                      size: 18,
                                      color: AppTheme.primaryColor,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Saldo a favor adelantado ($monthLabel): ${CopFormatter.format(advanceCredit)}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.event_available_rounded,
                                  size: 17,
                                ),
                                label: const Text('Pagar por Adelantado'),
                                onPressed:
                                    () => TeacherAdvanceModal
                                        .showTeacherAdvanceModal(
                                          context,
                                          viewModel: viewModel,
                                          teacher: teacher,
                                        ),
                              ),
                            ),
                            if (summary.advances.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              ...summary.advances.map((adv) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6F7FB),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${PeriodHelper.formatMonth(adv.periodMonth)} • ${CopFormatter.format(adv.amount)} (${adv.coversFullMonth ? "Mes completo" : "Anticipo"})',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Anular pago adelantado',
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 17,
                                        ),
                                        onPressed:
                                            () => viewModel
                                                .deleteTeacherAdvance(adv.id),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                            const SizedBox(height: 8),
                          ],
                        );
                      },
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color:
                            summary.unpaidTotalAmount > 0
                                ? const Color(0xFFFFF8E1)
                                : const Color(0xFFF3F6FA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Clases dictadas sin liquidar: ${summary.unpaidClassesCount}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Histórico ya pagado: ${CopFormatter.format(summary.paidTotalAmount)} (${summary.paidSessionsCount} clases)',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Total a pagar',
                                style: TextStyle(fontSize: 11.5),
                              ),
                              Text(
                                CopFormatter.format(summary.unpaidTotalAmount),
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      summary.unpaidTotalAmount > 0
                                          ? AppTheme.warningColor
                                          : AppTheme.successColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (summary.unpaidSessions.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Detalle de clases pendientes de pago:',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...summary.unpaidSessions.map((s) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '• ${s.sessionDate}: ${s.studentName ?? "Alumno"} (${s.instrument ?? ""})',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                              Text(
                                CopFormatter.format(s.teacherRate),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              icon: const Icon(
                                Icons.payments_outlined,
                                size: 18,
                              ),
                              label: Text(
                                'Liquidar y Pagar (${CopFormatter.format(summary.unpaidTotalAmount)})',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.successColor,
                              ),
                              onPressed: () async {
                                final paidAmount = await viewModel
                                    .settleTeacherPayroll(teacher);
                                if (context.mounted && paidAmount > 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Liquidación de ${CopFormatter.format(paidAmount)} registrada para ${teacher.name}',
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                          if (teacher.phone.trim().isNotEmpty) ...[
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              tooltip: 'Enviar comprobante por WhatsApp',
                              icon: const Icon(
                                Icons.chat_rounded,
                                color: AppTheme.whatsappColor,
                              ),
                              onPressed: () {
                                final msg =
                                    'Hola *${teacher.name}* 👋, te comparto el resumen de liquidación en *${viewModel.settings.academyName}*:\n'
                                    '• Clases dictadas a liquidar: ${summary.unpaidClassesCount}\n'
                                    '• Total a pagar: *${CopFormatter.format(summary.unpaidTotalAmount)}*';
                                WhatsAppTemplateService.openWhatsApp(
                                  rawPhone: teacher.phone,
                                  message: msg,
                                  countryCode: viewModel.settings.countryCode,
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
