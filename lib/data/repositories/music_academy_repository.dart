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

    return studentRows.map((row) {
      final studentId = (row['id'] as num).toInt();
      return Student.fromMap(
        row,
        activeCycle: activeCycleByStudent[studentId],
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

    return Student.fromMap(rows.first, activeCycle: activeCycle);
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
    final db = await _databaseService.database;
    final today = todayIso();

    return db.transaction((txn) async {
      final studentId = await txn.insert('students', {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'guardian_name': guardianName.trim(),
        'guardian_phone': guardianPhone.trim(),
        'modality': modality.name,
        'instrument': instrument.trim(),
        'teacher_id': teacherId,
        'default_billing_type': billingType.name,
        'default_pack_size': billingType == BillingType.single ? 1 : packSize,
        'default_price': price,
        'custom_teacher_rate': customTeacherRate,
        'general_notes': generalNotes.trim(),
        'is_active': 1,
        'created_at': today,
      });

      final totalClasses = billingType == BillingType.single ? 1 : packSize;
      final cycleTitle =
          initialCycleTitle.trim().isNotEmpty
              ? initialCycleTitle.trim()
              : (billingType == BillingType.single
                  ? 'Clase Suelta ($instrument)'
                  : 'Mensualidad / Paquete ($totalClasses clases)');

      final cycleId = await txn.insert('billing_cycles', {
        'student_id': studentId,
        'title': cycleTitle,
        'billing_type': billingType.name,
        'total_classes': totalClasses,
        'classes_taken': 0,
        'total_price': price,
        'amount_paid': initialPaymentAmount,
        'start_date': today,
        'is_active': 1,
      });

      if (initialPaymentAmount > 0) {
        await txn.insert('payment_transactions', {
          'cycle_id': cycleId,
          'student_id': studentId,
          'amount': initialPaymentAmount,
          'payment_date': today,
          'method': initialPaymentMethod,
          'notes':
              initialPaymentAmount >= price
                  ? 'Pago completo al inscribir'
                  : 'Abono inicial al inscribir',
        });
      }

      if (scheduleDayOfWeek != null &&
          scheduleStartTime != null &&
          scheduleStartTime.trim().isNotEmpty) {
        await txn.insert('schedule_slots', {
          'student_id': studentId,
          'teacher_id': teacherId,
          'day_of_week': scheduleDayOfWeek,
          'start_time': scheduleStartTime.trim(),
          'duration_minutes': scheduleDurationMinutes,
          'room':
              (scheduleRoom != null && scheduleRoom.trim().isNotEmpty)
                  ? scheduleRoom.trim()
                  : (modality == Modality.academia
                      ? 'Salón Academia'
                      : 'Particular / Domicilio'),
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
  }) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.update(
        'students',
        {
          'full_name': fullName.trim(),
          'phone': phone.trim(),
          'guardian_name': guardianName.trim(),
          'guardian_phone': guardianPhone.trim(),
          'modality': modality.name,
          'instrument': instrument.trim(),
          'teacher_id': teacherId,
          'default_billing_type': defaultBillingType.name,
          'default_pack_size':
              defaultBillingType == BillingType.single ? 1 : defaultPackSize,
          'default_price': defaultPrice,
          'custom_teacher_rate': customTeacherRate,
          'general_notes': generalNotes.trim(),
        },
        where: 'id = ?',
        whereArgs: [studentId],
      );

      if (updateCurrentCycleTotals) {
        await txn.update(
          'billing_cycles',
          {
            'total_classes':
                defaultBillingType == BillingType.single ? 1 : defaultPackSize,
            'total_price': defaultPrice,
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
  /// archivando el ciclo anterior para conservar todo el historial financiero y de asistencias.
  Future<int> startNewBillingCycle({
    required int studentId,
    required String title,
    required BillingType billingType,
    required int totalClasses,
    required double totalPrice,
    double initialPayment = 0,
    String paymentMethod = 'Nequi',
    String paymentNotes = '',
  }) async {
    final db = await _databaseService.database;
    final today = todayIso();

    return db.transaction((txn) async {
      await txn.update(
        'billing_cycles',
        {'is_active': 0},
        where: 'student_id = ? AND is_active = 1',
        whereArgs: [studentId],
      );

      final cycleId = await txn.insert('billing_cycles', {
        'student_id': studentId,
        'title': title.trim(),
        'billing_type': billingType.name,
        'total_classes': billingType == BillingType.single ? 1 : totalClasses,
        'classes_taken': 0,
        'total_price': totalPrice,
        'amount_paid': initialPayment,
        'start_date': today,
        'is_active': 1,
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
    final db = await _databaseService.database;
    final date = sessionDate ?? todayIso();
    final countsAsTaken = countsAsTakenOverride ?? status.defaultCountsAsTaken;

    await db.transaction((txn) async {
      // Determinar tarifa del profesor si no fue provista manualmente
      double appliedTeacherRate = 0.0;
      bool teacherPaid = true;

      final teacherRows = await txn.query(
        'teachers',
        where: 'id = ?',
        whereArgs: [teacherId],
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
              studentRows.isNotEmpty
                  ? (studentRows.first['custom_teacher_rate'] as num?)
                      ?.toDouble()
                  : null;
          final baseRate = customRate ?? teacher.defaultRatePerClass;
          appliedTeacherRate =
              teacherRateOverride ??
              (status.defaultPaysTeacher ? baseRate : 0.0);
          teacherPaid = appliedTeacherRate <= 0;
        }
      }

      await txn.insert('class_sessions', {
        'cycle_id': cycleId,
        'student_id': studentId,
        'teacher_id': teacherId,
        'session_date': date,
        'status': status.dbValue,
        'counts_as_taken': countsAsTaken ? 1 : 0,
        'topic_notes': topicNotes.trim(),
        'homework': homework.trim(),
        'teacher_rate': appliedTeacherRate,
        'teacher_paid': teacherPaid ? 1 : 0,
      });

      await _recalculateCycleClassesTaken(txn, cycleId);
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
        s.instrument AS instrument,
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
        s.instrument AS instrument,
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
  // AGENDA SEMANAL DE HORARIOS
  // ---------------------------------------------------------------------------

  Future<List<ScheduleSlot>> getScheduleSlots({int? studentId}) async {
    final db = await _databaseService.database;
    final whereClause = studentId != null ? 'WHERE ss.student_id = ?' : '';
    final args = studentId != null ? [studentId] : <Object?>[];

    final rows = await db.rawQuery('''
      SELECT
        ss.*,
        s.full_name AS student_name,
        s.instrument AS instrument,
        s.modality AS modality,
        t.name AS teacher_name
      FROM schedule_slots ss
      JOIN students s ON s.id = ss.student_id
      LEFT JOIN teachers t ON t.id = ss.teacher_id
      $whereClause
      ORDER BY ss.day_of_week ASC, ss.start_time ASC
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
  }) async {
    final db = await _databaseService.database;
    return db.insert('schedule_slots', {
      'student_id': studentId,
      'teacher_id': teacherId,
      'day_of_week': dayOfWeek,
      'start_time': startTime.trim(),
      'duration_minutes': durationMinutes,
      'room': room.trim(),
    });
  }

  Future<void> deleteScheduleSlot(int slotId) async {
    final db = await _databaseService.database;
    await db.delete('schedule_slots', where: 'id = ?', whereArgs: [slotId]);
  }

  // ---------------------------------------------------------------------------
  // LIQUIDACIÓN DE PROFESORES DE LA ACADEMIA
  // ---------------------------------------------------------------------------

  Future<List<TeacherPayrollSummary>> getTeacherPayrollSummaries() async {
    final db = await _databaseService.database;
    final teachers = await getTeachers(onlyActive: true);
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
        s.instrument AS instrument,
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

    return teachers.map((teacher) {
      return TeacherPayrollSummary(
        teacher: teacher,
        assignedStudentsCount: studentCountByTeacher[teacher.id] ?? 0,
        unpaidSessions: unpaidByTeacher[teacher.id] ?? const [],
        paidSessionsCount: paidCountByTeacher[teacher.id] ?? 0,
        paidTotalAmount: paidSumByTeacher[teacher.id] ?? 0.0,
      );
    }).toList();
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
    String? expenseDate,
  }) async {
    final db = await _databaseService.database;
    return db.insert('expenses', {
      'category': category.trim(),
      'description': description.trim(),
      'amount': amount,
      'expense_date': expenseDate ?? todayIso(),
      'modality': modality.name,
    });
  }

  Future<void> deleteExpense(int expenseId) async {
    final db = await _databaseService.database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [expenseId]);
  }

  Future<FinancialSummary> getFinancialSummary() async {
    final db = await _databaseService.database;

    final incomeRows = await db.rawQuery('''
      SELECT
        s.modality AS modality,
        COALESCE(SUM(p.amount), 0) AS total_income
      FROM payment_transactions p
      JOIN students s ON s.id = p.student_id
      GROUP BY s.modality
    ''');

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

    final receivableRows = await db.rawQuery('''
      SELECT
        s.modality AS modality,
        COALESCE(SUM(CASE WHEN bc.total_price > bc.amount_paid THEN (bc.total_price - bc.amount_paid) ELSE 0 END), 0) AS pending_due
      FROM billing_cycles bc
      JOIN students s ON s.id = bc.student_id
      WHERE bc.is_active = 1 AND s.is_active = 1
      GROUP BY s.modality
    ''');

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
      GROUP BY modality
    ''');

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
    ''');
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
    );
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
