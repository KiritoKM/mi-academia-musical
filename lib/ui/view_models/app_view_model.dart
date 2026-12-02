import 'package:flutter/foundation.dart';
import '../../data/repositories/music_academy_repository.dart';
import '../../domain/models/models.dart';

class AppViewModel extends ChangeNotifier {
  AppViewModel({required MusicAcademyRepository repository})
    : _repository = repository; // ignore: prefer_initializing_formals

  final MusicAcademyRepository _repository;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  AcademySettings _settings = AcademySettings.defaults();
  AcademySettings get settings => _settings;

  bool _isInGuidedTutorial = false;
  bool get isInGuidedTutorial => _isInGuidedTutorial;

  int _tutorialStep = 0;
  int get tutorialStep => _tutorialStep;

  /// Verdadero cuando es la primera vez que se abre la app y aún no se ha configurado
  /// el perfil inicial ni se ha iniciado el recorrido guiado.
  bool get needsInitialSetup =>
      !_settings.onboardingCompleted && !_isInGuidedTutorial;

  List<Teacher> _teachers = const [];
  List<Teacher> get teachers => _teachers;

  List<Student> _students = const [];
  List<Student> get students => _students;

  List<ScheduleSlot> _scheduleSlots = const [];
  List<ScheduleSlot> get scheduleSlots => _scheduleSlots;

  List<TeacherPayrollSummary> _teacherPayrolls = const [];
  List<TeacherPayrollSummary> get teacherPayrolls => _teacherPayrolls;

  List<Expense> _expenses = const [];
  List<Expense> get expenses => _expenses;

  List<PaymentTransaction> _allPayments = const [];
  List<PaymentTransaction> get allPayments => _allPayments;

  List<ClassSession> _recentSessions = const [];
  List<ClassSession> get recentSessions => _recentSessions;

  FinancialSummary _financialSummary = const FinancialSummary(
    academiaIncome: 0,
    particularIncome: 0,
    academiaPendingReceivables: 0,
    particularPendingReceivables: 0,
    academiaExpenses: 0,
    particularExpenses: 0,
    unpaidTeachersTotal: 0,
  );
  FinancialSummary get financialSummary => _financialSummary;

  // Filtros globales y de la lista de estudiantes
  Modality? _modalityFilter;
  Modality? get modalityFilter => _modalityFilter;

  PaymentStatus? _paymentFilter;
  PaymentStatus? get paymentFilter => _paymentFilter;

  int? _teacherFilterId;
  int? get teacherFilterId => _teacherFilterId;

  bool _onlyLowClassesFilter = false;
  bool get onlyLowClassesFilter => _onlyLowClassesFilter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  void setModalityFilter(Modality? modality) {
    _modalityFilter = modality;
    notifyListeners();
  }

  void setPaymentFilter(PaymentStatus? status) {
    _paymentFilter = status;
    notifyListeners();
  }

  void setTeacherFilter(int? teacherId) {
    _teacherFilterId = teacherId;
    notifyListeners();
  }

