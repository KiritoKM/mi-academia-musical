import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/whatsapp_template_service.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/academy_card.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../core/widgets/brand_icons.dart';
import '../../core/widgets/status_pill.dart';
import '../../view_models/app_view_model.dart';
import 'teacher_advance_modal.dart';

class TeachersScreen extends StatefulWidget {
  const TeachersScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  static Future<void> showTeacherFormModal(
    BuildContext context, {
    required AppViewModel viewModel,
    Teacher? existing,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _TeacherFormSheet(
        viewModel: viewModel,
        existing: existing,
      ),
    );
  }

  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeacherFormSheet extends StatefulWidget {
  const _TeacherFormSheet({required this.viewModel, this.existing});

  final AppViewModel viewModel;
  final Teacher? existing;

  @override
  State<_TeacherFormSheet> createState() => _TeacherFormSheetState();
}

class _TeacherFormSheetState extends State<_TeacherFormSheet> {
  late final bool _isOwner;
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _instrumentsController;
  late final TextEditingController _rateController;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _isOwner = existing?.isOwner ?? false;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _phoneController = TextEditingController(text: existing?.phone ?? '');
    _instrumentsController = TextEditingController(
      text: existing?.instruments ?? 'Guitarra, Piano',
    );
    _rateController = TextEditingController(
      text: (existing?.defaultRatePerClass ?? 25000).round().toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _instrumentsController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title:
          widget.existing != null
              ? 'Editar Profesor'
              : 'Nuevo Profesor de Academia',
      subtitle:
          _isOwner
              ? 'Perfil del profesor titular'
              : 'Tarifa automática por clase dictada',
      icon:
          _isOwner
              ? Icons.workspace_premium_rounded
              : Icons.school_rounded,
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: const Icon(Icons.save_outlined),
          label: const Text('Guardar Profesor'),
          onPressed: () async {
            if (_nameController.text.trim().isEmpty) return;
            final rate =
                _isOwner
                    ? 0.0
                    : (double.tryParse(_rateController.text.trim()) ?? 0.0);
            await widget.viewModel.saveTeacher(
              id: widget.existing?.id,
              name: _nameController.text,
              phone: _phoneController.text,
              instruments: _instrumentsController.text,
              defaultRatePerClass: rate,
              isOwner: _isOwner,
            );
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      child: Column(
        children: [
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nombre del profesor *',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Celular / WhatsApp',
              prefixIcon: Icon(Icons.phone_android_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _instrumentsController,
            decoration: const InputDecoration(
              labelText: 'Instrumentos que enseña',
              hintText: 'Ej. Técnica Vocal, Piano, Violín',
              prefixIcon: Icon(Icons.music_note_rounded),
            ),
          ),
          if (!_isOwner) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _rateController,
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
    );
  }
}

class _TeachersScreenState extends State<TeachersScreen> {
  final Set<int> _expandedTeachers = {};

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final payrolls = widget.viewModel.teacherPayrolls;
    final totalPending = widget.viewModel.financialSummary.unpaidTeachersTotal;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // Encabezado compacto con resumen de nómina pendiente
        AcademyCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Nómina pendiente (${PeriodHelper.formatMonth(widget.viewModel.selectedPeriodMonth)})',
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CopFormatter.format(totalPending),
                      style: AppTheme.tabular(
                        TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: totalPending > 0 ? c.warning : c.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                totalPending > 0
                    ? Icons.pending_actions_rounded
                    : Icons.verified_rounded,
                color: totalPending > 0 ? c.warning : c.success,
                size: 24,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        ...payrolls.map((summary) {
          final teacher = summary.teacher;
          final isExpanded = _expandedTeachers.contains(teacher.id);
          final activeMonth = widget.viewModel.selectedPeriodMonth;
          final monthLabel = PeriodHelper.formatMonth(activeMonth);
          final isPrepaidFull = summary.isMonthPrepaidInFull(activeMonth);
          final advanceCredit = summary.remainingAdvanceCreditForMonth(
            activeMonth,
          );
          final monthAdvance = summary.advanceForMonth(activeMonth);

          return AcademyCard(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cabecera del profesor
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor:
                          teacher.isOwner
                              ? c.academiaContainer
                              : c.particularContainer,
                      child: Icon(
                        teacher.isOwner
                            ? Icons.workspace_premium_rounded
                            : Icons.school_rounded,
                        size: 20,
                        color: teacher.isOwner ? c.academia : c.particular,
                      ),
                    ),
                    const SizedBox(width: 11),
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
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              StatusPill(
                                label:
                                    teacher.isOwner
                                        ? 'Director / Titular'
                                        : '${CopFormatter.format(teacher.defaultRatePerClass)}/clase',
                                foregroundColor:
                                    teacher.isOwner
                                        ? c.academia
                                        : c.textSecondary,
                                backgroundColor:
                                    teacher.isOwner
                                        ? c.academiaContainer
                                        : c.surfaceSubtle,
                                fontSize: 11,
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${teacher.instruments} • ${summary.assignedStudentsCount} ${summary.assignedStudentsCount == 1 ? "alumno" : "alumnos"}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Editar profesor',
                      icon: const Icon(Icons.edit_outlined, size: 19),
                      onPressed:
                          () => TeachersScreen.showTeacherFormModal(
                            context,
                            viewModel: widget.viewModel,
                            existing: teacher,
                          ),
                    ),
                  ],
                ),

                if (!teacher.isOwner) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 10),

                  if (isPrepaidFull && monthAdvance != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StatusPill(
                        icon: Icons.verified_rounded,
                        label:
                            '$monthLabel pagado por adelantado (${CopFormatter.format(monthAdvance.amount)})',
                        foregroundColor: c.success,
                        backgroundColor: c.successContainer,
                      ),
                    )
                  else if (advanceCredit > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StatusPill(
                        icon: Icons.account_balance_wallet_outlined,
                        label:
                            'Saldo adelantado ($monthLabel): ${CopFormatter.format(advanceCredit)}',
                        foregroundColor: c.academia,
                        backgroundColor: c.academiaContainer,
                      ),
                    ),

                  // Resumen numérico claro sin cajas anidadas
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sin liquidar: ${summary.unpaidClassesCount} ${summary.unpaidClassesCount == 1 ? "clase" : "clases"}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'Histórico pagado: ${CopFormatter.format(summary.paidTotalAmount)}',
                              style: AppTheme.tabular(
                                TextStyle(
                                  fontSize: 11.5,
                                  color: c.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Total a pagar',
                            style: TextStyle(
                              fontSize: 11,
                              color: c.textSecondary,
                            ),
                          ),
                          Text(
                            CopFormatter.format(summary.unpaidTotalAmount),
                            style: AppTheme.tabular(
                              TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color:
                                    summary.unpaidTotalAmount > 0
                                        ? c.warning
                                        : c.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  if (summary.unpaidSessions.isNotEmpty ||
                      summary.advances.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        setState(() {
                          if (isExpanded) {
                            _expandedTeachers.remove(teacher.id);
                          } else {
                            _expandedTeachers.add(teacher.id);
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              isExpanded
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              size: 19,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                isExpanded
                                    ? 'Ocultar detalle'
                                    : 'Ver detalle (${summary.unpaidSessions.length} ${summary.unpaidSessions.length == 1 ? "clase" : "clases"}${summary.advances.isNotEmpty ? ", ${summary.advances.length} ${summary.advances.length == 1 ? "adelanto" : "adelantos"}" : ""})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child:
                          isExpanded
                              ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (summary.advances.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    ...summary.advances.map((adv) {
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 4,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Adelanto ${PeriodHelper.formatMonth(adv.periodMonth)}: ${CopFormatter.format(adv.amount)}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: c.textSecondary,
                                                ),
                                              ),
                                            ),
                                            IconButton(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              tooltip: 'Anular adelanto',
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                size: 16,
                                              ),
                                              onPressed:
                                                  () => widget.viewModel
                                                      .deleteTeacherAdvance(
                                                        adv.id,
                                                      ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                  if (summary.unpaidSessions.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    ...summary.unpaidSessions.map((s) {
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 3,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${s.sessionDate} • ${s.studentName ?? "Alumno"} (${s.instrument ?? ""})',
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              CopFormatter.format(
                                                s.teacherRate,
                                              ),
                                              style: AppTheme.tabular(
                                                const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ],
                              )
                              : const SizedBox.shrink(),
                    ),
                  ],

                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.event_available_rounded, size: 16),
                        label: const Text('Pagar por Adelantado'),
                        onPressed:
                            () => TeacherAdvanceModal.showTeacherAdvanceModal(
                              context,
                              viewModel: widget.viewModel,
                              teacher: teacher,
                            ),
                      ),
                      if (summary.unpaidSessions.isNotEmpty)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: c.success,
                            foregroundColor: Colors.white,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.payments_outlined, size: 17),
                          label: Text(
                            'Liquidar (${CopFormatter.format(summary.unpaidTotalAmount)})',
                          ),
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            final paidAmount = await widget.viewModel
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
                      if (teacher.phone.trim().isNotEmpty &&
                          summary.unpaidSessions.isNotEmpty)
                        IconButton.filledTonal(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Enviar resumen por WhatsApp',
                          icon: const WhatsAppBrandIcon(size: 19),
                          onPressed: () {
                            final msg =
                                'Hola *${teacher.name}*, te comparto el resumen de liquidación en *${widget.viewModel.settings.academyName}*:\n'
                                '• Clases dictadas a liquidar: ${summary.unpaidClassesCount}\n'
                                '• Total a pagar: *${CopFormatter.format(summary.unpaidTotalAmount)}*';
                            WhatsAppTemplateService.openWhatsApp(
                              rawPhone: teacher.phone,
                              message: msg,
                              countryCode:
                                  widget.viewModel.settings.countryCode,
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }
}
