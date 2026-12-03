import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/whatsapp_template_service.dart';
import '../../view_models/app_view_model.dart';
import 'academy_settings_modal.dart';
import 'add_schedule_modal.dart';
import 'new_cycle_modal.dart';
import 'record_class_modal.dart';
import 'record_payment_modal.dart';
import 'student_form_modal.dart';
import 'whatsapp_modal.dart';

class ActionModals {
  static Future<void> showRecordClassModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
  }) =>
      RecordClassModal.show(context, viewModel: viewModel, student: student);

  static Future<void> showRecordPaymentModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
    PaymentTransaction? existingPayment,
  }) => RecordPaymentModal.show(
    context,
    viewModel: viewModel,
    student: student,
    existingPayment: existingPayment,
  );

  static Future<void> showWhatsAppModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
    ClassSession? latestSession,
    WhatsAppTemplateType? initialType,
    double? initialAmount,
    String? initialMethod,
    String? initialPaymentDate,
    String? initialNotes,
  }) => WhatsAppModal.show(
    context,
    viewModel: viewModel,
    student: student,
    latestSession: latestSession,
    initialType: initialType,
    initialAmount: initialAmount,
    initialMethod: initialMethod,
    initialPaymentDate: initialPaymentDate,
    initialNotes: initialNotes,
  );

  static Future<void> showNewCycleModal(
    BuildContext context, {
    required AppViewModel viewModel,
    required Student student,
  }) => NewCycleModal.show(context, viewModel: viewModel, student: student);

  static Future<void> showStudentFormModal(
    BuildContext context, {
    required AppViewModel viewModel,
    Student? existingStudent,
  }) => StudentFormModal.show(
    context,
    viewModel: viewModel,
    existingStudent: existingStudent,
  );

  static Future<void> showAcademySettingsModal(
    BuildContext context, {
    required AppViewModel viewModel,
  }) => AcademySettingsModal.show(context, viewModel: viewModel);

  static Future<void> showAddScheduleModal(
    BuildContext context, {
    required AppViewModel viewModel,
    Student? preselectedStudent,
    int? initialDayOfWeek,
  }) => AddScheduleModal.show(
    context,
    viewModel: viewModel,
    preselectedStudent: preselectedStudent,
    initialDayOfWeek: initialDayOfWeek,
  );
}