  void setOnlyLowClassesFilter(bool value) {
    _onlyLowClassesFilter = value;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearStudentFilters() {
    _paymentFilter = null;
    _teacherFilterId = null;
    _onlyLowClassesFilter = false;
    _searchQuery = '';
    notifyListeners();
  }

  List<Student> get contextStudents {
    if (_modalityFilter == null) return _students;
    return _students.where((s) => s.modality == _modalityFilter).toList();
  }

  List<Student> get filteredStudents {
    final query = _searchQuery.trim().toLowerCase();
    return _students.where((s) {
      if (_modalityFilter != null && s.modality != _modalityFilter) {
        return false;
      }
      if (_paymentFilter != null && s.paymentStatus != _paymentFilter) {
        return false;
      }
      if (_teacherFilterId != null && s.teacherId != _teacherFilterId) {
        return false;
      }
      if (_onlyLowClassesFilter && s.classesRemaining > 1) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchName = s.fullName.toLowerCase().contains(query);
        final matchGuardian = s.guardianName.toLowerCase().contains(query);
        final matchInstrument = s.instrument.toLowerCase().contains(query);
        final matchTeacher =
            (s.teacherName ?? '').toLowerCase().contains(query);
        if (!matchName && !matchGuardian && !matchInstrument && !matchTeacher) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  List<Student> get studentsUpToDate =>
      contextStudents
          .where((s) => s.paymentStatus == PaymentStatus.alDia)
          .toList();

  List<Student> get studentsWithPartialPayment =>
      contextStudents
          .where((s) => s.paymentStatus == PaymentStatus.abonoParcial)
          .toList();

  List<Student> get studentsWithPendingPayment =>
      contextStudents
          .where((s) => s.paymentStatus == PaymentStatus.pendiente)
          .toList();

  List<Student> get studentsWithAnyDebt =>
      contextStudents.where((s) => s.balanceDue > 0).toList();

  List<Student> get studentsLowOnClasses =>
      contextStudents.where((s) => s.classesRemaining <= 1).toList();

  double get contextPendingReceivables =>
      contextStudents.fold(0.0, (sum, s) => sum + s.balanceDue);

  List<ScheduleSlot> slotsForDay(int dayOfWeek) {
    return _scheduleSlots.where((slot) {
      if (slot.dayOfWeek != dayOfWeek) return false;
      if (_modalityFilter != null && slot.modality != _modalityFilter) {
        return false;
      }
      if (_teacherFilterId != null && slot.teacherId != _teacherFilterId) {
        return false;
      }
      return true;
    }).toList();
  }

  Student? findStudentById(int id) {
    for (final s in _students) {
      if (s.id == id) return s;
    }
    return null;
  }

  Teacher? findTeacherById(int id) {
    for (final t in _teachers) {
      if (t.id == id) return t;
    }
    return null;
  }

  bool _initialLoadCompleted = false;

  Future<void> loadAll() async {
    if (!_initialLoadCompleted) {
      _isLoading = true;
      notifyListeners();
    }

    try {
      final results = await Future.wait<Object>([
        _repository.getSettings(),
        _repository.getTeachers(),
        _repository.getStudents(),
        _repository.getScheduleSlots(),
        _repository.getTeacherPayrollSummaries(),
        _repository.getExpenses(),
        _repository.getAllPayments(),
        _repository.getRecentSessions(limit: 40),
        _repository.getFinancialSummary(),
      ]);

      _settings = results[0] as AcademySettings;
      _teachers = results[1] as List<Teacher>;
      _students = results[2] as List<Student>;
      _scheduleSlots = results[3] as List<ScheduleSlot>;
      _teacherPayrolls = results[4] as List<TeacherPayrollSummary>;
      _expenses = results[5] as List<Expense>;
      _allPayments = results[6] as List<PaymentTransaction>;
      _recentSessions = results[7] as List<ClassSession>;
      _financialSummary = results[8] as FinancialSummary;
    } finally {
      _initialLoadCompleted = true;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateSettings(AcademySettings newSettings) async {
    await _repository.updateSettings(newSettings);
    await loadAll();
  }

  Future<void> saveTeacher({
    int? id,
    required String name,
    required String phone,
    required String instruments,
    required double defaultRatePerClass,
    bool isOwner = false,
  }) async {
    await _repository.saveTeacher(
      id: id,
      name: name,
      phone: phone,
      instruments: instruments,
      defaultRatePerClass: defaultRatePerClass,
      isOwner: isOwner,
    );
    await loadAll();
  }

  Future<void> deactivateTeacher(int teacherId) async {
    await _repository.deactivateTeacher(teacherId);
    await loadAll();
  }

  Future<int> createStudent({
    required String fullName,
    required String phone,
    required String guardianName,
    required String guardianPhone,
    required Modality modality,
    required String instrument,
    required int teacherId,
    required BillingType billingType,
    required int packSize,
    required double price,
    double? customTeacherRate,
    required String generalNotes,
    required String initialCycleTitle,
    double initialPaymentAmount = 0,
    String initialPaymentMethod = 'Nequi',
    int? scheduleDayOfWeek,
    String? scheduleStartTime,
    int scheduleDurationMinutes = 60,
    String? scheduleRoom,
  }) async {
    final id = await _repository.createStudent(
      fullName: fullName,
      phone: phone,
      guardianName: guardianName,
      guardianPhone: guardianPhone,
      modality: modality,
      instrument: instrument,
      teacherId: teacherId,
      billingType: billingType,
      packSize: packSize,
      price: price,
      customTeacherRate: customTeacherRate,
      generalNotes: generalNotes,
      initialCycleTitle: initialCycleTitle,
      initialPaymentAmount: initialPaymentAmount,
      initialPaymentMethod: initialPaymentMethod,
      scheduleDayOfWeek: scheduleDayOfWeek,
      scheduleStartTime: scheduleStartTime,
      scheduleDurationMinutes: scheduleDurationMinutes,
      scheduleRoom: scheduleRoom,
    );
    await loadAll();
    return id;
  }

  Future<void> updateStudent({
    required int studentId,
    required String fullName,
    required String phone,
    required String guardianName,
    required String guardianPhone,
    required Modality modality,
    required String instrument,
    required int teacherId,
    required BillingType defaultBillingType,
    required int defaultPackSize,
    required double defaultPrice,
    double? customTeacherRate,
    required String generalNotes,
    bool updateCurrentCycleTotals = false,
  }) async {
    await _repository.updateStudent(
      studentId: studentId,
      fullName: fullName,
      phone: phone,
      guardianName: guardianName,
      guardianPhone: guardianPhone,
      modality: modality,
      instrument: instrument,
      teacherId: teacherId,
      defaultBillingType: defaultBillingType,
      defaultPackSize: defaultPackSize,
      defaultPrice: defaultPrice,
      customTeacherRate: customTeacherRate,
      generalNotes: generalNotes,
      updateCurrentCycleTotals: updateCurrentCycleTotals,
    );
    await loadAll();
  }

  Future<void> deleteStudent(int studentId) async {
    await _repository.deleteStudent(studentId);
    await loadAll();
  }

  Future<void> startNewBillingCycle({
    required int studentId,
    required String title,
    required BillingType billingType,
    required int totalClasses,
    required double totalPrice,
    double initialPayment = 0,
    String paymentMethod = 'Nequi',
    String paymentNotes = '',
  }) async {
    await _repository.startNewBillingCycle(
      studentId: studentId,
      title: title,
      billingType: billingType,
      totalClasses: totalClasses,
      totalPrice: totalPrice,
      initialPayment: initialPayment,
      paymentMethod: paymentMethod,
      paymentNotes: paymentNotes,
    );
    await loadAll();
  }

  Future<void> recordPayment({
    required int cycleId,
    required int studentId,
    required double amount,
    required String method,
    required String notes,
    String? paymentDate,
  }) async {
    await _repository.recordPayment(
      cycleId: cycleId,
      studentId: studentId,
      amount: amount,
      method: method,
      notes: notes,
      paymentDate: paymentDate,
    );
    await loadAll();
  }

  Future<void> deletePayment(int paymentId, int cycleId) async {
    await _repository.deletePayment(paymentId, cycleId);
    await loadAll();
  }

  Future<void> recordClassSession({
    required int cycleId,
    required int studentId,
    required int teacherId,
    required AttendanceStatus status,
    bool? countsAsTakenOverride,
    required String topicNotes,
    required String homework,
    double? teacherRateOverride,
    String? sessionDate,
  }) async {
    await _repository.recordClassSession(
      cycleId: cycleId,
      studentId: studentId,
      teacherId: teacherId,
      status: status,
      countsAsTakenOverride: countsAsTakenOverride,
      topicNotes: topicNotes,
      homework: homework,
      teacherRateOverride: teacherRateOverride,
      sessionDate: sessionDate,
    );
    await loadAll();
  }

  Future<void> deleteClassSession(int sessionId, int cycleId) async {
    await _repository.deleteClassSession(sessionId, cycleId);
    await loadAll();
  }

  Future<List<BillingCycle>> getStudentCycles(int studentId) =>
      _repository.getStudentCycles(studentId);

  Future<List<PaymentTransaction>> getStudentPayments(int studentId) =>
      _repository.getStudentPayments(studentId);

  Future<List<ClassSession>> getStudentSessions(int studentId) =>
      _repository.getStudentSessions(studentId);

  Future<List<ScheduleSlot>> getStudentScheduleSlots(int studentId) =>
      _repository.getScheduleSlots(studentId: studentId);

  Future<void> addScheduleSlot({
    required int studentId,
    required int teacherId,
    required int dayOfWeek,
    required String startTime,
    int durationMinutes = 60,
    required String room,
  }) async {
    await _repository.addScheduleSlot(
      studentId: studentId,
      teacherId: teacherId,
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      durationMinutes: durationMinutes,
      room: room,
    );
    await loadAll();
  }

  Future<void> deleteScheduleSlot(int slotId) async {
    await _repository.deleteScheduleSlot(slotId);
    await loadAll();
  }

  Future<double> settleTeacherPayroll(Teacher teacher) async {
    final amount = await _repository.settleTeacherUnpaidSessions(teacher);
    await loadAll();
    return amount;
  }

  Future<void> addExpense({
    required String category,
    required String description,
    required double amount,
    required Modality modality,
    String? expenseDate,
  }) async {
    await _repository.addExpense(
      category: category,
      description: description,
      amount: amount,
      modality: modality,
      expenseDate: expenseDate,
    );
    await loadAll();
  }

  Future<void> deleteExpense(int expenseId) async {
    await _repository.deleteExpense(expenseId);
    await loadAll();
  }

  Future<String> exportBackupJson() => _repository.exportBackupJson();

  Future<void> importBackupJson(String jsonString) async {
    await _repository.importBackupJson(jsonString);
    await loadAll();
  }

  /// Guarda los datos iniciales del usuario/academia y activa el recorrido guiado
  /// paso a paso sobre los datos de prueba para que conozca cada módulo.
  Future<void> saveProfileAndStartGuidedTutorial(
    AcademySettings configuredSettings, {
    String? ownerInstruments,
  }) async {
    await _repository.updateSettings(
      configuredSettings.copyWith(onboardingCompleted: false),
      ownerInstruments: ownerInstruments,
    );
    await _repository.ensureDemoDataLoaded();
    _isInGuidedTutorial = true;
    _tutorialStep = 0;
    _modalityFilter = null;
    _paymentFilter = null;
    _teacherFilterId = null;
    _onlyLowClassesFilter = false;
    _searchQuery = '';
    await loadAll();
  }

  void setTutorialStep(int step, {bool notify = true}) {
    final clamped = step.clamp(0, 4);
    if (_tutorialStep == clamped) return;
    _tutorialStep = clamped;
    if (notify) {
      notifyListeners();
    }
  }

  /// Finaliza el tutorial guiado (o salta directamente desde la bienvenida),
  /// borra todos los datos de ejemplo y deja la app en cero con el perfil del administrador.
  Future<void> finishTutorialAndStartClean({
    AcademySettings? configuredSettings,
    String? ownerInstruments,
  }) async {
    if (configuredSettings != null) {
      await _repository.updateSettings(
        configuredSettings.copyWith(onboardingCompleted: true),
        ownerInstruments: ownerInstruments,
      );
    }
    await _repository.clearDemoDataAndCompleteOnboarding();
    _isInGuidedTutorial = false;
    _tutorialStep = 0;
    _modalityFilter = null;
    _paymentFilter = null;
    _teacherFilterId = null;
    _onlyLowClassesFilter = false;
    _searchQuery = '';
    await loadAll();
  }
}
