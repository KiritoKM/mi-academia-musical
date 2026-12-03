import 'package:intl/intl.dart';
import '../../domain/models/models.dart';
import '../services/database_service.dart';

class MusicAcademyRepository {
  MusicAcademyRepository({required DatabaseService databaseService})
    : _databaseService = databaseService; // ignore: prefer_initializing_formals

  final DatabaseService _databaseService;

  static String todayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  // ---------------------------------------------------------------------------
  // CONFIGURACIÓN / PERFIL PERSONALIZABLE DE LA ACADEMIA Y PROFE TITULAR
  // ---------------------------------------------------------------------------

  Future<AcademySettings> getSettings() async {
    final db = await _databaseService.database;
    final rows = await db.query('app_settings', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      return AcademySettings.defaults();
    }
    return AcademySettings.fromMap(rows.first);
  }

  Future<void> updateSettings(
    AcademySettings settings, {
    String? ownerInstruments,
  }) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      final existing = await txn.query('app_settings', where: 'id = 1');
      if (existing.isEmpty) {
        await txn.insert('app_settings', {'id': 1, ...settings.toMap()});
      } else {
        await txn.update(
          'app_settings',
          settings.toMap(),
          where: 'id = 1',
        );
      }

      // Sincroniza el nombre, teléfono e instrumentos del profesor titular (dueño)
      final ownerUpdate = <String, Object?>{
        'name': settings.ownerTeacherName,
        'phone': settings.ownerPhone,
      };
      if (ownerInstruments != null && ownerInstruments.trim().isNotEmpty) {
        ownerUpdate['instruments'] = ownerInstruments.trim();
      }
      await txn.update(
        'teachers',
        ownerUpdate,
        where: 'is_owner = 1',
      );
    });
  }

  // ---------------------------------------------------------------------------
  // SALONES / SEDES PERSONALIZABLES
  // ---------------------------------------------------------------------------

  Future<List<Room>> getRooms({bool onlyActive = true}) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'rooms',
      where: onlyActive ? 'is_active = 1' : null,
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(Room.fromMap).toList();
  }

  Future<int> saveRoom({
    int? id,
    required String name,
    String colorHex = '#3949AB',
  }) async {
    final db = await _databaseService.database;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 0;

    return db.transaction((txn) async {
      if (id != null && id > 0) {
        await txn.update(
          'rooms',
          {'name': trimmed, 'color_hex': colorHex, 'is_active': 1},
          where: 'id = ?',
          whereArgs: [id],
        );
        await txn.update(
          'class_schedules',
          {'room_name': trimmed},
          where: 'room_id = ?',
          whereArgs: [id],
        );
        return id;
      } else {
        final countRows = await txn.rawQuery(
          'SELECT COALESCE(MAX(sort_order), 0) AS max_order FROM rooms',
        );
        final nextOrder =
            ((countRows.first['max_order'] as num?)?.toInt() ?? 0) + 1;
        return txn.insert('rooms', {
          'name': trimmed,
          'color_hex': colorHex,
          'is_active': 1,
          'sort_order': nextOrder,
        });
      }
    });
  }

  Future<void> deleteRoom(int roomId) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.update(
        'class_schedules',
        {'room_id': null},
        where: 'room_id = ?',
        whereArgs: [roomId],
      );
      await txn.delete('rooms', where: 'id = ?', whereArgs: [roomId]);
    });
  }

  // ---------------------------------------------------------------------------
  // PROFESORES
  // ---------------------------------------------------------------------------

  Future<List<Teacher>> getTeachers({bool onlyActive = true}) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'teachers',
      where: onlyActive ? 'is_active = 1' : null,
      orderBy: 'is_owner DESC, name ASC',
    );
    return rows.map(Teacher.fromMap).toList();
  }

  Future<int> saveTeacher({
    int? id,
    required String name,
    required String phone,
    required String instruments,
    required double defaultRatePerClass,
    bool isOwner = false,
  }) async {
    final db = await _databaseService.database;
    final data = {
      'name': name.trim(),
      'phone': phone.trim(),
      'instruments': instruments.trim(),
      'default_rate_per_class': isOwner ? 0.0 : defaultRatePerClass,
      'is_owner': isOwner ? 1 : 0,
      'is_active': 1,
    };

    if (id != null && id > 0) {
      await db.update('teachers', data, where: 'id = ?', whereArgs: [id]);
      return id;
    } else {
      return db.insert('teachers', data);
    }
  }

  Future<void> deactivateTeacher(int teacherId) async {
    final db = await _databaseService.database;
    await db.update(
      'teachers',
      {'is_active': 0},
      where: 'id = ? AND is_owner = 0',
      whereArgs: [teacherId],
    );
  }

  // ---------------------------------------------------------------------------
  // ESTUDIANTES Y CICLOS DE FACTURACIÓN / PAQUETES
  // ---------------------------------------------------------------------------

  Future<List<Student>> getStudents({bool onlyActive = true}) async {
    final db = await _databaseService.database;
    final whereClause = onlyActive ? 'WHERE s.is_active = 1' : '';

    final studentRows = await db.rawQuery('''
      SELECT
        s.*,
        t.name AS teacher_name,
        t.is_owner AS teacher_is_owner
      FROM students s
      LEFT JOIN teachers t ON t.id = s.teacher_id
      $whereClause
      ORDER BY s.full_name ASC
    ''');

    final activeCycleRows = await db.query(
      'billing_cycles',
      where: 'is_active = 1',
      orderBy: 'id DESC',
    );

    final activeCycleByStudent = <int, BillingCycle>{};
    for (final row in activeCycleRows) {
      final cycle = BillingCycle.fromMap(row);
      activeCycleByStudent.putIfAbsent(cycle.studentId, () => cycle);
    }

    final instRows = await db.rawQuery('''
      SELECT
        si.*,
        t.name AS teacher_name,
        t.is_owner AS teacher_is_owner
      FROM student_instruments si
      LEFT JOIN teachers t ON t.id = si.teacher_id
      ORDER BY si.id ASC
    ''');
    final instByStudent = <int, List<StudentInstrument>>{};
    for (final row in instRows) {
      final si = StudentInstrument.fromMap(row);
      instByStudent.putIfAbsent(si.studentId, () => []).add(si);
    }

    return studentRows.map((row) {
      final studentId = (row['id'] as num).toInt();
      return Student.fromMap(
        row,
        activeCycle: activeCycleByStudent[studentId],
        enrolledInstruments: instByStudent[studentId] ?? const [],
      );
    }).toList();
  }

  Future<Student?> getStudentById(int studentId) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        s.*,
        t.name AS teacher_name,
        t.is_owner AS teacher_is_owner
      FROM students s
      LEFT JOIN teachers t ON t.id = s.teacher_id
      WHERE s.id = ?
      LIMIT 1
    ''',
      [studentId],
    );
    if (rows.isEmpty) return null;

    final cycleRows = await db.query(
      'billing_cycles',
      where: 'student_id = ? AND is_active = 1',
      whereArgs: [studentId],
      orderBy: 'id DESC',
      limit: 1,
    );

    final activeCycle =
        cycleRows.isNotEmpty ? BillingCycle.fromMap(cycleRows.first) : null;

    final instRows = await db.rawQuery(
      '''
      SELECT
        si.*,
        t.name AS teacher_name,
        t.is_owner AS teacher_is_owner
      FROM student_instruments si
      LEFT JOIN teachers t ON t.id = si.teacher_id
      WHERE si.student_id = ?
      ORDER BY si.id ASC
    ''',
      [studentId],
    );

    return Student.fromMap(
      rows.first,
      activeCycle: activeCycle,
      enrolledInstruments: instRows.map(StudentInstrument.fromMap).toList(),
    );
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
    ScholarshipType scholarshipType = ScholarshipType.percent,
    double? scholarshipValue,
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
    final db = await _databaseService.database;
    final today = todayIso();
    final cycleStart =
        (initialStartDate != null && initialStartDate.trim().isNotEmpty)
            ? initialStartDate.trim()
            : today;
    final periodMonth =
        (initialPeriodMonth != null && initialPeriodMonth.trim().isNotEmpty)
            ? initialPeriodMonth.trim()
            : PeriodHelper.monthFromIsoDate(cycleStart);

    final resolvedInstruments =
        (instruments != null && instruments.isNotEmpty)
            ? instruments
            : [
              (
                instrument:
                    instrument.trim().isNotEmpty ? instrument.trim() : 'Guitarra',
                teacherId: teacherId,
                customTeacherRate: customTeacherRate,
              ),
            ];
    final primaryInstrument = resolvedInstruments.first.instrument;
    final primaryTeacherId = resolvedInstruments.first.teacherId;
    final summaryInstrument = resolvedInstruments
        .map((e) => e.instrument)
        .toSet()
        .join(' + ');

    final resolvedValue = scholarshipValue ?? scholarshipPercent;
    final netPrice = ScholarshipCalculator.computeNetPrice(
      basePrice: price,
      isScholarship: isScholarship,
      type: scholarshipType,
      value: resolvedValue,
    );
    final clampedDiscount =
        isScholarship
            ? (scholarshipType == ScholarshipType.percent
                ? resolvedValue.clamp(0.0, 100.0)
                : ScholarshipCalculator.computeEffectivePercent(
                  basePrice: price,
                  netPrice: netPrice,
                ))
            : 0.0;

    return db.transaction((txn) async {
      final studentId = await txn.insert('students', {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'guardian_name': guardianName.trim(),
        'guardian_phone': guardianPhone.trim(),
        'modality': modality.name,
        'instrument': summaryInstrument,
        'teacher_id': primaryTeacherId,
        'default_billing_type': billingType.name,
        'default_pack_size': billingType == BillingType.single ? 1 : packSize,
        'default_price': price,
        'custom_teacher_rate': customTeacherRate,
        'general_notes': generalNotes.trim(),
        'is_active': 1,
        'created_at': today,
        'is_scholarship': isScholarship ? 1 : 0,
        'scholarship_percent': clampedDiscount,
        'scholarship_type': scholarshipType.dbValue,
        'scholarship_value': isScholarship ? resolvedValue : 0.0,
        'scholarship_reason': scholarshipReason.trim(),
      });

      for (final item in resolvedInstruments) {
        await txn.insert('student_instruments', {
          'student_id': studentId,
          'instrument': item.instrument.trim(),
          'teacher_id': item.teacherId,
          'custom_teacher_rate': item.customTeacherRate ?? customTeacherRate,
        });
      }

      final totalClasses = billingType == BillingType.single ? 1 : packSize;
      final cycleTitle =
          initialCycleTitle.trim().isNotEmpty
              ? initialCycleTitle.trim()
              : (billingType == BillingType.single
                  ? 'Clase Suelta ($summaryInstrument)'
                  : 'Mensualidad / Paquete ($totalClasses clases)');

      final cycleId = await txn.insert('billing_cycles', {
        'student_id': studentId,
        'title': cycleTitle,
        'billing_type': billingType.name,
        'total_classes': totalClasses,
        'classes_taken': 0,
        'total_price': netPrice,
        'amount_paid': initialPaymentAmount,
        'start_date': cycleStart,
        'is_active': initialCycleStatus == BillingCycleStatus.active ? 1 : 0,
        'period_month': periodMonth,
        'status': initialCycleStatus.dbValue,
        'base_price': price,
        'discount_percent': clampedDiscount,
      });

      if (initialPaymentAmount > 0) {
        await txn.insert('payment_transactions', {
          'cycle_id': cycleId,
          'student_id': studentId,
          'amount': initialPaymentAmount,
          'payment_date': today,
          'method': initialPaymentMethod,
          'notes':
              initialPaymentAmount >= netPrice
                  ? 'Pago completo al inscribir'
                  : 'Abono inicial al inscribir',
        });
      }

      if (existingScheduleIds != null) {
        for (final schedId in existingScheduleIds) {
          final existing = await txn.query(
            'schedule_enrollments',
            where: 'schedule_id = ? AND student_id = ?',
            whereArgs: [schedId, studentId],
            limit: 1,
          );
          if (existing.isEmpty) {
            await txn.insert('schedule_enrollments', {
              'schedule_id': schedId,
              'student_id': studentId,
              'instrument': primaryInstrument,
            });
          }
        }
      }

      if (multipleSchedules != null && multipleSchedules.isNotEmpty) {
        for (final sched in multipleSchedules) {
          final roomName =
              sched.roomName.trim().isNotEmpty
                  ? sched.roomName.trim()
                  : 'Salón 1';
          final inst =
              sched.instrument.trim().isNotEmpty
                  ? sched.instrument.trim()
                  : primaryInstrument;
          final schedId = await txn.insert('class_schedules', {
            'title': '',
            'day_of_week': sched.dayOfWeek,
            'start_time': sched.startTime.trim(),
            'end_time': PeriodHelper.computeEndTime(
              sched.startTime.trim(),
              sched.durationMinutes,
            ),
            'duration_minutes': sched.durationMinutes,
            'room_id': sched.roomId,
            'room_name': roomName,
            'teacher_id': primaryTeacherId,
            'instrument': inst,
            'is_active': 1,
          });
          await txn.insert('schedule_enrollments', {
            'schedule_id': schedId,
            'student_id': studentId,
            'instrument': inst,
          });
        }
      } else if (scheduleDayOfWeek != null &&
          scheduleStartTime != null &&
          scheduleStartTime.trim().isNotEmpty) {
        final roomName =
            (scheduleRoom != null && scheduleRoom.trim().isNotEmpty)
                ? scheduleRoom.trim()
                : (modality == Modality.academia
                    ? 'Salón 1'
                    : 'Domicilio');
        final roomRows = await txn.query(
          'rooms',
          where: 'LOWER(name) = LOWER(?)',
          whereArgs: [roomName],
          limit: 1,
        );
        final roomId =
            roomRows.isNotEmpty ? (roomRows.first['id'] as num).toInt() : null;
        final schedId = await txn.insert('class_schedules', {
          'title': '',
          'day_of_week': scheduleDayOfWeek,
          'start_time': scheduleStartTime.trim(),
          'end_time': PeriodHelper.computeEndTime(
            scheduleStartTime.trim(),
            scheduleDurationMinutes,
          ),
          'duration_minutes': scheduleDurationMinutes,
          'room_id': roomId,
          'room_name': roomName,
          'teacher_id': primaryTeacherId,
          'instrument': primaryInstrument,
          'is_active': 1,
        });
        await txn.insert('schedule_enrollments', {
          'schedule_id': schedId,
          'student_id': studentId,
          'instrument': primaryInstrument,
        });
      }

      return studentId;
    });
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
    ScholarshipType scholarshipType = ScholarshipType.percent,
    double? scholarshipValue,
    String scholarshipReason = '',
  }) async {
    final db = await _databaseService.database;
    final resolvedInstruments =
        (instruments != null && instruments.isNotEmpty)
            ? instruments
            : [
              (
                instrument:
                    instrument.trim().isNotEmpty ? instrument.trim() : 'Guitarra',
                teacherId: teacherId,
                customTeacherRate: customTeacherRate,
              ),
            ];
    final summaryInstrument = resolvedInstruments
        .map((e) => e.instrument)
        .toSet()
        .join(' + ');
    final primaryTeacherId = resolvedInstruments.first.teacherId;
    final resolvedValue = scholarshipValue ?? scholarshipPercent;
    final netPrice = ScholarshipCalculator.computeNetPrice(
      basePrice: defaultPrice,
      isScholarship: isScholarship,
      type: scholarshipType,
      value: resolvedValue,
    );
    final clampedDiscount =
        isScholarship
            ? (scholarshipType == ScholarshipType.percent
                ? resolvedValue.clamp(0.0, 100.0)
                : ScholarshipCalculator.computeEffectivePercent(
                  basePrice: defaultPrice,
                  netPrice: netPrice,
                ))
            : 0.0;

    await db.transaction((txn) async {
      await txn.update(
        'students',
        {
          'full_name': fullName.trim(),
          'phone': phone.trim(),
          'guardian_name': guardianName.trim(),
          'guardian_phone': guardianPhone.trim(),
          'modality': modality.name,
          'instrument': summaryInstrument,
          'teacher_id': primaryTeacherId,
          'default_billing_type': defaultBillingType.name,
          'default_pack_size':
              defaultBillingType == BillingType.single ? 1 : defaultPackSize,
          'default_price': defaultPrice,
          'custom_teacher_rate': customTeacherRate,
          'general_notes': generalNotes.trim(),
          'is_scholarship': isScholarship ? 1 : 0,
          'scholarship_percent': clampedDiscount,
          'scholarship_type': scholarshipType.dbValue,
          'scholarship_value': isScholarship ? resolvedValue : 0.0,
          'scholarship_reason': scholarshipReason.trim(),
        },
        where: 'id = ?',
        whereArgs: [studentId],
      );

      await txn.delete(
        'student_instruments',
        where: 'student_id = ?',
        whereArgs: [studentId],
      );
      for (final item in resolvedInstruments) {
        await txn.insert('student_instruments', {
          'student_id': studentId,
          'instrument': item.instrument.trim(),
          'teacher_id': item.teacherId,
          'custom_teacher_rate': item.customTeacherRate ?? customTeacherRate,
        });
      }

      if (updateCurrentCycleTotals) {
        await txn.update(
          'billing_cycles',
          {
            'total_classes':
                defaultBillingType == BillingType.single ? 1 : defaultPackSize,
            'base_price': defaultPrice,
            'discount_percent': clampedDiscount,
            'total_price': netPrice,
            'billing_type': defaultBillingType.name,
          },
          where: 'student_id = ? AND is_active = 1',
          whereArgs: [studentId],
        );
      }
    });
  }

  Future<void> deleteStudent(int studentId) async {
    final db = await _databaseService.database;
    await db.delete('students', where: 'id = ?', whereArgs: [studentId]);
  }

  Future<void> setStudentActive(int studentId, {required bool isActive}) async {
    final db = await _databaseService.database;
    await db.update(
      'students',
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [studentId],
    );
  }

  Future<void> updateStudentGeneralNotes(int studentId, String notes) async {
    final db = await _databaseService.database;
    await db.update(
      'students',
      {'general_notes': notes.trim()},
      where: 'id = ?',
      whereArgs: [studentId],
    );
  }

  Future<List<BillingCycle>> getStudentCycles(int studentId) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'billing_cycles',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'is_active DESC, id DESC',
    );
    return rows.map(BillingCycle.fromMap).toList();
  }

  /// Inicia un nuevo ciclo de clases (ej. nueva mensualidad, paquete de N clases, o una clase suelta)
  /// archivando el ciclo anterior cuando el nuevo queda en curso (`active`), o dejándolo
  /// en estado `planned` para meses futuros sin cerrar el mes actual.
  Future<int> startNewBillingCycle({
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
    final db = await _databaseService.database;
    final today = todayIso();
    final cycleStart =
        (startDate != null && startDate.trim().isNotEmpty)
            ? startDate.trim()
            : today;
    final resolvedPeriod =
        (periodMonth != null && periodMonth.trim().isNotEmpty)
            ? periodMonth.trim()
            : PeriodHelper.monthFromIsoDate(cycleStart);
    final isActive = status == BillingCycleStatus.active;

    return db.transaction((txn) async {
      if (isActive) {
        await txn.update(
          'billing_cycles',
          {'is_active': 0, 'status': BillingCycleStatus.completed.dbValue},
          where: 'student_id = ? AND is_active = 1',
          whereArgs: [studentId],
        );
      }

      final cycleId = await txn.insert('billing_cycles', {
        'student_id': studentId,
        'title': title.trim(),
        'billing_type': billingType.name,
        'total_classes': billingType == BillingType.single ? 1 : totalClasses,
        'classes_taken': 0,
        'total_price': totalPrice,
        'amount_paid': initialPayment,
        'start_date': cycleStart,
        'is_active': isActive ? 1 : 0,
        'period_month': resolvedPeriod,
        'status': status.dbValue,
        'base_price': basePrice ?? totalPrice,
        'discount_percent': discountPercent,
      });

      if (initialPayment > 0) {
        await txn.insert('payment_transactions', {
          'cycle_id': cycleId,
          'student_id': studentId,
          'amount': initialPayment,
          'payment_date': today,
          'method': paymentMethod,
          'notes':
              paymentNotes.trim().isNotEmpty
                  ? paymentNotes.trim()
                  : (initialPayment >= totalPrice
                      ? 'Pago completo del ciclo'
                      : 'Abono inicial del ciclo'),
        });
      }

      return cycleId;
    });
  }

  Future<List<BillingCycle>> getCyclesForMonth(String periodMonth) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'billing_cycles',
      where: 'period_month = ?',
      whereArgs: [periodMonth],
      orderBy: 'id DESC',
    );
    return rows.map(BillingCycle.fromMap).toList();
  }

  /// Planifica ciclos en lote para un mes próximo (ej. Enero / Febrero) marcando su fecha de inicio,
  /// respetando precios y becas de cada estudiante, sin cerrar el mes actual salvo que `activateImmediately` sea true.
  Future<int> planMonthCycles({
    required String periodMonth,
    required String startDate,
    required List<int> studentIds,
    bool activateImmediately = false,
  }) async {
    if (studentIds.isEmpty) return 0;
    final db = await _databaseService.database;
    final monthLabel = PeriodHelper.formatMonth(periodMonth);

    return db.transaction((txn) async {
      var createdCount = 0;
      for (final studentId in studentIds) {
        final existing = await txn.query(
          'billing_cycles',
          where: 'student_id = ? AND period_month = ?',
          whereArgs: [studentId, periodMonth],
          limit: 1,
        );
        if (existing.isNotEmpty) continue;

        final studentRows = await txn.query(
          'students',
          where: 'id = ?',
          whereArgs: [studentId],
          limit: 1,
        );
        if (studentRows.isEmpty) continue;

        final student = Student.fromMap(studentRows.first);
        final totalClasses =
            student.defaultBillingType == BillingType.single
                ? 1
                : student.defaultPackSize;
        final netPrice = student.netDefaultPrice;
        final discountPct =
            student.isScholarship ? student.scholarshipPercent : 0.0;

        if (activateImmediately) {
          await txn.update(
            'billing_cycles',
            {'is_active': 0, 'status': BillingCycleStatus.completed.dbValue},
            where: 'student_id = ? AND is_active = 1',
            whereArgs: [studentId],
          );
        }

        await txn.insert('billing_cycles', {
          'student_id': studentId,
          'title': '$monthLabel ($totalClasses ${totalClasses == 1 ? "clase" : "clases"})',
          'billing_type': student.defaultBillingType.name,
          'total_classes': totalClasses,
          'classes_taken': 0,
          'total_price': netPrice,
          'amount_paid': 0.0,
          'start_date': startDate,
          'is_active': activateImmediately ? 1 : 0,
          'period_month': periodMonth,
          'status':
              activateImmediately
                  ? BillingCycleStatus.active.dbValue
                  : BillingCycleStatus.planned.dbValue,
          'base_price': student.defaultPrice,
          'discount_percent': discountPct,
        });
        createdCount++;
      }
      return createdCount;
    });
  }

  /// Activa todos los ciclos planeados de un mes específico y cierra los ciclos activos anteriores de esos alumnos.
  Future<int> activatePlannedMonth(String periodMonth) async {
    final db = await _databaseService.database;
    return db.transaction((txn) async {
      final plannedRows = await txn.query(
        'billing_cycles',
        where: 'period_month = ? AND status = ?',
        whereArgs: [periodMonth, BillingCycleStatus.planned.dbValue],
      );
      if (plannedRows.isEmpty) return 0;

      for (final row in plannedRows) {
        final cycleId = (row['id'] as num).toInt();
        final studentId = (row['student_id'] as num).toInt();

        await txn.update(
          'billing_cycles',
          {'is_active': 0, 'status': BillingCycleStatus.completed.dbValue},
          where: 'student_id = ? AND is_active = 1 AND id != ?',
          whereArgs: [studentId, cycleId],
        );

        await txn.update(
          'billing_cycles',
          {'is_active': 1, 'status': BillingCycleStatus.active.dbValue},
          where: 'id = ?',
          whereArgs: [cycleId],
        );
      }
      return plannedRows.length;
    });
  }

  // ---------------------------------------------------------------------------
  // ABONOS Y PAGOS
  // ---------------------------------------------------------------------------

  Future<void> recordPayment({
    required int cycleId,
    required int studentId,
    required double amount,
    required String method,
    required String notes,
    String? paymentDate,
  }) async {
    final db = await _databaseService.database;
    final date = paymentDate ?? todayIso();

    await db.transaction((txn) async {
      await txn.insert('payment_transactions', {
        'cycle_id': cycleId,
        'student_id': studentId,
        'amount': amount,
        'payment_date': date,
        'method': method,
        'notes': notes.trim(),
      });

      await _recalculateCyclePaidAmount(txn, cycleId);
    });
  }

  Future<void> deletePayment(int paymentId, int cycleId) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.delete(
        'payment_transactions',
        where: 'id = ?',
        whereArgs: [paymentId],
      );
      await _recalculateCyclePaidAmount(txn, cycleId);
    });
  }

  Future<void> updatePayment({
    required int paymentId,
    required int cycleId,
    required double amount,
    required String paymentDate,
    required String method,
    required String notes,
  }) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.update(
        'payment_transactions',
        {
          'amount': amount,
          'payment_date': paymentDate.trim(),
          'method': method.trim(),
          'notes': notes.trim(),
        },
        where: 'id = ?',
        whereArgs: [paymentId],
      );
      await _recalculateCyclePaidAmount(txn, cycleId);
    });
  }

  Future<void> _recalculateCyclePaidAmount(
    dynamic executor,
    int cycleId,
  ) async {
    final sumRows = await executor.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total_paid FROM payment_transactions WHERE cycle_id = ?',
      [cycleId],
    );
    final totalPaid =
        (sumRows.first['total_paid'] as num?)?.toDouble() ?? 0.0;

    await executor.update(
      'billing_cycles',
      {'amount_paid': totalPaid},
      where: 'id = ?',
      whereArgs: [cycleId],
    );
  }

  Future<List<PaymentTransaction>> getStudentPayments(int studentId) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        p.*,
        s.full_name AS student_name,
        s.modality AS modality,
        s.instrument AS instrument
      FROM payment_transactions p
      JOIN students s ON s.id = p.student_id
      WHERE p.student_id = ?
      ORDER BY p.payment_date DESC, p.id DESC
    ''',
      [studentId],
    );
    return rows.map(PaymentTransaction.fromMap).toList();
  }

  Future<List<PaymentTransaction>> getAllPayments() async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery('''
      SELECT
        p.*,
        s.full_name AS student_name,
        s.modality AS modality,
        s.instrument AS instrument
      FROM payment_transactions p
      JOIN students s ON s.id = p.student_id
      ORDER BY p.payment_date DESC, p.id DESC
    ''');
    return rows.map(PaymentTransaction.fromMap).toList();
  }

  // ---------------------------------------------------------------------------
  // REGISTRO DE CLASES, ASISTENCIA Y BITÁCORA PEDAGÓGICA
  // ---------------------------------------------------------------------------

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
    final db = await _databaseService.database;
    final date = sessionDate ?? todayIso();
    final countsAsTaken = countsAsTakenOverride ?? status.defaultCountsAsTaken;

    return db.transaction((txn) async {
      final sessionId = await _insertClassSessionTxn(
        txn,
        cycleId: cycleId,
        studentId: studentId,
        teacherId: teacherId,
        status: status,
        countsAsTaken: countsAsTaken,
        topicNotes: topicNotes,
        homework: homework,
        teacherRateOverride: teacherRateOverride,
        sessionDate: date,
        instrument: instrument,
      );
      await _recalculateCycleClassesTaken(txn, cycleId);
      return sessionId;
    });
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
    if (entries.isEmpty) return;
    final db = await _databaseService.database;
    final date = sessionDate ?? todayIso();

    await db.transaction((txn) async {
      final touchedCycles = <int>{};
      for (final entry in entries) {
        await _insertClassSessionTxn(
          txn,
          cycleId: entry.cycleId,
          studentId: entry.studentId,
          teacherId: entry.teacherId,
          status: entry.status,
          countsAsTaken: entry.countsAsTaken,
          topicNotes: topicNotes,
          homework: homework,
          teacherRateOverride: entry.teacherRateOverride,
          sessionDate: date,
          instrument: entry.instrument,
        );
        touchedCycles.add(entry.cycleId);
      }
      for (final cid in touchedCycles) {
        await _recalculateCycleClassesTaken(txn, cid);
      }
    });
  }

  Future<int> _insertClassSessionTxn(
    dynamic txn, {
    required int cycleId,
    required int studentId,
    required int teacherId,
    required AttendanceStatus status,
    required bool countsAsTaken,
    required String topicNotes,
    required String homework,
    double? teacherRateOverride,
    required String sessionDate,
    String? instrument,
  }) async {
    double appliedTeacherRate = 0.0;
    bool teacherPaid = true;
    int? coveringAdvanceId;

    var resolvedTeacherId = teacherId;
    double? instrumentCustomRate;

    if (instrument != null && instrument.trim().isNotEmpty) {
      final siRows = await txn.query(
        'student_instruments',
        where: 'student_id = ? AND instrument = ?',
        whereArgs: [studentId, instrument.trim()],
        limit: 1,
      );
      if (siRows.isNotEmpty) {
        resolvedTeacherId =
            (siRows.first['teacher_id'] as num?)?.toInt() ?? resolvedTeacherId;
        instrumentCustomRate =
            (siRows.first['custom_teacher_rate'] as num?)?.toDouble();
      }
    }

    final teacherRows = await txn.query(
      'teachers',
      where: 'id = ?',
      whereArgs: [resolvedTeacherId],
      limit: 1,
    );
    final studentRows = await txn.query(
      'students',
      where: 'id = ?',
      whereArgs: [studentId],
      limit: 1,
    );

    if (teacherRows.isNotEmpty) {
      final teacher = Teacher.fromMap(teacherRows.first);
      if (!teacher.isOwner) {
        final customRate =
            instrumentCustomRate ??
            (studentRows.isNotEmpty
                ? (studentRows.first['custom_teacher_rate'] as num?)?.toDouble()
                : null);
        final baseRate = customRate ?? teacher.defaultRatePerClass;
        appliedTeacherRate =
            teacherRateOverride ??
            (status.defaultPaysTeacher ? baseRate : 0.0);
        teacherPaid = appliedTeacherRate <= 0;

        if (!teacherPaid) {
          final sessionMonth = PeriodHelper.monthFromIsoDate(sessionDate);
          final advances = await txn.query(
            'teacher_advances',
            where: 'teacher_id = ? AND period_month = ?',
            whereArgs: [resolvedTeacherId, sessionMonth],
            orderBy: 'covers_full_month DESC, id ASC',
          );
          for (final advRow in advances) {
            final advId = (advRow['id'] as num).toInt();
            final fullMonth = (advRow['covers_full_month'] as num? ?? 0).toInt() == 1;
            if (fullMonth) {
              teacherPaid = true;
              coveringAdvanceId = advId;
              break;
            }
            final advAmount = (advRow['amount'] as num?)?.toDouble() ?? 0.0;
            final usedRows = await txn.rawQuery(
              'SELECT COALESCE(SUM(teacher_rate), 0) AS used_sum FROM class_sessions WHERE advance_id = ?',
              [advId],
            );
            final usedSum =
                (usedRows.first['used_sum'] as num?)?.toDouble() ?? 0.0;
            if (advAmount - usedSum >= appliedTeacherRate) {
              teacherPaid = true;
              coveringAdvanceId = advId;
              break;
            }
          }
        }
      }
    }

    return txn.insert('class_sessions', {
      'cycle_id': cycleId,
      'student_id': studentId,
      'teacher_id': resolvedTeacherId,
      'session_date': sessionDate,
      'status': status.dbValue,
      'counts_as_taken': countsAsTaken ? 1 : 0,
      'topic_notes': topicNotes.trim(),
      'homework': homework.trim(),
      'teacher_rate': appliedTeacherRate,
      'teacher_paid': teacherPaid ? 1 : 0,
      'instrument': instrument?.trim() ?? '',
      'advance_id': coveringAdvanceId,
    });
  }

  Future<void> deleteClassSession(int sessionId, int cycleId) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.delete(
        'class_sessions',
        where: 'id = ?',
        whereArgs: [sessionId],
      );
      await _recalculateCycleClassesTaken(txn, cycleId);
    });
  }

  Future<void> _recalculateCycleClassesTaken(
    dynamic executor,
    int cycleId,
  ) async {
    final countRows = await executor.rawQuery(
      'SELECT COUNT(*) AS taken_count FROM class_sessions WHERE cycle_id = ? AND counts_as_taken = 1',
      [cycleId],
    );
    final takenCount = (countRows.first['taken_count'] as num?)?.toInt() ?? 0;

    await executor.update(
      'billing_cycles',
      {'classes_taken': takenCount},
      where: 'id = ?',
      whereArgs: [cycleId],
    );
  }

  Future<List<ClassSession>> getStudentSessions(int studentId) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        cs.*,
        s.full_name AS student_name,
        s.instrument AS student_instrument,
        s.modality AS modality,
        t.name AS teacher_name
      FROM class_sessions cs
      JOIN students s ON s.id = cs.student_id
      LEFT JOIN teachers t ON t.id = cs.teacher_id
      WHERE cs.student_id = ?
      ORDER BY cs.session_date DESC, cs.id DESC
    ''',
      [studentId],
    );
    return rows.map(ClassSession.fromMap).toList();
  }

  Future<List<ClassSession>> getRecentSessions({int limit = 30}) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        cs.*,
        s.full_name AS student_name,
        s.instrument AS student_instrument,
        s.modality AS modality,
        t.name AS teacher_name
      FROM class_sessions cs
      JOIN students s ON s.id = cs.student_id
      LEFT JOIN teachers t ON t.id = cs.teacher_id
      ORDER BY cs.session_date DESC, cs.id DESC
      LIMIT ?
    ''',
      [limit],
    );
    return rows.map(ClassSession.fromMap).toList();
  }

  // ---------------------------------------------------------------------------
  // AGENDA SEMANAL DE HORARIOS GRUPALES E INDIVIDUALES
  // ---------------------------------------------------------------------------

  Future<List<ClassSchedule>> getClassSchedules() async {
    final db = await _databaseService.database;
    final schedRows = await db.rawQuery('''
      SELECT
        cs.*,
        COALESCE(r.name, cs.room_name) AS resolved_room_name,
        t.name AS teacher_name
      FROM class_schedules cs
      LEFT JOIN rooms r ON r.id = cs.room_id
      LEFT JOIN teachers t ON t.id = cs.teacher_id
      WHERE cs.is_active = 1
      ORDER BY cs.day_of_week ASC, cs.start_time ASC, cs.id ASC
    ''');

    final enrollRows = await db.rawQuery('''
      SELECT
        se.*,
        s.full_name AS student_name,
        s.modality AS modality,
        s.is_scholarship AS is_scholarship,
        bc.classes_taken AS classes_taken,
        bc.total_classes AS total_classes
      FROM schedule_enrollments se
      JOIN students s ON s.id = se.student_id
      LEFT JOIN billing_cycles bc ON bc.student_id = s.id AND bc.is_active = 1
      WHERE s.is_active = 1
      ORDER BY s.full_name ASC
    ''');

    final enrollmentsBySchedule = <int, List<ScheduleEnrollment>>{};
    for (final row in enrollRows) {
      final enr = ScheduleEnrollment.fromMap(row);
      enrollmentsBySchedule.putIfAbsent(enr.scheduleId, () => []).add(enr);
    }

    return schedRows.map((row) {
      final schedId = (row['id'] as num).toInt();
      return ClassSchedule.fromMap(
        row,
        enrollments: enrollmentsBySchedule[schedId] ?? const [],
      );
    }).toList();
  }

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
    final db = await _databaseService.database;
    final cleanStart = startTime.trim().isNotEmpty ? startTime.trim() : '16:00';
    final cleanEnd = PeriodHelper.computeEndTime(cleanStart, durationMinutes);
    final cleanRoom = roomName.trim().isNotEmpty ? roomName.trim() : 'Salón 1';
    final cleanInst =
        instrument.trim().isNotEmpty ? instrument.trim() : 'Guitarra';

    return db.transaction((txn) async {
      int? resolvedRoomId = roomId;
      if (resolvedRoomId == null) {
        final roomRows = await txn.query(
          'rooms',
          where: 'LOWER(name) = LOWER(?)',
          whereArgs: [cleanRoom],
          limit: 1,
        );
        if (roomRows.isNotEmpty) {
          resolvedRoomId = (roomRows.first['id'] as num).toInt();
        }
      }

      final data = {
        'title': title.trim(),
        'day_of_week': dayOfWeek,
        'start_time': cleanStart,
        'end_time': cleanEnd,
        'duration_minutes': durationMinutes,
        'room_id': resolvedRoomId,
        'room_name': cleanRoom,
        'teacher_id': teacherId,
        'instrument': cleanInst,
        'is_active': 1,
      };

      int scheduleId;
      if (id != null && id > 0) {
        await txn.update(
          'class_schedules',
          data,
          where: 'id = ?',
          whereArgs: [id],
        );
        scheduleId = id;
      } else {
        scheduleId = await txn.insert('class_schedules', data);
      }

      if (enrolledStudentIds != null) {
        await txn.delete(
          'schedule_enrollments',
          where: 'schedule_id = ?',
          whereArgs: [scheduleId],
        );
        for (final studentId in enrolledStudentIds.toSet()) {
          await txn.insert('schedule_enrollments', {
            'schedule_id': scheduleId,
            'student_id': studentId,
            'instrument': cleanInst,
          });
        }
      }

      return scheduleId;
    });
  }

  Future<void> setScheduleEnrollments(
    int scheduleId,
    List<({int studentId, String instrument})> enrollments,
  ) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.delete(
        'schedule_enrollments',
        where: 'schedule_id = ?',
        whereArgs: [scheduleId],
      );
      final seen = <int>{};
      for (final item in enrollments) {
        if (seen.add(item.studentId)) {
          await txn.insert('schedule_enrollments', {
            'schedule_id': scheduleId,
            'student_id': item.studentId,
            'instrument': item.instrument.trim(),
          });
        }
      }
    });
  }

  Future<void> deleteClassSchedule(int scheduleId) async {
    final db = await _databaseService.database;
    await db.delete('class_schedules', where: 'id = ?', whereArgs: [scheduleId]);
  }

  Future<List<ScheduleSlot>> getScheduleSlots({int? studentId}) async {
    final db = await _databaseService.database;
    final whereClause = studentId != null ? 'WHERE se.student_id = ?' : '';
    final args = studentId != null ? [studentId] : <Object?>[];

    final rows = await db.rawQuery('''
      SELECT
        se.id AS id,
        se.student_id AS student_id,
        cs.teacher_id AS teacher_id,
        cs.day_of_week AS day_of_week,
        cs.start_time AS start_time,
        cs.duration_minutes AS duration_minutes,
        COALESCE(r.name, cs.room_name) AS room,
        s.full_name AS student_name,
        CASE WHEN se.instrument != '' THEN se.instrument ELSE cs.instrument END AS instrument,
        s.modality AS modality,
        t.name AS teacher_name
      FROM schedule_enrollments se
      JOIN class_schedules cs ON cs.id = se.schedule_id
      JOIN students s ON s.id = se.student_id
      LEFT JOIN rooms r ON r.id = cs.room_id
      LEFT JOIN teachers t ON t.id = cs.teacher_id
      $whereClause
      ORDER BY cs.day_of_week ASC, cs.start_time ASC
    ''', args);

    return rows.map(ScheduleSlot.fromMap).toList();
  }

  Future<int> addScheduleSlot({
    required int studentId,
    required int teacherId,
    required int dayOfWeek,
    required String startTime,
    int durationMinutes = 60,
    required String room,
    String instrument = 'Guitarra',
  }) async {
    return saveClassSchedule(
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      durationMinutes: durationMinutes,
      roomName: room,
      teacherId: teacherId,
      instrument: instrument,
      enrolledStudentIds: [studentId],
    );
  }

  Future<void> deleteScheduleSlot(int enrollmentId) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'schedule_enrollments',
        where: 'id = ?',
        whereArgs: [enrollmentId],
        limit: 1,
      );
      await txn.delete(
        'schedule_enrollments',
        where: 'id = ?',
        whereArgs: [enrollmentId],
      );
      if (rows.isNotEmpty) {
        final scheduleId = (rows.first['schedule_id'] as num).toInt();
        final remaining = await txn.query(
          'schedule_enrollments',
          where: 'schedule_id = ?',
          whereArgs: [scheduleId],
          limit: 1,
        );
        if (remaining.isEmpty) {
          await txn.delete(
            'class_schedules',
            where: 'id = ?',
            whereArgs: [scheduleId],
          );
        }
      }
    });
  }

  // ---------------------------------------------------------------------------
  // LIQUIDACIÓN DE PROFESORES DE LA ACADEMIA
  // ---------------------------------------------------------------------------

  Future<List<TeacherPayrollSummary>> getTeacherPayrollSummaries({
    List<Teacher>? preloadedTeachers,
  }) async {
    final db = await _databaseService.database;
    final teachers = preloadedTeachers ?? await getTeachers(onlyActive: true);
    if (teachers.isEmpty) return const [];

    final studentCountRows = await db.rawQuery('''
      SELECT teacher_id, COUNT(*) AS cnt
      FROM students
      WHERE is_active = 1
      GROUP BY teacher_id
    ''');
    final studentCountByTeacher = <int, int>{};
    for (final row in studentCountRows) {
      final tid = (row['teacher_id'] as num?)?.toInt();
      if (tid != null) {
        studentCountByTeacher[tid] = (row['cnt'] as num?)?.toInt() ?? 0;
      }
    }

    final allUnpaidRows = await db.rawQuery('''
      SELECT
        cs.*,
        s.full_name AS student_name,
        s.instrument AS student_instrument,
        s.modality AS modality,
        t.name AS teacher_name
      FROM class_sessions cs
      JOIN students s ON s.id = cs.student_id
      LEFT JOIN teachers t ON t.id = cs.teacher_id
      WHERE cs.teacher_paid = 0 AND cs.teacher_rate > 0
      ORDER BY cs.session_date DESC, cs.id DESC
    ''');
    final unpaidByTeacher = <int, List<ClassSession>>{};
    for (final row in allUnpaidRows) {
      final session = ClassSession.fromMap(row);
      unpaidByTeacher.putIfAbsent(session.teacherId, () => []).add(session);
    }

    final paidStatsRows = await db.rawQuery('''
      SELECT
        teacher_id,
        COUNT(*) AS paid_cnt,
        COALESCE(SUM(teacher_rate), 0) AS paid_sum
      FROM class_sessions
      WHERE teacher_paid = 1 AND teacher_rate > 0
      GROUP BY teacher_id
    ''');
    final paidCountByTeacher = <int, int>{};
    final paidSumByTeacher = <int, double>{};
    for (final row in paidStatsRows) {
      final tid = (row['teacher_id'] as num?)?.toInt();
      if (tid != null) {
        paidCountByTeacher[tid] = (row['paid_cnt'] as num?)?.toInt() ?? 0;
        paidSumByTeacher[tid] = (row['paid_sum'] as num?)?.toDouble() ?? 0.0;
      }
    }

    final advanceUsedRows = await db.rawQuery('''
      SELECT advance_id, COALESCE(SUM(teacher_rate), 0) AS used_sum
      FROM class_sessions
      WHERE advance_id IS NOT NULL
      GROUP BY advance_id
    ''');
    final usedByAdvance = <int, double>{};
    for (final row in advanceUsedRows) {
      final advId = (row['advance_id'] as num?)?.toInt();
      if (advId != null) {
        usedByAdvance[advId] = (row['used_sum'] as num?)?.toDouble() ?? 0.0;
      }
    }

    final advanceRows = await db.query(
      'teacher_advances',
      orderBy: 'period_month DESC, id DESC',
    );
    final advancesByTeacher = <int, List<TeacherAdvance>>{};
    for (final row in advanceRows) {
      final advId = (row['id'] as num).toInt();
      final adv = TeacherAdvance.fromMap(
        row,
        usedAmount: usedByAdvance[advId] ?? 0.0,
      );
      advancesByTeacher.putIfAbsent(adv.teacherId, () => []).add(adv);
    }

    return teachers.map((teacher) {
      return TeacherPayrollSummary(
        teacher: teacher,
        assignedStudentsCount: studentCountByTeacher[teacher.id] ?? 0,
        unpaidSessions: unpaidByTeacher[teacher.id] ?? const [],
        paidSessionsCount: paidCountByTeacher[teacher.id] ?? 0,
        paidTotalAmount: paidSumByTeacher[teacher.id] ?? 0.0,
        advances: advancesByTeacher[teacher.id] ?? const [],
      );
    }).toList();
  }

  /// Registra un pago por adelantado a un profesor para un mes dado (`periodMonth`),
  /// crea el egreso correspondiente en `expenses` una sola vez y cubre automáticamente
  /// las sesiones pendientes ya registradas en ese mes (y las futuras que se dicten).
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
    final db = await _databaseService.database;
    final date = paymentDate ?? todayIso();
    final monthLabel = PeriodHelper.formatMonth(periodMonth);

    return db.transaction((txn) async {
      final expenseId = await txn.insert('expenses', {
        'category': 'Pago a Profesores',
        'description':
            'Pago adelantado ${teacher.name} ($monthLabel)${coversFullMonth ? " - Mes completo" : ""}',
        'amount': amount,
        'expense_date': date,
        'modality': Modality.academia.name,
        'payment_method': paymentMethod,
      });

      final advanceId = await txn.insert('teacher_advances', {
        'teacher_id': teacher.id,
        'period_month': periodMonth,
        'amount': amount,
        'prepaid_classes_count': prepaidClassesCount,
        'covers_full_month': coversFullMonth ? 1 : 0,
        'payment_date': date,
        'payment_method': paymentMethod,
        'notes': notes.trim(),
        'expense_id': expenseId,
      });

      // Cubrir retroactivamente sesiones ya dictadas en ese mes sin liquidar
      final unpaidInMonth = await txn.query(
        'class_sessions',
        where:
            "teacher_id = ? AND substr(session_date, 1, 7) = ? AND teacher_paid = 0 AND teacher_rate > 0",
        whereArgs: [teacher.id, periodMonth],
        orderBy: 'session_date ASC, id ASC',
      );

      var remainingCredit = amount;
      for (final row in unpaidInMonth) {
        final rate = (row['teacher_rate'] as num?)?.toDouble() ?? 0.0;
        if (coversFullMonth || remainingCredit >= rate) {
          await txn.update(
            'class_sessions',
            {'teacher_paid': 1, 'advance_id': advanceId},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
          remainingCredit -= rate;
        }
      }

      return advanceId;
    });
  }

  /// Anula un pago adelantado a un profesor, eliminando el egreso asociado y
  /// revirtiendo las sesiones cubiertas por ese anticipo a estado pendiente.
  Future<void> deleteTeacherAdvance(int advanceId) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'teacher_advances',
        where: 'id = ?',
        whereArgs: [advanceId],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final expenseId = (rows.first['expense_id'] as num?)?.toInt();

      await txn.update(
        'class_sessions',
        {'teacher_paid': 0, 'advance_id': null},
        where: 'advance_id = ?',
        whereArgs: [advanceId],
      );

      if (expenseId != null) {
        await txn.delete('expenses', where: 'id = ?', whereArgs: [expenseId]);
      }

      await txn.delete(
        'teacher_advances',
        where: 'id = ?',
        whereArgs: [advanceId],
      );
    });
  }

  /// Liquida todas las clases dictadas pendientes de pago a un profesor de la academia
  /// y registra automáticamente el egreso en la tabla de gastos (`expenses`).
  Future<double> settleTeacherUnpaidSessions(Teacher teacher) async {
    final db = await _databaseService.database;
    final today = todayIso();

    return db.transaction((txn) async {
      final unpaidRows = await txn.query(
        'class_sessions',
        where: 'teacher_id = ? AND teacher_paid = 0 AND teacher_rate > 0',
        whereArgs: [teacher.id],
      );

      if (unpaidRows.isEmpty) return 0.0;

      final totalToPay = unpaidRows.fold<double>(
        0.0,
        (sum, row) => sum + ((row['teacher_rate'] as num?)?.toDouble() ?? 0.0),
      );
      final classesCount = unpaidRows.length;

      await txn.update(
        'class_sessions',
        {'teacher_paid': 1},
        where: 'teacher_id = ? AND teacher_paid = 0 AND teacher_rate > 0',
        whereArgs: [teacher.id],
      );

      if (totalToPay > 0) {
        await txn.insert('expenses', {
          'category': 'Pago a Profesores',
          'description':
              'Liquidación ${teacher.name} ($classesCount ${classesCount == 1 ? "clase dictada" : "clases dictadas"})',
          'amount': totalToPay,
          'expense_date': today,
          'modality': Modality.academia.name,
        });
      }

      return totalToPay;
    });
  }

  // ---------------------------------------------------------------------------
  // GASTOS Y BALANCE FINANCIERO
  // ---------------------------------------------------------------------------

  Future<List<Expense>> getExpenses() async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'expenses',
      orderBy: 'expense_date DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> addExpense({
    required String category,
    required String description,
    required double amount,
    required Modality modality,
    String paymentMethod = 'Efectivo',
    String? expenseDate,
  }) async {
    final db = await _databaseService.database;
    return db.insert('expenses', {
      'category': category.trim(),
      'description': description.trim(),
      'amount': amount,
      'expense_date': expenseDate ?? todayIso(),
      'modality': modality.name,
      'payment_method': paymentMethod.trim().isNotEmpty
          ? paymentMethod.trim()
          : 'Efectivo',
    });
  }

  Future<void> updateExpense({
    required int expenseId,
    required String category,
    required String description,
    required double amount,
    required Modality modality,
    required String expenseDate,
    required String paymentMethod,
  }) async {
    final db = await _databaseService.database;
    await db.update(
      'expenses',
      {
        'category': category.trim(),
        'description': description.trim(),
        'amount': amount,
        'expense_date': expenseDate.trim(),
        'modality': modality.name,
        'payment_method': paymentMethod.trim().isNotEmpty
            ? paymentMethod.trim()
            : 'Efectivo',
      },
      where: 'id = ?',
      whereArgs: [expenseId],
    );
  }

  Future<void> deleteExpense(int expenseId) async {
    final db = await _databaseService.database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [expenseId]);
  }

  Future<List<ExtraIncome>> getExtraIncomes() async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'extra_incomes',
      orderBy: 'income_date DESC, id DESC',
    );
    return rows.map(ExtraIncome.fromMap).toList();
  }

  Future<int> addExtraIncome({
    required String category,
    required String description,
    required double amount,
    required Modality modality,
    String paymentMethod = 'Nequi',
    String? incomeDate,
  }) async {
    final db = await _databaseService.database;
    return db.insert('extra_incomes', {
      'category': category.trim(),
      'description': description.trim(),
      'amount': amount,
      'income_date': incomeDate ?? todayIso(),
      'modality': modality.name,
      'payment_method': paymentMethod.trim().isNotEmpty
          ? paymentMethod.trim()
          : 'Nequi',
    });
  }

  Future<void> updateExtraIncome({
    required int incomeId,
    required String category,
    required String description,
    required double amount,
    required Modality modality,
    required String paymentMethod,
    required String incomeDate,
  }) async {
    final db = await _databaseService.database;
    await db.update(
      'extra_incomes',
      {
        'category': category.trim(),
        'description': description.trim(),
        'amount': amount,
        'income_date': incomeDate.trim(),
        'modality': modality.name,
        'payment_method': paymentMethod.trim().isNotEmpty
            ? paymentMethod.trim()
            : 'Nequi',
      },
      where: 'id = ?',
      whereArgs: [incomeId],
    );
  }

  Future<void> deleteExtraIncome(int incomeId) async {
    final db = await _databaseService.database;
    await db.delete('extra_incomes', where: 'id = ?', whereArgs: [incomeId]);
  }

  Future<List<FinanceCategory>> getFinanceCategories() async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'finance_categories',
      orderBy: 'type ASC, is_default DESC, name ASC',
    );
    return rows.map(FinanceCategory.fromMap).toList();
  }

  Future<int> saveFinanceCategory({
    int? id,
    required String type,
    required String name,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 0;
    final db = await _databaseService.database;

    if (id != null) {
      return db.transaction((txn) async {
        final existing = await txn.query(
          'finance_categories',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (existing.isEmpty) return id;
        final oldName = existing.first['name'] as String? ?? '';
        final catType = existing.first['type'] as String? ?? type;
        await txn.update(
          'finance_categories',
          {'name': trimmed},
          where: 'id = ?',
          whereArgs: [id],
        );
        if (oldName.isNotEmpty && oldName != trimmed) {
          if (catType == 'income') {
            await txn.update(
              'extra_incomes',
              {'category': trimmed},
              where: 'category = ?',
              whereArgs: [oldName],
            );
          } else {
            await txn.update(
              'expenses',
              {'category': trimmed},
              where: 'category = ?',
              whereArgs: [oldName],
            );
          }
        }
        return id;
      });
    }

    final duplicate = await db.query(
      'finance_categories',
      where: 'type = ? AND LOWER(name) = LOWER(?)',
      whereArgs: [type, trimmed],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      return (duplicate.first['id'] as num).toInt();
    }

    return db.insert('finance_categories', {
      'type': type,
      'name': trimmed,
      'is_default': 0,
    });
  }

  Future<void> deleteFinanceCategory(int categoryId) async {
    final db = await _databaseService.database;
    await db.delete(
      'finance_categories',
      where: 'id = ?',
      whereArgs: [categoryId],
    );
  }

  Future<FinancialSummary> getFinancialSummary({String? periodMonth}) async {
    final db = await _databaseService.database;
    final hasMonth = periodMonth != null && periodMonth.trim().isNotEmpty;
    final monthArg = hasMonth ? [periodMonth.trim()] : <Object?>[];

    final incomeRows = await db.rawQuery('''
      SELECT
        s.modality AS modality,
        COALESCE(SUM(p.amount), 0) AS total_income
      FROM payment_transactions p
      JOIN students s ON s.id = p.student_id
      ${hasMonth ? 'WHERE substr(p.payment_date, 1, 7) = ?' : ''}
      GROUP BY s.modality
    ''', monthArg);

    double academiaIncome = 0;
    double particularIncome = 0;
    for (final row in incomeRows) {
      final mod = row['modality'] as String?;
      final amt = (row['total_income'] as num?)?.toDouble() ?? 0.0;
      if (mod == 'particular') {
        particularIncome += amt;
      } else {
        academiaIncome += amt;
      }
    }

    final extraIncomeRows = await db.rawQuery('''
      SELECT
        modality,
        COALESCE(SUM(amount), 0) AS total_extra
      FROM extra_incomes
      ${hasMonth ? 'WHERE substr(income_date, 1, 7) = ?' : ''}
      GROUP BY modality
    ''', monthArg);

    double academiaExtraIncome = 0;
    double particularExtraIncome = 0;
    for (final row in extraIncomeRows) {
      final mod = row['modality'] as String?;
      final amt = (row['total_extra'] as num?)?.toDouble() ?? 0.0;
      if (mod == 'particular') {
        particularExtraIncome += amt;
      } else {
        academiaExtraIncome += amt;
      }
    }
    academiaIncome += academiaExtraIncome;
    particularIncome += particularExtraIncome;

    final receivableRows = await db.rawQuery('''
      SELECT
        s.modality AS modality,
        COALESCE(SUM(CASE WHEN bc.total_price > bc.amount_paid THEN (bc.total_price - bc.amount_paid) ELSE 0 END), 0) AS pending_due
      FROM billing_cycles bc
      JOIN students s ON s.id = bc.student_id
      WHERE ${hasMonth ? 'bc.period_month = ?' : 'bc.is_active = 1'} AND s.is_active = 1
      GROUP BY s.modality
    ''', monthArg);

    double academiaPending = 0;
    double particularPending = 0;
    for (final row in receivableRows) {
      final mod = row['modality'] as String?;
      final amt = (row['pending_due'] as num?)?.toDouble() ?? 0.0;
      if (mod == 'particular') {
        particularPending += amt;
      } else {
        academiaPending += amt;
      }
    }

    final expenseRows = await db.rawQuery('''
      SELECT
        modality,
        COALESCE(SUM(amount), 0) AS total_expense
      FROM expenses
      ${hasMonth ? 'WHERE substr(expense_date, 1, 7) = ?' : ''}
      GROUP BY modality
    ''', monthArg);

    double academiaExpenses = 0;
    double particularExpenses = 0;
    for (final row in expenseRows) {
      final mod = row['modality'] as String?;
      final amt = (row['total_expense'] as num?)?.toDouble() ?? 0.0;
      if (mod == 'particular') {
        particularExpenses += amt;
      } else {
        academiaExpenses += amt;
      }
    }

    final unpaidTeachersRows = await db.rawQuery('''
      SELECT COALESCE(SUM(teacher_rate), 0) AS unpaid_total
      FROM class_sessions
      WHERE teacher_paid = 0 AND teacher_rate > 0
      ${hasMonth ? 'AND substr(session_date, 1, 7) = ?' : ''}
    ''', monthArg);
    final unpaidTeachersTotal =
        (unpaidTeachersRows.first['unpaid_total'] as num?)?.toDouble() ?? 0.0;

    return FinancialSummary(
      academiaIncome: academiaIncome,
      particularIncome: particularIncome,
      academiaPendingReceivables: academiaPending,
      particularPendingReceivables: particularPending,
      academiaExpenses: academiaExpenses,
      particularExpenses: particularExpenses,
      unpaidTeachersTotal: unpaidTeachersTotal,
      academiaExtraIncome: academiaExtraIncome,
      particularExtraIncome: particularExtraIncome,
    );
  }

  Future<List<MonthlyFinancePoint>> getMonthlyFinanceSeries({
    int months = 6,
    String? anchorMonth,
  }) async {
    final db = await _databaseService.database;
    final baseMonth = anchorMonth ?? PeriodHelper.currentMonthIso();
    final targetMonths = <String>[
      for (int i = months - 1; i >= 0; i--)
        PeriodHelper.addMonths(baseMonth, -i),
    ];

    final incomeRows = await db.rawQuery('''
      SELECT substr(payment_date, 1, 7) AS ym, COALESCE(SUM(amount), 0) AS total
      FROM payment_transactions
      GROUP BY ym
    ''');
    final extraIncomeRows = await db.rawQuery('''
      SELECT substr(income_date, 1, 7) AS ym, COALESCE(SUM(amount), 0) AS total
      FROM extra_incomes
      GROUP BY ym
    ''');
    final expenseRows = await db.rawQuery('''
      SELECT substr(expense_date, 1, 7) AS ym, COALESCE(SUM(amount), 0) AS total
      FROM expenses
      GROUP BY ym
    ''');

    final incomeMap = <String, double>{};
    for (final r in incomeRows) {
      final ym = r['ym'];
      if (ym is String) {
        incomeMap[ym] =
            (incomeMap[ym] ?? 0.0) + ((r['total'] as num?)?.toDouble() ?? 0.0);
      }
    }
    for (final r in extraIncomeRows) {
      final ym = r['ym'];
      if (ym is String) {
        incomeMap[ym] =
            (incomeMap[ym] ?? 0.0) + ((r['total'] as num?)?.toDouble() ?? 0.0);
      }
    }
    final expenseMap = <String, double>{
      for (final r in expenseRows)
        if (r['ym'] is String)
          r['ym'] as String: (r['total'] as num?)?.toDouble() ?? 0.0,
    };

    const shortNames = [
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];

    return targetMonths.map((ym) {
      final parts = ym.split('-');
      final mIdx = (int.tryParse(parts.length == 2 ? parts[1] : '') ?? 1) - 1;
      final label = shortNames[mIdx.clamp(0, 11)];
      return MonthlyFinancePoint(
        periodMonth: ym,
        shortLabel: label,
        income: incomeMap[ym] ?? 0.0,
        expenses: expenseMap[ym] ?? 0.0,
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // BACKUP JSON (EXPORTAR E IMPORTAR) Y TUTORIAL GUIADO
  // ---------------------------------------------------------------------------

  Future<String> exportBackupJson() => _databaseService.exportBackupJson();

  Future<void> importBackupJson(String jsonString) =>
      _databaseService.importBackupJson(jsonString);

  Future<void> clearDemoDataAndCompleteOnboarding() =>
      _databaseService.clearDemoDataAndCompleteOnboarding();

  Future<void> ensureDemoDataLoaded() =>
      _databaseService.ensureDemoDataLoaded();
}
