import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../../domain/models/models.dart';

class DatabaseService {
  DatabaseService({Database? injectedDatabase}) : _db = injectedDatabase;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  static Future<DatabaseService> createInMemory({
    DatabaseFactory? factory,
    bool seedDemoData = false,
    bool onboardingCompleted = true,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    await dbFactory.deleteDatabase(inMemoryDatabasePath);
    final db = await dbFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 5,
        singleInstance: false,
        onOpen: _ensureIndexes,
        onCreate: (db, version) async {
          await _createSchema(db);
          await _seedInitialSettingsAndOwner(
            db,
            onboardingCompleted: onboardingCompleted,
          );
          if (seedDemoData) {
            await _seedSampleData(db);
          }
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
              'ALTER TABLE app_settings ADD COLUMN onboarding_completed INTEGER NOT NULL DEFAULT 0',
            );
          }
          if (oldVersion < 3) {
            await upgradeSchemaToV3(db);
          }
          if (oldVersion < 4) {
            await upgradeSchemaToV4(db);
          }
          if (oldVersion < 5) {
            await upgradeSchemaToV5(db);
          }
        },
      ),
    );
    return DatabaseService(injectedDatabase: db);
  }

  Future<Database> _initDatabase() async {
    final dbFolder = await getDatabasesPath();
    final dbPath = p.join(dbFolder, 'music_academy_manager.db');

    return openDatabase(
      dbPath,
      version: 5,
      onOpen: _ensureIndexes,
      onCreate: (db, version) async {
        await _createSchema(db);
        await _seedInitialSettingsAndOwner(db, onboardingCompleted: false);
        await _seedSampleData(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE app_settings ADD COLUMN onboarding_completed INTEGER NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 3) {
          await upgradeSchemaToV3(db);
        }
        if (oldVersion < 4) {
          await upgradeSchemaToV4(db);
        }
        if (oldVersion < 5) {
          await upgradeSchemaToV5(db);
        }
      },
    );
  }

  static Future<void> _ensureIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_billing_cycles_student_active ON billing_cycles(student_id, is_active)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_billing_cycles_period ON billing_cycles(period_month, status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_class_sessions_student ON class_sessions(student_id, session_date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_class_sessions_teacher_paid ON class_sessions(teacher_id, teacher_paid)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_payments_student ON payment_transactions(student_id, payment_date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_enrollments_schedule_student ON schedule_enrollments(schedule_id, student_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_extra_incomes_date ON extra_incomes(income_date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_finance_categories_type ON finance_categories(type)',
    );
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE app_settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        academy_name TEXT NOT NULL,
        owner_teacher_name TEXT NOT NULL,
        owner_phone TEXT NOT NULL,
        country_code TEXT NOT NULL,
        currency_code TEXT NOT NULL,
        payment_instructions TEXT NOT NULL,
        default_monthly_classes INTEGER NOT NULL DEFAULT 4,
        onboarding_completed INTEGER NOT NULL DEFAULT 0,
        planning_start_month TEXT NOT NULL DEFAULT '',
        theme_mode TEXT NOT NULL DEFAULT 'system'
      )
    ''');

    await db.execute('''
      CREATE TABLE rooms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color_hex TEXT NOT NULL DEFAULT '#3949AB',
        is_active INTEGER NOT NULL DEFAULT 1,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE teachers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        instruments TEXT NOT NULL,
        default_rate_per_class REAL NOT NULL DEFAULT 0,
        is_owner INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE students (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        guardian_name TEXT NOT NULL,
        guardian_phone TEXT NOT NULL,
        modality TEXT NOT NULL,
        instrument TEXT NOT NULL,
        teacher_id INTEGER NOT NULL,
        default_billing_type TEXT NOT NULL,
        default_pack_size INTEGER NOT NULL DEFAULT 4,
        default_price REAL NOT NULL DEFAULT 0,
        custom_teacher_rate REAL,
        general_notes TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        is_scholarship INTEGER NOT NULL DEFAULT 0,
        scholarship_percent REAL NOT NULL DEFAULT 0,
        scholarship_type TEXT NOT NULL DEFAULT 'percent',
        scholarship_value REAL NOT NULL DEFAULT 0,
        scholarship_reason TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (teacher_id) REFERENCES teachers(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE student_instruments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id INTEGER NOT NULL,
        instrument TEXT NOT NULL,
        teacher_id INTEGER NOT NULL,
        custom_teacher_rate REAL,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
        FOREIGN KEY (teacher_id) REFERENCES teachers(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE billing_cycles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        billing_type TEXT NOT NULL,
        total_classes INTEGER NOT NULL,
        classes_taken INTEGER NOT NULL DEFAULT 0,
        total_price REAL NOT NULL,
        amount_paid REAL NOT NULL DEFAULT 0,
        start_date TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        period_month TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'active',
        base_price REAL NOT NULL DEFAULT 0,
        discount_percent REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE payment_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cycle_id INTEGER NOT NULL,
        student_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        payment_date TEXT NOT NULL,
        method TEXT NOT NULL,
        notes TEXT NOT NULL,
        FOREIGN KEY (cycle_id) REFERENCES billing_cycles(id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE class_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cycle_id INTEGER NOT NULL,
        student_id INTEGER NOT NULL,
        teacher_id INTEGER NOT NULL,
        session_date TEXT NOT NULL,
        status TEXT NOT NULL,
        counts_as_taken INTEGER NOT NULL DEFAULT 1,
        topic_notes TEXT NOT NULL,
        homework TEXT NOT NULL,
        teacher_rate REAL NOT NULL DEFAULT 0,
        teacher_paid INTEGER NOT NULL DEFAULT 0,
        instrument TEXT NOT NULL DEFAULT '',
        advance_id INTEGER,
        FOREIGN KEY (cycle_id) REFERENCES billing_cycles(id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
        FOREIGN KEY (teacher_id) REFERENCES teachers(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE class_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL DEFAULT '',
        day_of_week INTEGER NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL DEFAULT '',
        duration_minutes INTEGER NOT NULL DEFAULT 60,
        room_id INTEGER,
        room_name TEXT NOT NULL DEFAULT 'Salón 1',
        teacher_id INTEGER NOT NULL,
        instrument TEXT NOT NULL DEFAULT 'Guitarra',
        is_active INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (room_id) REFERENCES rooms(id),
        FOREIGN KEY (teacher_id) REFERENCES teachers(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE schedule_enrollments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        schedule_id INTEGER NOT NULL,
        student_id INTEGER NOT NULL,
        instrument TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (schedule_id) REFERENCES class_schedules(id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE schedule_slots (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id INTEGER NOT NULL,
        teacher_id INTEGER NOT NULL,
        day_of_week INTEGER NOT NULL,
        start_time TEXT NOT NULL,
        duration_minutes INTEGER NOT NULL DEFAULT 60,
        room TEXT NOT NULL,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
        FOREIGN KEY (teacher_id) REFERENCES teachers(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE teacher_advances (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        teacher_id INTEGER NOT NULL,
        period_month TEXT NOT NULL,
        amount REAL NOT NULL,
        prepaid_classes_count INTEGER,
        covers_full_month INTEGER NOT NULL DEFAULT 1,
        payment_date TEXT NOT NULL,
        payment_method TEXT NOT NULL DEFAULT 'Nequi',
        notes TEXT NOT NULL DEFAULT '',
        expense_id INTEGER,
        FOREIGN KEY (teacher_id) REFERENCES teachers(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        expense_date TEXT NOT NULL,
        modality TEXT NOT NULL,
        payment_method TEXT NOT NULL DEFAULT 'Efectivo'
      )
    ''');

    await db.execute('''
      CREATE TABLE extra_incomes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        income_date TEXT NOT NULL,
        modality TEXT NOT NULL,
        payment_method TEXT NOT NULL DEFAULT 'Nequi'
      )
    ''');

    await db.execute('''
      CREATE TABLE finance_categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        name TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  /// Migra una base de datos existente de v2 a v3 preservando todos los datos.
  static Future<void> upgradeSchemaToV3(DatabaseExecutor db) async {
    Future<void> safeAlter(String sql) async {
      try {
        await db.execute(sql);
      } catch (_) {
        // La columna ya existe
      }
    }

    await safeAlter(
      "ALTER TABLE app_settings ADD COLUMN planning_start_month TEXT NOT NULL DEFAULT ''",
    );
    await safeAlter(
      'ALTER TABLE students ADD COLUMN is_scholarship INTEGER NOT NULL DEFAULT 0',
    );
    await safeAlter(
      'ALTER TABLE students ADD COLUMN scholarship_percent REAL NOT NULL DEFAULT 0',
    );
    await safeAlter(
      "ALTER TABLE students ADD COLUMN scholarship_reason TEXT NOT NULL DEFAULT ''",
    );
    await safeAlter(
      "ALTER TABLE billing_cycles ADD COLUMN period_month TEXT NOT NULL DEFAULT ''",
    );
    await safeAlter(
      "ALTER TABLE billing_cycles ADD COLUMN status TEXT NOT NULL DEFAULT 'active'",
    );
    await safeAlter(
      'ALTER TABLE billing_cycles ADD COLUMN base_price REAL NOT NULL DEFAULT 0',
    );
    await safeAlter(
      'ALTER TABLE billing_cycles ADD COLUMN discount_percent REAL NOT NULL DEFAULT 0',
    );
    await safeAlter(
      "ALTER TABLE class_sessions ADD COLUMN instrument TEXT NOT NULL DEFAULT ''",
    );
    await safeAlter('ALTER TABLE class_sessions ADD COLUMN advance_id INTEGER');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS rooms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color_hex TEXT NOT NULL DEFAULT '#3949AB',
        is_active INTEGER NOT NULL DEFAULT 1,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS student_instruments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id INTEGER NOT NULL,
        instrument TEXT NOT NULL,
        teacher_id INTEGER NOT NULL,
        custom_teacher_rate REAL,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
        FOREIGN KEY (teacher_id) REFERENCES teachers(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS class_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL DEFAULT '',
        day_of_week INTEGER NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL DEFAULT '',
        duration_minutes INTEGER NOT NULL DEFAULT 60,
        room_id INTEGER,
        room_name TEXT NOT NULL DEFAULT 'Salón 1',
        teacher_id INTEGER NOT NULL,
        instrument TEXT NOT NULL DEFAULT 'Guitarra',
        is_active INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (room_id) REFERENCES rooms(id),
        FOREIGN KEY (teacher_id) REFERENCES teachers(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS schedule_enrollments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        schedule_id INTEGER NOT NULL,
        student_id INTEGER NOT NULL,
        instrument TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (schedule_id) REFERENCES class_schedules(id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS teacher_advances (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        teacher_id INTEGER NOT NULL,
        period_month TEXT NOT NULL,
        amount REAL NOT NULL,
        prepaid_classes_count INTEGER,
        covers_full_month INTEGER NOT NULL DEFAULT 1,
        payment_date TEXT NOT NULL,
        payment_method TEXT NOT NULL DEFAULT 'Nequi',
        notes TEXT NOT NULL DEFAULT '',
        expense_id INTEGER,
        FOREIGN KEY (teacher_id) REFERENCES teachers(id) ON DELETE CASCADE
      )
    ''');

    // Sembrar salones por defecto si la tabla está vacía
    final existingRooms = await db.query('rooms');
    final roomIdByName = <String, int>{};
    for (final r in existingRooms) {
      roomIdByName[(r['name'] as String).trim()] = (r['id'] as num).toInt();
    }
    if (existingRooms.isEmpty) {
      final defaults = [
        ('Salón 1', '#3949AB', 1),
        ('Salón 2', '#5E35B1', 2),
        ('Domicilio', '#00796B', 3),
        ('Virtual', '#0277BD', 4),
      ];
      for (final (name, color, order) in defaults) {
        final id = await db.insert('rooms', {
          'name': name,
          'color_hex': color,
          'is_active': 1,
          'sort_order': order,
        });
        roomIdByName[name] = id;
      }
    }

    // Backfill billing_cycles
    await db.execute('''
      UPDATE billing_cycles
      SET
        period_month = CASE
          WHEN length(start_date) >= 7 THEN substr(start_date, 1, 7)
          ELSE '${PeriodHelper.currentMonthIso()}'
        END,
        status = CASE WHEN is_active = 1 THEN 'active' ELSE 'completed' END,
        base_price = CASE WHEN base_price <= 0 THEN total_price ELSE base_price END
      WHERE period_month = ''
    ''');

    // Backfill student_instruments si está vacía
    final existingSi = await db.query('student_instruments', limit: 1);
    if (existingSi.isEmpty) {
      final students = await db.query('students');
      for (final s in students) {
        await db.insert('student_instruments', {
          'student_id': s['id'],
          'instrument': s['instrument'] ?? 'Guitarra',
          'teacher_id': s['teacher_id'] ?? 1,
          'custom_teacher_rate': s['custom_teacher_rate'],
        });
      }
    }

    // Migrar schedule_slots antiguos a class_schedules + schedule_enrollments
    final existingSchedules = await db.query('class_schedules', limit: 1);
    if (existingSchedules.isEmpty) {
      final oldSlots = await db.rawQuery('''
        SELECT ss.*, s.instrument AS student_instrument
        FROM schedule_slots ss
        LEFT JOIN students s ON s.id = ss.student_id
        ORDER BY ss.day_of_week ASC, ss.start_time ASC, ss.id ASC
      ''');

      final scheduleIdByKey = <String, int>{};
      for (final slot in oldSlots) {
        final day = (slot['day_of_week'] as num?)?.toInt() ?? 1;
        final start = (slot['start_time'] as String?) ?? '16:00';
        final dur = (slot['duration_minutes'] as num?)?.toInt() ?? 60;
        final roomName = ((slot['room'] as String?) ?? 'Salón 1').trim();
        final teacherId = (slot['teacher_id'] as num?)?.toInt() ?? 1;
        final studentId = (slot['student_id'] as num).toInt();
        final inst = (slot['student_instrument'] as String?) ?? 'Guitarra';

        int? roomId = roomIdByName[roomName];
        if (roomId == null && roomName.isNotEmpty) {
          roomId = await db.insert('rooms', {
            'name': roomName,
            'color_hex': '#3949AB',
            'is_active': 1,
            'sort_order': roomIdByName.length + 1,
          });
          roomIdByName[roomName] = roomId;
        }

        final key = '$day|$start|$roomName|$teacherId';
        int scheduleId;
        if (scheduleIdByKey.containsKey(key)) {
          scheduleId = scheduleIdByKey[key]!;
        } else {
          scheduleId = await db.insert('class_schedules', {
            'title': '',
            'day_of_week': day,
            'start_time': start,
            'end_time': PeriodHelper.computeEndTime(start, dur),
            'duration_minutes': dur,
            'room_id': roomId,
            'room_name': roomName.isNotEmpty ? roomName : 'Salón 1',
            'teacher_id': teacherId,
            'instrument': inst,
            'is_active': 1,
          });
          scheduleIdByKey[key] = scheduleId;
        }

        await db.insert('schedule_enrollments', {
          'schedule_id': scheduleId,
          'student_id': studentId,
          'instrument': inst,
        });
      }
    }
  }

  /// Migra una base de datos existente de v3 a v4 preservando todos los datos.
  static Future<void> upgradeSchemaToV4(DatabaseExecutor db) async {
    try {
      await db.execute(
        "ALTER TABLE app_settings ADD COLUMN theme_mode TEXT NOT NULL DEFAULT 'system'",
      );
    } catch (_) {
      // La columna ya existe
    }
  }

  /// Migra una base de datos existente de v4 a v5 preservando todos los datos.
  static Future<void> upgradeSchemaToV5(DatabaseExecutor db) async {
    Future<void> safeAlter(String sql) async {
      try {
        await db.execute(sql);
      } catch (_) {
        // La columna ya existe
      }
    }

    await safeAlter(
      "ALTER TABLE students ADD COLUMN scholarship_type TEXT NOT NULL DEFAULT 'percent'",
    );
    await safeAlter(
      'ALTER TABLE students ADD COLUMN scholarship_value REAL NOT NULL DEFAULT 0',
    );
    await safeAlter(
      "ALTER TABLE expenses ADD COLUMN payment_method TEXT NOT NULL DEFAULT 'Efectivo'",
    );

    await db.execute('''
      UPDATE students
      SET scholarship_value = scholarship_percent
      WHERE is_scholarship = 1 AND scholarship_value = 0 AND scholarship_percent > 0
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS extra_incomes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        income_date TEXT NOT NULL,
        modality TEXT NOT NULL,
        payment_method TEXT NOT NULL DEFAULT 'Nequi'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS finance_categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        name TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await _seedDefaultFinanceCategories(db);
  }

  static Future<void> _seedDefaultFinanceCategories(DatabaseExecutor db) async {
    final existing = await db.query(
      'finance_categories',
      columns: ['id'],
      limit: 1,
    );
    if (existing.isNotEmpty) return;

    for (final name in Expense.standardCategories) {
      await db.insert('finance_categories', {
        'type': 'expense',
        'name': name,
        'is_default': 1,
      });
    }
    for (final name in ExtraIncome.standardCategories) {
      await db.insert('finance_categories', {
        'type': 'income',
        'name': name,
        'is_default': 1,
      });
    }
  }

  static Future<void> _seedInitialSettingsAndOwner(
    Database db, {
    bool onboardingCompleted = false,
  }) async {
    await db.insert('app_settings', {
      'id': 1,
      'academy_name': 'Mi Academia Musical',
      'owner_teacher_name': 'Profe Director (Yo)',
      'owner_phone': '3000000000',
      'country_code': '57',
      'currency_code': 'COP',
      'payment_instructions': 'Nequi / Daviplata: 300 000 0000',
      'default_monthly_classes': 4,
      'onboarding_completed': onboardingCompleted ? 1 : 0,
      'planning_start_month': PeriodHelper.currentMonthIso(),
      'theme_mode': 'system',
    });

    await db.insert('teachers', {
      'id': 1,
      'name': 'Profe Director (Yo)',
      'phone': '3000000000',
      'instruments': 'Guitarra, Piano, Técnica Vocal',
      'default_rate_per_class': 0,
      'is_owner': 1,
      'is_active': 1,
    });

    await _seedDefaultFinanceCategories(db);

    final defaultRooms = [
      ('Salón 1', '#3949AB', 1),
      ('Salón 2', '#5E35B1', 2),
      ('Domicilio', '#00796B', 3),
      ('Virtual', '#0277BD', 4),
    ];
    for (final (name, color, order) in defaultRooms) {
      await db.insert('rooms', {
        'name': name,
        'color_hex': color,
        'is_active': 1,
        'sort_order': order,
      });
    }
  }

  /// Borra todos los datos de ejemplo del tutorial guiado (alumnos, profes externos,
  /// sesiones, pagos, horarios y gastos), conserva únicamente el perfil personalizado
  /// de la academia, sus salones y su director (`is_owner = 1`), y marca el onboarding como completado.
  Future<void> clearDemoDataAndCompleteOnboarding() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('schedule_enrollments');
      await txn.delete('class_schedules');
      await txn.delete('schedule_slots');
      await txn.delete('student_instruments');
      await txn.delete('teacher_advances');
      await txn.delete('class_sessions');
      await txn.delete('payment_transactions');
      await txn.delete('billing_cycles');
      await txn.delete('students');
      await txn.delete('expenses');
      await txn.delete('extra_incomes');
      await txn.delete('teachers', where: 'is_owner = 0');
      await txn.update(
        'app_settings',
        {'onboarding_completed': 1},
        where: 'id = 1',
      );
    });
  }

  /// Si la base de datos está vacía y el usuario desea ver el tutorial guiado con datos de prueba,
  /// inserta los datos de demostración temporalmente en una sola transacción rápida.
  Future<void> ensureDemoDataLoaded() async {
    final db = await database;
    final existingStudents = await db.query('students', columns: ['id'], limit: 1);
    if (existingStudents.isEmpty) {
      await db.transaction((txn) async {
        await _seedSampleData(txn);
      });
    }
  }

  static Future<void> _seedSampleData(DatabaseExecutor db) async {
    // 2 profesores adicionales de la academia
    final profCamilaId = await db.insert('teachers', {
      'name': 'Profe Camila Restrepo',
      'phone': '3104567890',
      'instruments': 'Técnica Vocal / Canto, Piano / Teclado',
      'default_rate_per_class': 25000,
      'is_owner': 0,
      'is_active': 1,
    });

    final profAndresId = await db.insert('teachers', {
      'name': 'Profe Andrés Mejía',
      'phone': '3159876543',
      'instruments': 'Batería, Guitarra, Bajo Eléctrico',
      'default_rate_per_class': 28000,
      'is_owner': 0,
      'is_active': 1,
    });

    // Estudiante 1: Academia, con abono parcial (mitad pagada), 2 de 4 clases vistas
    final s1Id = await db.insert('students', {
      'full_name': 'Santiago Gómez',
      'phone': '3012345678',
      'guardian_name': 'Marcela Gómez (Mamá)',
      'guardian_phone': '3012345678',
      'modality': 'academia',
      'instrument': 'Guitarra',
      'teacher_id': 1,
      'default_billing_type': 'pack',
      'default_pack_size': 4,
      'default_price': 160000,
      'custom_teacher_rate': null,
      'general_notes': 'Nivel intermedio. Practicando arpegios y acordes con cejilla.',
      'is_active': 1,
      'created_at': '2026-10-01',
    });

    final c1Id = await db.insert('billing_cycles', {
      'student_id': s1Id,
      'title': 'Mensualidad Octubre (4 clases)',
      'billing_type': 'pack',
      'total_classes': 4,
      'classes_taken': 2,
      'total_price': 160000,
      'amount_paid': 80000,
      'start_date': '2026-10-01',
      'is_active': 1,
    });

    await db.insert('payment_transactions', {
      'cycle_id': c1Id,
      'student_id': s1Id,
      'amount': 80000,
      'payment_date': '2026-10-03',
      'method': 'Nequi',
      'notes': 'Abono primera quincena (50%)',
    });

    await db.insert('class_sessions', {
      'cycle_id': c1Id,
      'student_id': s1Id,
      'teacher_id': 1,
      'session_date': '2026-10-06',
      'status': 'vista',
      'counts_as_taken': 1,
      'topic_notes': 'Círculo armónico de Sol Mayor y ritmo de balada',
      'homework': 'Practicar cambio de Sol a Si menor a 70 BPM',
      'teacher_rate': 0,
      'teacher_paid': 1,
    });

    await db.insert('class_sessions', {
      'cycle_id': c1Id,
      'student_id': s1Id,
      'teacher_id': 1,
      'session_date': '2026-10-13',
      'status': 'vista',
      'counts_as_taken': 1,
      'topic_notes': 'Intro de "Lamento Boliviano" y rasgueo con apagado',
      'homework': 'Tocar verso y coro fluido con metrónomo',
      'teacher_rate': 0,
      'teacher_paid': 1,
    });

    await db.insert('schedule_slots', {
      'student_id': s1Id,
      'teacher_id': 1,
      'day_of_week': 2, // Martes
      'start_time': '16:00',
      'duration_minutes': 60,
      'room': 'Salón 1 - Academia',
    });

    // Estudiante 2: Academia (asignada a Profe Camila), Al día, 3 de 4 clases vistas
    final s2Id = await db.insert('students', {
      'full_name': 'Valentina Ríos',
      'phone': '3123456789',
      'guardian_name': '',
      'guardian_phone': '',
      'modality': 'academia',
      'instrument': 'Técnica Vocal / Canto',
      'teacher_id': profCamilaId,
      'default_billing_type': 'pack',
      'default_pack_size': 4,
      'default_price': 180000,
      'custom_teacher_rate': 25000,
      'general_notes': 'Respiración diafragmática, afinación y repertorio pop.',
      'is_active': 1,
      'created_at': '2026-10-01',
    });

    final c2Id = await db.insert('billing_cycles', {
      'student_id': s2Id,
      'title': 'Mensualidad Octubre (4 clases)',
      'billing_type': 'pack',
      'total_classes': 4,
      'classes_taken': 3,
      'total_price': 180000,
      'amount_paid': 180000,
      'start_date': '2026-10-02',
      'is_active': 1,
    });

    await db.insert('payment_transactions', {
      'cycle_id': c2Id,
      'student_id': s2Id,
      'amount': 180000,
      'payment_date': '2026-10-02',
      'method': 'Bancolombia / Transferencia',
      'notes': 'Pago completo mensualidad octubre',
    });

    for (final date in ['2026-10-05', '2026-10-12', '2026-10-19']) {
      await db.insert('class_sessions', {
        'cycle_id': c2Id,
        'student_id': s2Id,
        'teacher_id': profCamilaId,
        'session_date': date,
        'status': 'vista',
        'counts_as_taken': 1,
        'topic_notes': 'Vocalización en escalas mayores y colocación de voz mixta',
        'homework': '15 min diarios de lip trills y ensayo de canción',
        'teacher_rate': 25000,
        'teacher_paid': 0, // Pendiente por liquidar a la Profe Camila
      });
    }

    await db.insert('schedule_slots', {
      'student_id': s2Id,
      'teacher_id': profCamilaId,
      'day_of_week': 4, // Jueves
      'start_time': '17:00',
      'duration_minutes': 60,
      'room': 'Salón Vocal - Academia',
    });

    // Estudiante 3: Particular (Profe Director), Pendiente de pago, 1 de 4 clases vistas
    final s3Id = await db.insert('students', {
      'full_name': 'Mateo Herrera',
      'phone': '3208765432',
      'guardian_name': 'Carlos Herrera (Papá)',
      'guardian_phone': '3208765432',
      'modality': 'particular',
      'instrument': 'Piano / Teclado',
      'teacher_id': 1,
      'default_billing_type': 'pack',
      'default_pack_size': 4,
      'default_price': 220000,
      'custom_teacher_rate': null,
      'general_notes': 'Clase particular a domicilio. Lectura en clave de Sol y Fa.',
      'is_active': 1,
      'created_at': '2026-10-10',
    });

    final c3Id = await db.insert('billing_cycles', {
      'student_id': s3Id,
      'title': 'Paquete 4 Clases Domicilio',
      'billing_type': 'pack',
      'total_classes': 4,
      'classes_taken': 1,
      'total_price': 220000,
      'amount_paid': 0,
      'start_date': '2026-10-10',
      'is_active': 1,
    });

    await db.insert('class_sessions', {
      'cycle_id': c3Id,
      'student_id': s3Id,
      'teacher_id': 1,
      'session_date': '2026-10-14',
      'status': 'vista',
      'counts_as_taken': 1,
      'topic_notes': 'Independencia de manos en Do Mayor y Minuet en Sol',
      'homework': 'Practicar primeros 8 compases manos separadas',
      'teacher_rate': 0,
      'teacher_paid': 1,
    });

    await db.insert('schedule_slots', {
      'student_id': s3Id,
      'teacher_id': 1,
      'day_of_week': 3, // Miércoles
      'start_time': '18:30',
      'duration_minutes': 60,
      'room': 'Domicilio Alumno',
    });

    // Estudiante 4: Academia (Profe Andrés), Batería, Clase Suelta pendiente
    final s4Id = await db.insert('students', {
      'full_name': 'Lucía Fernández',
      'phone': '3187654321',
      'guardian_name': '',
      'guardian_phone': '',
      'modality': 'academia',
      'instrument': 'Batería',
      'teacher_id': profAndresId,
      'default_billing_type': 'single',
      'default_pack_size': 1,
      'default_price': 50000,
      'custom_teacher_rate': 28000,
      'general_notes': 'Toma clases sueltas de refuerzo rítmico para su banda.',
      'is_active': 1,
      'created_at': '2026-10-15',
    });

    final c4Id = await db.insert('billing_cycles', {
      'student_id': s4Id,
      'title': 'Clase Suelta Refuerzo Rock',
      'billing_type': 'single',
      'total_classes': 1,
      'classes_taken': 1,
      'total_price': 50000,
      'amount_paid': 50000,
      'start_date': '2026-10-17',
      'is_active': 1,
    });

    await db.insert('payment_transactions', {
      'cycle_id': c4Id,
      'student_id': s4Id,
      'amount': 50000,
      'payment_date': '2026-10-17',
      'method': 'Daviplata',
      'notes': 'Pago clase suelta batería',
    });

    await db.insert('class_sessions', {
      'cycle_id': c4Id,
      'student_id': s4Id,
      'teacher_id': profAndresId,
      'session_date': '2026-10-17',
      'status': 'vista',
      'counts_as_taken': 1,
      'topic_notes': 'Fills en semicorcheas y groove en 4/4 con bombo sincopado',
      'homework': 'Practicar rudimento paradiddle a 90 BPM',
      'teacher_rate': 28000,
      'teacher_paid': 0,
    });

    await db.insert('schedule_slots', {
      'student_id': s4Id,
      'teacher_id': profAndresId,
      'day_of_week': 6, // Sábado
      'start_time': '10:00',
      'duration_minutes': 60,
      'room': 'Cabina Insonorizada - Academia',
    });

    // Gastos de ejemplo de la academia
    await db.insert('expenses', {
      'category': 'Servicios Públicos',
      'description': 'Energía e Internet fibra óptica Academia',
      'amount': 145000,
      'expense_date': '2026-10-05',
      'modality': 'academia',
    });
    // Migrar también student_instruments y class_schedules de los datos de ejemplo
    await upgradeSchemaToV3(db);
  }

  Future<String> exportBackupJson() async {
    final db = await database;
    final data = <String, dynamic>{
      'version': 5,
      'exported_at': DateTime.now().toIso8601String(),
      'app_settings': await db.query('app_settings'),
      'rooms': await db.query('rooms'),
      'teachers': await db.query('teachers'),
      'students': await db.query('students'),
      'student_instruments': await db.query('student_instruments'),
      'billing_cycles': await db.query('billing_cycles'),
      'payment_transactions': await db.query('payment_transactions'),
      'class_sessions': await db.query('class_sessions'),
      'class_schedules': await db.query('class_schedules'),
      'schedule_enrollments': await db.query('schedule_enrollments'),
      'schedule_slots': await db.query('schedule_slots'),
      'teacher_advances': await db.query('teacher_advances'),
      'expenses': await db.query('expenses'),
      'extra_incomes': await db.query('extra_incomes'),
      'finance_categories': await db.query('finance_categories'),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<void> importBackupJson(String jsonString) async {
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete('schedule_enrollments');
      await txn.delete('class_schedules');
      await txn.delete('schedule_slots');
      await txn.delete('student_instruments');
      await txn.delete('teacher_advances');
      await txn.delete('class_sessions');
      await txn.delete('payment_transactions');
      await txn.delete('billing_cycles');
      await txn.delete('students');
      await txn.delete('teachers');
      await txn.delete('rooms');
      await txn.delete('expenses');
      await txn.delete('extra_incomes');
      await txn.delete('finance_categories');
      await txn.delete('app_settings');

      Future<void> insertRows(String table, dynamic rows) async {
        if (rows is List) {
          for (final item in rows) {
            if (item is Map<String, dynamic>) {
              await txn.insert(table, item);
            }
          }
        }
      }

      await insertRows('app_settings', decoded['app_settings']);
      await insertRows('rooms', decoded['rooms']);
      await insertRows('teachers', decoded['teachers']);
      await insertRows('students', decoded['students']);
      await insertRows('student_instruments', decoded['student_instruments']);
      await insertRows('billing_cycles', decoded['billing_cycles']);
      await insertRows('payment_transactions', decoded['payment_transactions']);
      await insertRows('class_sessions', decoded['class_sessions']);
      await insertRows('class_schedules', decoded['class_schedules']);
      await insertRows('schedule_enrollments', decoded['schedule_enrollments']);
      await insertRows('schedule_slots', decoded['schedule_slots']);
      await insertRows('teacher_advances', decoded['teacher_advances']);
      await insertRows('expenses', decoded['expenses']);
      await insertRows('extra_incomes', decoded['extra_incomes']);
      await insertRows('finance_categories', decoded['finance_categories']);

      await upgradeSchemaToV3(txn);
      await upgradeSchemaToV4(txn);
      await upgradeSchemaToV5(txn);
    });
  }
}
