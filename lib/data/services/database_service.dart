import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseService {
  DatabaseService({Database? injectedDatabase}) : _db = injectedDatabase;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  static Future<DatabaseService> createInMemory({
    bool seedDemoData = false,
    bool onboardingCompleted = true,
  }) async {
    sqfliteFfiInit();
    await databaseFactoryFfi.deleteDatabase(inMemoryDatabasePath);
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        singleInstance: false,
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
      ),
    );
    return DatabaseService(injectedDatabase: db);
  }

  Future<Database> _initDatabase() async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbFolder = await getDatabasesPath();
    final dbPath = p.join(dbFolder, 'music_academy_manager.db');

    return openDatabase(
      dbPath,
      version: 2,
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
      },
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
        onboarding_completed INTEGER NOT NULL DEFAULT 0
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
        FOREIGN KEY (cycle_id) REFERENCES billing_cycles(id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
        FOREIGN KEY (teacher_id) REFERENCES teachers(id)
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
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        expense_date TEXT NOT NULL,
        modality TEXT NOT NULL
      )
    ''');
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
  }

  /// Borra todos los datos de ejemplo del tutorial guiado (alumnos, profes externos,
  /// sesiones, pagos, horarios y gastos), conserva únicamente el perfil personalizado
  /// de la academia y su director (`is_owner = 1`), y marca el onboarding como completado.
  Future<void> clearDemoDataAndCompleteOnboarding() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('schedule_slots');
      await txn.delete('class_sessions');
      await txn.delete('payment_transactions');
      await txn.delete('billing_cycles');
      await txn.delete('students');
      await txn.delete('expenses');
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
  }

  Future<String> exportBackupJson() async {
    final db = await database;
    final data = <String, dynamic>{
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'app_settings': await db.query('app_settings'),
      'teachers': await db.query('teachers'),
      'students': await db.query('students'),
      'billing_cycles': await db.query('billing_cycles'),
      'payment_transactions': await db.query('payment_transactions'),
      'class_sessions': await db.query('class_sessions'),
      'schedule_slots': await db.query('schedule_slots'),
      'expenses': await db.query('expenses'),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<void> importBackupJson(String jsonString) async {
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete('schedule_slots');
      await txn.delete('class_sessions');
      await txn.delete('payment_transactions');
      await txn.delete('billing_cycles');
      await txn.delete('students');
      await txn.delete('teachers');
      await txn.delete('expenses');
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
      await insertRows('teachers', decoded['teachers']);
      await insertRows('students', decoded['students']);
      await insertRows('billing_cycles', decoded['billing_cycles']);
      await insertRows('payment_transactions', decoded['payment_transactions']);
      await insertRows('class_sessions', decoded['class_sessions']);
      await insertRows('schedule_slots', decoded['schedule_slots']);
      await insertRows('expenses', decoded['expenses']);
    });
  }
}
