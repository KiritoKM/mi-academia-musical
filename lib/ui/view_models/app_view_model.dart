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

  List<Room> _rooms = const [];
  List<Room> get rooms => _rooms;

  List<Student> _students = const [];
  List<Student> get students => _students;

  List<Student> _pausedStudents = const [];
  List<Student> get pausedStudents => _pausedStudents;

  List<ClassSchedule> _classSchedules = const [];
  List<ClassSchedule> get classSchedules => _classSchedules;

  List<ScheduleSlot> get scheduleSlots => [
    for (final sched in _classSchedules)
      for (final enr in sched.enrollments)
        ScheduleSlot(
          id: enr.id,
          studentId: enr.studentId,
          teacherId: sched.teacherId,
          dayOfWeek: sched.dayOfWeek,
          startTime: sched.startTime,
          durationMinutes: sched.durationMinutes,
          room: sched.roomName,
          studentName: enr.studentName,
          instrument:
              enr.instrument.isNotEmpty ? enr.instrument : sched.instrument,
          modality: enr.modality,
          teacherName: sched.teacherName,
        ),
  ];

  List<MonthlyFinancePoint> _monthlyFinanceSeries = const [];
  List<MonthlyFinancePoint> get monthlyFinanceSeries => _monthlyFinanceSeries;

  bool _showPausedStudents = false;
  bool get showPausedStudents => _showPausedStudents;

  List<Student>? _cachedContextStudents;
  List<Student>? _cachedFilteredStudents;

  void _invalidateDerivedCaches() {
    _cachedContextStudents = null;
    _cachedFilteredStudents = null;
  }

  String _selectedPeriodMonth = PeriodHelper.currentMonthIso();
  String get selectedPeriodMonth => _selectedPeriodMonth;

  List<BillingCycle> _selectedMonthCycles = const [];
  List<BillingCycle> get selectedMonthCycles => _selectedMonthCycles;

  String? _financeMonthFilter;
  String? get financeMonthFilter => _financeMonthFilter;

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

  String? _instrumentFilter;
  String? get instrumentFilter => _instrumentFilter;

  bool _onlyScholarshipFilter = false;
  bool get onlyScholarshipFilter => _onlyScholarshipFilter;

  bool _groupStudentsByInstrument = false;
  bool get groupStudentsByInstrument => _groupStudentsByInstrument;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String get themeModeKey => _settings.themeMode;

  int get activeStudentFiltersCount {
    int count = 0;
    if (_modalityFilter != null) count++;
    if (_paymentFilter != null) count++;
    if (_teacherFilterId != null) count++;
    if (_onlyLowClassesFilter) count++;
    if (_instrumentFilter != null) count++;
    if (_onlyScholarshipFilter) count++;
    return count;
  }

  Future<void> setThemeMode(String mode) async {
    if (_settings.themeMode == mode) return;
    _settings = _settings.copyWith(themeMode: mode);
    notifyListeners();
    await _repository.updateSettings(_settings);
  }

  void setModalityFilter(Modality? modality) {
    _modalityFilter = modality;
    _invalidateDerivedCaches();
    notifyListeners();
  }

  void setPaymentFilter(PaymentStatus? status) {
    _paymentFilter = status;
    _invalidateDerivedCaches();
    notifyListeners();
  }

  void setTeacherFilter(int? teacherId) {
    _teacherFilterId = teacherId;
    _invalidateDerivedCaches();
    notifyListeners();
  }

  void setOnlyLowClassesFilter(bool value) {
    _onlyLowClassesFilter = value;
    _invalidateDerivedCaches();
    notifyListeners();
  }

  void setInstrumentFilter(String? instrument) {
    _instrumentFilter = instrument;
    _invalidateDerivedCaches();
    notifyListeners();
  }

  void setOnlyScholarshipFilter(bool value) {
    _onlyScholarshipFilter = value;
    _invalidateDerivedCaches();
    notifyListeners();
  }

  void setShowPausedStudents(bool value) {
    _showPausedStudents = value;
    _invalidateDerivedCaches();
    notifyListeners();
  }

  void setGroupStudentsByInstrument(bool value) {
    _groupStudentsByInstrument = value;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _invalidateDerivedCaches();
    notifyListeners();
  }

  void clearStudentFilters() {
    _paymentFilter = null;
    _teacherFilterId = null;
    _onlyLowClassesFilter = false;
    _instrumentFilter = null;
    _onlyScholarshipFilter = false;
    _showPausedStudents = false;
    _searchQuery = '';
    _invalidateDerivedCaches();
    notifyListeners();
  }

  Future<void> setSelectedPeriodMonth(String periodMonth) async {
    if (_selectedPeriodMonth == periodMonth) return;
    _selectedPeriodMonth = periodMonth;
    _selectedMonthCycles = await _repository.getCyclesForMonth(periodMonth);
    notifyListeners();
  }

  Future<void> shiftSelectedPeriodMonth(int delta) {
    return setSelectedPeriodMonth(
      PeriodHelper.addMonths(_selectedPeriodMonth, delta),
    );
  }

  Future<void> setFinanceMonthFilter(String? periodMonth) async {
    _financeMonthFilter = periodMonth;
    _financialSummary = await _repository.getFinancialSummary(
      periodMonth: _financeMonthFilter,
    );
    notifyListeners();
  }

  List<String> get activeInstruments {
    final set = <String>{};
    for (final s in contextStudents) {
      set.addAll(s.instrumentList);
    }
    final list = set.toList()..sort();
    return list;
  }

  List<Student> get contextStudents {
    return _cachedContextStudents ??=
        _modalityFilter == null
            ? _students
            : _students.where((s) => s.modality == _modalityFilter).toList();
  }

  List<Student> get filteredStudents {
    if (_cachedFilteredStudents != null) return _cachedFilteredStudents!;
    final source = _showPausedStudents ? _pausedStudents : _students;
    final query = _searchQuery.trim().toLowerCase();
    return _cachedFilteredStudents =
        source.where((s) {
          if (_modalityFilter != null && s.modality != _modalityFilter) {
            return false;
          }
          if (_paymentFilter != null && s.paymentStatus != _paymentFilter) {
            return false;
          }
          if (_teacherFilterId != null && s.teacherId != _teacherFilterId) {
            final teachesAny = s.enrolledInstruments.any(
              (i) => i.teacherId == _teacherFilterId,
            );
            if (!teachesAny) return false;
          }
          if (_onlyLowClassesFilter && s.classesRemaining > 1) {
            return false;
          }
          if (_onlyScholarshipFilter && !s.isScholarship) {
            return false;
          }
          if (_instrumentFilter != null &&
              !s.instrumentList.contains(_instrumentFilter)) {
            return false;
          }
          if (query.isNotEmpty) {
            final matchName = s.fullName.toLowerCase().contains(query);
            final matchGuardian = s.guardianName.toLowerCase().contains(query);
            final matchInstrument = s.instrumentsSummary.toLowerCase().contains(
              query,
            );
            final matchTeacher =
                (s.teacherName ?? '').toLowerCase().contains(query);
            if (!matchName &&
                !matchGuardian &&
                !matchInstrument &&
                !matchTeacher) {
              return false;
            }
          }
          return true;
        }).toList();
  }

  Map<String, List<Student>> get studentsGroupedByInstrument {
    final grouped = <String, List<Student>>{};
    for (final student in filteredStudents) {
      for (final inst in student.instrumentList) {
        grouped.putIfAbsent(inst, () => []).add(student);
      }
    }
    final sortedKeys = grouped.keys.toList()..sort();
    return {for (final key in sortedKeys) key: grouped[key]!};
  }

  BillingCycle? cycleForStudentInMonth(int studentId, String periodMonth) {
    for (final c in _selectedMonthCycles) {
      if (c.studentId == studentId && c.resolvedPeriodMonth == periodMonth) {
        return c;
      }
    }
    return null;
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

  List<ClassSchedule> classSchedulesForDay(int dayOfWeek) {
    return _classSchedules.where((sched) {
      if (sched.dayOfWeek != dayOfWeek) return false;
      if (_teacherFilterId != null && sched.teacherId != _teacherFilterId) {
        return false;
      }
      if (_modalityFilter != null && sched.enrollments.isNotEmpty) {
        final matchesModality = sched.enrollments.any(
          (e) => e.modality == _modalityFilter,
        );
        if (!matchesModality) return false;
      }
      return true;
    }).toList();
  }

  List<ScheduleConflict> findScheduleConflicts({
    required int dayOfWeek,
    required String startTime,
    required int durationMinutes,
    required int teacherId,
    required String roomName,
    int? excludeScheduleId,
  }) {
    int? toMinutes(String hhmm) {
      final parts = hhmm.trim().split(':');
      if (parts.length != 2) return null;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) return null;
      return h * 60 + m;
    }

    final startA = toMinutes(startTime);
    if (startA == null) return const [];
    final endA = startA + durationMinutes;
    final normRoom = roomName.trim().toLowerCase();

    final conflicts = <ScheduleConflict>[];
    for (final s in _classSchedules) {
      if (s.dayOfWeek != dayOfWeek) continue;
      if (excludeScheduleId != null && s.id == excludeScheduleId) continue;

      final startB = toMinutes(s.startTime);
      if (startB == null) continue;
      final endB = startB + s.durationMinutes;
      final overlaps = startA < endB && startB < endA;
      if (!overlaps) continue;

      final sameTeacher = s.teacherId == teacherId;
      final sameRoom =
          normRoom.isNotEmpty && s.roomName.trim().toLowerCase() == normRoom;

      if (sameTeacher && sameRoom) {
        conflicts.add(
          ScheduleConflict(
            reason:
                '${s.teacherName ?? "Profe"} y ${s.roomName} ya tienen "${s.displayTitle}" (${s.timeRangeLabel})',
            existing: s,
          ),
        );
      } else if (sameTeacher) {
        conflicts.add(
          ScheduleConflict(
            reason:
                '${s.teacherName ?? "El profesor"} ya dicta "${s.displayTitle}" de ${s.timeRangeLabel}',
            existing: s,
          ),
        );
      } else if (sameRoom) {
        conflicts.add(
          ScheduleConflict(
            reason:
                'El salón ${s.roomName} ya está ocupado (${s.timeRangeLabel} • ${s.displayTitle})',
            existing: s,
          ),
        );
      }
    }
    return conflicts;
  }

  Student? findStudentById(int id) {
    for (final s in _students) {
      if (s.id == id) return s;
    }
    for (final s in _pausedStudents) {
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
      final teachers = await _repository.getTeachers();
      final results = await Future.wait<Object>([
        _repository.getSettings(),
        _repository.getRooms(),
        _repository.getStudents(onlyActive: false),
        _repository.getClassSchedules(),
        _repository.getTeacherPayrollSummaries(preloadedTeachers: teachers),
        _repository.getExpenses(),
        _repository.getAllPayments(),
        _repository.getRecentSessions(limit: 40),
        _repository.getFinancialSummary(periodMonth: _financeMonthFilter),
        _repository.getCyclesForMonth(_selectedPeriodMonth),
        _repository.getMonthlyFinanceSeries(
          months: 6,
          anchorMonth: _selectedPeriodMonth,
        ),
      ]);

      _settings = results[0] as AcademySettings;
      _teachers = teachers;
      _rooms = results[1] as List<Room>;
      final allStudents = results[2] as List<Student>;
      _students = allStudents.where((s) => s.isActive).toList();
      _pausedStudents = allStudents.where((s) => !s.isActive).toList();
      _classSchedules = results[3] as List<ClassSchedule>;
      _teacherPayrolls = results[4] as List<TeacherPayrollSummary>;
      _expenses = results[5] as List<Expense>;
      _allPayments = results[6] as List<PaymentTransaction>;
      _recentSessions = results[7] as List<ClassSession>;
      _financialSummary = results[8] as FinancialSummary;
      _selectedMonthCycles = results[9] as List<BillingCycle>;
      _monthlyFinanceSeries = results[10] as List<MonthlyFinancePoint>;
      _invalidateDerivedCaches();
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

  Future<int> saveRoom({
    int? id,
    required String name,
    String colorHex = '#3949AB',
  }) async {
    final roomId = await _repository.saveRoom(
      id: id,
      name: name,
      colorHex: colorHex,
    );
    await loadAll();
    return roomId;
  }

  Future<void> deleteRoom(int roomId) async {
    await _repository.deleteRoom(roomId);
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
    List<({String instrument, int teacherId, double? customTeacherRate})>?
    instruments,
    bool isScholarship = false,
    double scholarshipPercent = 0.0,
    String scholarshipReason = '',
    String? initialPeriodMonth,
    String? initialStartDate,
    BillingCycleStatus initialCycleStatus = BillingCycleStatus.active,
    List<int>? existingScheduleIds,
    List<
      ({
        int dayOfWeek,
        String startTime,
        int durationMinutes,
        int? roomId,
        String roomName,
        String instrument,
      })
    >?
    multipleSchedules,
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
      instruments: instruments,
      isScholarship: isScholarship,
      scholarshipPercent: scholarshipPercent,
      scholarshipReason: scholarshipReason,
      initialPeriodMonth: initialPeriodMonth,
      initialStartDate: initialStartDate,
      initialCycleStatus: initialCycleStatus,
      existingScheduleIds: existingScheduleIds,
      multipleSchedules: multipleSchedules,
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
    List<({String instrument, int teacherId, double? customTeacherRate})>?
    instruments,
    bool isScholarship = false,
    double scholarshipPercent = 0.0,
    String scholarshipReason = '',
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
      instruments: instruments,
      isScholarship: isScholarship,
      scholarshipPercent: scholarshipPercent,
      scholarshipReason: scholarshipReason,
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
    String? periodMonth,
    String? startDate,
    BillingCycleStatus status = BillingCycleStatus.active,
    double? basePrice,
    double discountPercent = 0.0,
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
      periodMonth: periodMonth,
      startDate: startDate,
      status: status,
      basePrice: basePrice,
      discountPercent: discountPercent,
    );
    await loadAll();
  }

  Future<int> planMonthCycles({
    required String periodMonth,
    required String startDate,
    required List<int> studentIds,
    bool activateImmediately = false,
  }) async {
    final created = await _repository.planMonthCycles(
      periodMonth: periodMonth,
      startDate: startDate,
      studentIds: studentIds,
      activateImmediately: activateImmediately,
    );
    _selectedPeriodMonth = periodMonth;
    await loadAll();
    return created;
  }

  Future<int> activatePlannedMonth(String periodMonth) async {
    final count = await _repository.activatePlannedMonth(periodMonth);
    _selectedPeriodMonth = periodMonth;
    await loadAll();
    return count;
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

  Future<int> recordClassSession({
    required int cycleId,
    required int studentId,
    required int teacherId,
    required AttendanceStatus status,
    bool? countsAsTakenOverride,
    required String topicNotes,
    required String homework,
    double? teacherRateOverride,
    String? sessionDate,
    String? instrument,
  }) async {
    final id = await _repository.recordClassSession(
      cycleId: cycleId,
      studentId: studentId,
      teacherId: teacherId,
      status: status,
      countsAsTakenOverride: countsAsTakenOverride,
      topicNotes: topicNotes,
      homework: homework,
      teacherRateOverride: teacherRateOverride,
      sessionDate: sessionDate,
      instrument: instrument,
    );
    await loadAll();
    return id;
  }

  Future<int?> recordQuickAttendance(Student student) async {
    final cycle = student.activeCycle;
    if (cycle == null) return null;
    final inst = student.instrumentList.first;
    var teacherId = student.teacherId;
    double? customRate = student.customTeacherRate;
    for (final si in student.enrolledInstruments) {
      if (si.instrument == inst) {
        teacherId = si.teacherId;
        customRate = si.customTeacherRate ?? customRate;
        break;
      }
    }
    return recordClassSession(
      cycleId: cycle.id,
      studentId: student.id,
      teacherId: teacherId,
      status: AttendanceStatus.vista,
      topicNotes: 'Asistencia rápida',
      homework: '',
      teacherRateOverride: customRate,
      instrument: inst,
    );
  }

  Future<void> setStudentActive(int studentId, {required bool isActive}) async {
    await _repository.setStudentActive(studentId, isActive: isActive);
    await loadAll();
  }

  Future<void> updateStudentNotes(int studentId, String notes) async {
    await _repository.updateStudentGeneralNotes(studentId, notes);
    await loadAll();
  }

  Future<void> recordGroupAttendance({
    required List<
      ({
        int cycleId,
        int studentId,
        int teacherId,
        AttendanceStatus status,
        bool countsAsTaken,
        String instrument,
        double? teacherRateOverride,
      })
    >
    entries,
    required String topicNotes,
    required String homework,
    String? sessionDate,
  }) async {
    await _repository.recordGroupAttendance(
      entries: entries,
      topicNotes: topicNotes,
      homework: homework,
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

  Future<int> saveClassSchedule({
    int? id,
    String title = '',
    required int dayOfWeek,
    required String startTime,
    int durationMinutes = 60,
    int? roomId,
    required String roomName,
    required int teacherId,
    required String instrument,
    List<int>? enrolledStudentIds,
  }) async {
    final schedId = await _repository.saveClassSchedule(
      id: id,
      title: title,
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      durationMinutes: durationMinutes,
      roomId: roomId,
      roomName: roomName,
      teacherId: teacherId,
      instrument: instrument,
      enrolledStudentIds: enrolledStudentIds,
    );
    await loadAll();
    return schedId;
  }

  Future<void> setScheduleEnrollments(
    int scheduleId,
    List<({int studentId, String instrument})> enrollments,
  ) async {
    await _repository.setScheduleEnrollments(scheduleId, enrollments);
    await loadAll();
  }

  Future<void> deleteClassSchedule(int scheduleId) async {
    await _repository.deleteClassSchedule(scheduleId);
    await loadAll();
  }

  Future<void> addScheduleSlot({
    required int studentId,
    required int teacherId,
    required int dayOfWeek,
    required String startTime,
    int durationMinutes = 60,
    required String room,
    String instrument = 'Guitarra',
  }) async {
    await _repository.addScheduleSlot(
      studentId: studentId,
      teacherId: teacherId,
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      durationMinutes: durationMinutes,
      room: room,
      instrument: instrument,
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

  Future<int> recordTeacherAdvance({
    required Teacher teacher,
    required String periodMonth,
    required double amount,
    int? prepaidClassesCount,
    required bool coversFullMonth,
    required String paymentMethod,
    required String notes,
    String? paymentDate,
  }) async {
    final id = await _repository.recordTeacherAdvance(
      teacher: teacher,
      periodMonth: periodMonth,
      amount: amount,
      prepaidClassesCount: prepaidClassesCount,
      coversFullMonth: coversFullMonth,
      paymentMethod: paymentMethod,
      notes: notes,
      paymentDate: paymentDate,
    );
    await loadAll();
    return id;
  }

  Future<void> deleteTeacherAdvance(int advanceId) async {
    await _repository.deleteTeacherAdvance(advanceId);
    await loadAll();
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
