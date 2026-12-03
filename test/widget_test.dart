import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_academy_manager/data/repositories/music_academy_repository.dart';
import 'package:music_academy_manager/data/services/database_service.dart';
import 'package:music_academy_manager/data/services/update_service.dart';
import 'package:music_academy_manager/domain/models/models.dart';
import 'package:music_academy_manager/domain/services/monthly_report_service.dart';
import 'package:music_academy_manager/domain/services/whatsapp_template_service.dart';
import 'package:music_academy_manager/main.dart';
import 'package:music_academy_manager/ui/view_models/app_view_model.dart';
import 'package:music_academy_manager/ui/view_models/update_view_model.dart';
import 'test_db_helper.dart';

class _FakeUpdateService implements UpdateService {
  _FakeUpdateService({
    this.isAvailable = true,
    this.patchNumber,
    this.availability = AppUpdateAvailability.upToDate,
    this.throwOnCheck = false,
  });

  @override
  final bool isAvailable;
  int? patchNumber;
  AppUpdateAvailability availability;
  bool throwOnCheck;

  @override
  Future<int?> readCurrentPatchNumber() async => patchNumber;

  @override
  Future<AppUpdateAvailability> checkForUpdate() async {
    if (throwOnCheck) {
      throw Exception('Sin conexión');
    }
    return availability;
  }

  @override
  Future<void> downloadUpdate() async {
    availability = AppUpdateAvailability.restartRequired;
  }
}

void main() {
  initTestDatabaseFactory();

  group('Music Academy & Private Classes Business Logic Tests', () {
    late DatabaseService dbService;
    late MusicAcademyRepository repository;
    late AppViewModel viewModel;

    setUp(() async {
      dbService = await createTestDb(seedDemoData: false);
      repository = MusicAcademyRepository(databaseService: dbService);
      viewModel = AppViewModel(repository: repository);
      await viewModel.loadAll();
    });

    test('Personalización de academia, formato COP y prefijo +57', () async {
      expect(CopFormatter.format(160000), contains('160.000'));
      expect(
        WhatsAppTemplateService.normalizePhone('3001234567', countryCode: '57'),
        equals('573001234567'),
      );

      final customSettings = viewModel.settings.copyWith(
        academyName: 'Academia Musical Pentagrama',
        ownerTeacherName: 'Profe Jose',
        paymentInstructions: 'Nequi: 300 999 8877',
      );
      await viewModel.updateSettings(customSettings);

      expect(viewModel.settings.academyName, 'Academia Musical Pentagrama');
      expect(viewModel.settings.ownerTeacherName, 'Profe Jose');
      expect(viewModel.teachers.first.name, 'Profe Jose');
    });

    test(
      'Control de abonos parciales, clases vistas, canceladas con/sin aviso y clases sueltas',
      () async {
        // 1. Crear estudiante de guitarra con paquete de 4 clases a $160.000 y abono inicial de $60.000
        final studentId = await viewModel.createStudent(
          fullName: 'Juan Pérez',
          phone: '3001112233',
          guardianName: 'María Pérez',
          guardianPhone: '3001112233',
          modality: Modality.particular,
          instrument: 'Guitarra',
          teacherId: 1,
          billingType: BillingType.pack,
          packSize: 4,
          price: 160000,
          generalNotes: 'Escalas pentatónicas',
          initialCycleTitle: 'Mensualidad Octubre',
          initialPaymentAmount: 60000,
          initialPaymentMethod: 'Nequi',
        );

        var student = viewModel.findStudentById(studentId)!;
        expect(student.paymentStatus, PaymentStatus.abonoParcial);
        expect(student.amountPaid, 60000);
        expect(student.balanceDue, 100000);
        expect(student.classesTaken, 0);
        expect(student.classesRemaining, 4);

        final cycleId = student.activeCycle!.id;

        // 2. Registrar clase VISTA -> descuenta 1 clase (quedan 3)
        await viewModel.recordClassSession(
          cycleId: cycleId,
          studentId: studentId,
          teacherId: 1,
          status: AttendanceStatus.vista,
          topicNotes: 'Acordes mayores y menores',
          homework: 'Practicar cambios a 60 BPM',
        );

        student = viewModel.findStudentById(studentId)!;
        expect(student.classesTaken, 1);
        expect(student.classesRemaining, 3);

        // 3. Registrar clase CANCELADA SIN AVISO -> por defecto SÍ descuenta clase (quedan 2)
        await viewModel.recordClassSession(
          cycleId: cycleId,
          studentId: studentId,
          teacherId: 1,
          status: AttendanceStatus.canceladaSinAviso,
          topicNotes: 'No asistió y no avisó',
          homework: '',
        );

        student = viewModel.findStudentById(studentId)!;
        expect(student.classesTaken, 2);
        expect(student.classesRemaining, 2);

        // 4. Registrar clase CANCELADA CON AVISO -> por defecto NO descuenta clase (siguen quedando 2)
        await viewModel.recordClassSession(
          cycleId: cycleId,
          studentId: studentId,
          teacherId: 1,
          status: AttendanceStatus.canceladaConAviso,
          topicNotes: 'Avisó con anticipación por cita médica',
          homework: '',
        );

        student = viewModel.findStudentById(studentId)!;
        expect(student.classesTaken, 2);
        expect(student.classesRemaining, 2);

        // 5. Registrar segundo abono de $100.000 -> queda AL DÍA ($0 pendiente)
        await viewModel.recordPayment(
          cycleId: cycleId,
          studentId: studentId,
          amount: 100000,
          method: 'Daviplata',
          notes: 'Pago saldo restante',
        );

        student = viewModel.findStudentById(studentId)!;
        expect(student.paymentStatus, PaymentStatus.alDia);
        expect(student.amountPaid, 160000);
        expect(student.balanceDue, 0);
      },
    );

    test(
      'Cálculo y liquidación de profesores de la academia por clase dictada',
      () async {
        // 1. Crear profesor de academia con pago fijo de $30.000 por clase dictada
        await viewModel.saveTeacher(
          name: 'Profe Laura Violín',
          phone: '3112223344',
          instruments: 'Violín',
          defaultRatePerClass: 30000,
        );

        final laura = viewModel.teachers.firstWhere(
          (t) => t.name.contains('Laura'),
        );

        // 2. Asignarle un alumno de Violín en la Academia
        final studentId = await viewModel.createStudent(
          fullName: 'Sofía Castro',
          phone: '3150001122',
          guardianName: '',
          guardianPhone: '',
          modality: Modality.academia,
          instrument: 'Violín',
          teacherId: laura.id,
          billingType: BillingType.pack,
          packSize: 4,
          price: 200000,
          generalNotes: 'Postura de arco',
          initialCycleTitle: 'Mensualidad Violín',
          initialPaymentAmount: 200000,
        );

        final cycleId = viewModel.findStudentById(studentId)!.activeCycle!.id;

        // 3. Dicta 2 clases vistas y 1 cancelada con aviso
        await viewModel.recordClassSession(
          cycleId: cycleId,
          studentId: studentId,
          teacherId: laura.id,
          status: AttendanceStatus.vista,
          topicNotes: 'Cuerdas al aire',
          homework: 'Arco largo',
        );
        await viewModel.recordClassSession(
          cycleId: cycleId,
          studentId: studentId,
          teacherId: laura.id,
          status: AttendanceStatus.vista,
          topicNotes: 'Primera posición en cuerda La',
          homework: 'Escala de La Mayor',
        );
        await viewModel.recordClassSession(
          cycleId: cycleId,
          studentId: studentId,
          teacherId: laura.id,
          status: AttendanceStatus.canceladaConAviso,
          topicNotes: 'Reprogramada para el viernes',
          homework: '',
        );

        // Verificar que se le deben 2 clases dictadas = $60.000
        var lauraPayroll = viewModel.teacherPayrolls.firstWhere(
          (p) => p.teacher.id == laura.id,
        );
        expect(lauraPayroll.unpaidClassesCount, 2);
        expect(lauraPayroll.unpaidTotalAmount, 60000);

        // 4. Liquidar pago a la profesora Laura
        final settledAmount = await viewModel.settleTeacherPayroll(laura);
        expect(settledAmount, 60000);

        lauraPayroll = viewModel.teacherPayrolls.firstWhere(
          (p) => p.teacher.id == laura.id,
        );
        expect(lauraPayroll.unpaidClassesCount, 0);
        expect(lauraPayroll.unpaidTotalAmount, 0);
        expect(lauraPayroll.paidTotalAmount, 60000);

        // Verificar que el gasto de $60.000 quedó registrado en las finanzas de la academia
        expect(viewModel.financialSummary.academiaIncome, 200000);
        expect(viewModel.financialSummary.academiaExpenses, 60000);
        expect(viewModel.financialSummary.academiaNetProfit, 140000);
      },
    );

    testWidgets('La interfaz principal carga y navega entre pestañas', (
      WidgetTester tester,
    ) async {
      late AppViewModel demoVm;
      await tester.runAsync(() async {
        final demoDb = await createTestDb(seedDemoData: true);
        final demoRepo = MusicAcademyRepository(databaseService: demoDb);
        demoVm = AppViewModel(repository: demoRepo);
        await demoVm.loadAll();
      });

      await tester.pumpWidget(MusicAcademyApp(viewModel: demoVm));
      await tester.pumpAndSettle();

      expect(find.text('Mi Academia Musical'), findsWidgets);
      expect(find.text('Al día'), findsOneWidget);

      // Navegar a la pestaña Alumnos
      await tester.tap(find.text('Alumnos'));
      await tester.pumpAndSettle();
      expect(find.text('Lucía Fernández'), findsWidgets);

      // Navegar a la pestaña Profes
      await tester.tap(find.text('Profes'));
      await tester.pumpAndSettle();
      expect(find.text('Profe Andrés Mejía'), findsWidgets);

      // Navegar a la pestaña Finanzas
      await tester.tap(find.text('Finanzas'));
      await tester.pumpAndSettle();
      expect(
        find.text('Utilidad Neta Total (Ingresos - Gastos)'),
        findsOneWidget,
      );
    });

    test(
      'Flujo de primera apertura: configuración inicial -> tutorial con datos de prueba -> limpieza a cero datos',
      () async {
        final firstRunDb = await createTestDb(
          seedDemoData: true,
          onboardingCompleted: false,
        );
        final firstRunRepo = MusicAcademyRepository(
          databaseService: firstRunDb,
        );
        final firstRunVm = AppViewModel(repository: firstRunRepo);
        await firstRunVm.loadAll();

        // 1. Al abrir por primera vez, requiere configuración inicial
        expect(firstRunVm.needsInitialSetup, isTrue);
        expect(firstRunVm.isInGuidedTutorial, isFalse);

        // 2. El usuario guarda el nombre de su academia y sus datos e inicia el tutorial guiado
        const customProfile = AcademySettings(
          academyName: 'Academia Musical Do Re Mi',
          ownerTeacherName: 'Profe Carlos',
          ownerPhone: '3005556677',
          countryCode: '57',
          currencyCode: 'COP',
          paymentInstructions: 'Nequi: 3005556677',
          defaultMonthlyClasses: 4,
        );
        await firstRunVm.saveProfileAndStartGuidedTutorial(customProfile);

        expect(firstRunVm.needsInitialSetup, isFalse);
        expect(firstRunVm.isInGuidedTutorial, isTrue);
        expect(firstRunVm.settings.academyName, 'Academia Musical Do Re Mi');
        expect(firstRunVm.settings.ownerTeacherName, 'Profe Carlos');
        // Durante el tutorial guiado, están visibles los 4 estudiantes de prueba y 3 profesores
        expect(firstRunVm.students.length, 4);
        expect(firstRunVm.teachers.length, 3);

        // 3. Al terminar el tutorial guiado, se borran todos los datos de prueba y queda en cero
        await firstRunVm.finishTutorialAndStartClean();

        expect(firstRunVm.isInGuidedTutorial, isFalse);
        expect(firstRunVm.needsInitialSetup, isFalse);
        expect(firstRunVm.settings.onboardingCompleted, isTrue);
        expect(firstRunVm.students, isEmpty);
        expect(firstRunVm.expenses, isEmpty);
        expect(firstRunVm.allPayments, isEmpty);
        expect(firstRunVm.scheduleSlots, isEmpty);
        // Solo queda el profesor titular con los datos que configuró el administrador
        expect(firstRunVm.teachers.length, 1);
        expect(firstRunVm.teachers.first.isOwner, isTrue);
        expect(firstRunVm.teachers.first.name, 'Profe Carlos');
      },
    );

    testWidgets(
      'Sin errores gráficos (overflow) en pantalla estrecha durante tutorial y elección de horarios',
      (WidgetTester tester) async {
        // Simular pantalla de celular compacta (360x780)
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        late AppViewModel vm;
        await tester.runAsync(() async {
          final db = await createTestDb(
            seedDemoData: true,
            onboardingCompleted: false,
          );
          final repo = MusicAcademyRepository(databaseService: db);
          vm = AppViewModel(repository: repo);
          await vm.loadAll();
        });

        await tester.pumpWidget(MusicAcademyApp(viewModel: vm));
        await tester.pumpAndSettle();

        // 1. Pantalla de Bienvenida inicial visible sin overflow
        expect(find.text('¡Bienvenido(a), Profe!'), findsOneWidget);

        // 2. Iniciar el tutorial guiado
        await tester.runAsync(() async {
          await vm.saveProfileAndStartGuidedTutorial(
            vm.settings.copyWith(
              academyName: 'Academia Pentagrama',
              ownerTeacherName: 'Profe Jose',
            ),
            ownerInstruments: 'Guitarra, Piano',
          );
        });
        await tester.pumpAndSettle();

        // Verificar que estamos en el Paso 1/5
        expect(
          find.textContaining('1/5 • Panel de Inicio'),
          findsOneWidget,
        );

        // 3. Avanzar al Paso 2/5 (Alumnos) y Paso 3/5 (Agenda)
        await tester.tap(find.text('Siguiente'));
        await tester.pumpAndSettle();
        expect(find.textContaining('2/5 • Estudiantes'), findsOneWidget);

        await tester.tap(find.text('Siguiente'));
        await tester.pumpAndSettle();
        expect(find.textContaining('3/5 • Agenda Semanal'), findsOneWidget);

        // 4. Abrir el modal de "Agendar Horario" y verificar que no hay overflow
        await tester.tap(find.text('Agendar Horario'));
        await tester.pumpAndSettle();
        expect(find.text('Guardar Horario en la Agenda'), findsOneWidget);

        // Cerrar modal de Agendar Horario
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        // 5. Avanzar a Paso 4/5 (Profes) y Paso 5/5 (Finanzas)
        await tester.tap(find.text('Siguiente'));
        await tester.pumpAndSettle();
        expect(find.textContaining('4/5 • Profesores'), findsOneWidget);

        await tester.tap(find.text('Siguiente'));
        await tester.pumpAndSettle();
        expect(find.textContaining('5/5 • Finanzas'), findsOneWidget);

        // 6. Volver a Inicio y abrir "Nuevo Estudiante" (que incluye selector de horario fijo semanal)
        await tester.tap(find.text('Inicio').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Nuevo Estudiante'));
        await tester.pumpAndSettle();
        expect(
          find.text('Asignar horario fijo semanal en la agenda'),
          findsOneWidget,
        );
      },
    );

    test(
      'Actualizaciones remotas (Shorebird): detección, descarga, reinicio y manejo offline',
      () async {
        final fakeService = _FakeUpdateService(
          isAvailable: true,
          patchNumber: 2,
          availability: AppUpdateAvailability.outdated,
        );
        final updateVm = UpdateViewModel(updateService: fakeService);

        await updateVm.initializeAndCheckSilently();
        expect(updateVm.currentPatchNumber, 2);
        expect(updateVm.versionLabel, 'v1.4.0 • Parche #2');
        expect(updateVm.state, AppUpdateState.available);
        expect(updateVm.shouldShowBanner, isTrue);

        final downloaded = await updateVm.downloadUpdate();
        expect(downloaded, isTrue);
        expect(updateVm.state, AppUpdateState.restartRequired);
        expect(updateVm.shouldShowBanner, isTrue);

        // Si falla la comprobación silenciosa al arrancar sin internet, no muestra error
        final offlineService = _FakeUpdateService(
          isAvailable: true,
          throwOnCheck: true,
        );
        final offlineVm = UpdateViewModel(updateService: offlineService);
        await offlineVm.initializeAndCheckSilently();
        expect(offlineVm.state, AppUpdateState.idle);
        expect(offlineVm.shouldShowBanner, isFalse);

        // Si el usuario busca manualmente sin internet, sí informa el error
        final manualResult = await offlineVm.checkForUpdateManually();
        expect(manualResult, AppUpdateState.error);
        expect(offlineVm.errorMessage, isNotNull);
      },
    );

    testWidgets(
      'Banner y tarjeta de actualizaciones Shorebird sin overflow en pantalla estrecha',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        late AppViewModel vm;
        await tester.runAsync(() async {
          final db = await createTestDb(seedDemoData: true);
          final repo = MusicAcademyRepository(databaseService: db);
          vm = AppViewModel(repository: repo);
          await vm.loadAll();
        });

        final fakeUpdateService = _FakeUpdateService(
          isAvailable: true,
          patchNumber: 1,
          availability: AppUpdateAvailability.outdated,
        );
        final updateVm = UpdateViewModel(updateService: fakeUpdateService);

        await tester.pumpWidget(
          MusicAcademyApp(viewModel: vm, updateViewModel: updateVm),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nueva actualización disponible'), findsOneWidget);

        await tester.tap(find.text('Descargar'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Actualización lista. Cierra y vuelve a abrir la app para aplicarla.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Finanzas'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Sistema'));
        await tester.pumpAndSettle();

        expect(
          find.text('Actualizaciones Remotas (Shorebird)'),
          findsOneWidget,
        );
        expect(find.text('v1.4.0 • Parche #1'), findsOneWidget);
      },
    );

    test(
      'Migración SQLite v2 -> v3 conserva alumnos y migra horarios y salones',
      () async {
        sqfliteFfiInit();
        final v2Db = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(
            version: 2,
            singleInstance: false,
            onCreate: (db, _) async {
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
                  onboarding_completed INTEGER NOT NULL DEFAULT 1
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
                  created_at TEXT NOT NULL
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
                  is_active INTEGER NOT NULL DEFAULT 1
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
                  teacher_paid INTEGER NOT NULL DEFAULT 0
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
                  room TEXT NOT NULL
                )
              ''');
              await db.insert('app_settings', {
                'id': 1,
                'academy_name': 'Academia Antigua',
                'owner_teacher_name': 'Profe Viejo',
                'owner_phone': '3001112233',
                'country_code': '57',
                'currency_code': 'COP',
                'payment_instructions': 'Nequi',
                'default_monthly_classes': 4,
                'onboarding_completed': 1,
              });
              await db.insert('teachers', {
                'id': 1,
                'name': 'Profe Viejo',
                'phone': '3001112233',
                'instruments': 'Guitarra',
                'default_rate_per_class': 0,
                'is_owner': 1,
                'is_active': 1,
              });
              await db.insert('students', {
                'id': 1,
                'full_name': 'Alumno Migrado',
                'phone': '3009998877',
                'guardian_name': '',
                'guardian_phone': '',
                'modality': 'academia',
                'instrument': 'Guitarra',
                'teacher_id': 1,
                'default_billing_type': 'pack',
                'default_pack_size': 4,
                'default_price': 160000,
                'general_notes': '',
                'is_active': 1,
                'created_at': '2026-10-01',
              });
              await db.insert('billing_cycles', {
                'id': 1,
                'student_id': 1,
                'title': 'Mensualidad Octubre',
                'billing_type': 'pack',
                'total_classes': 4,
                'classes_taken': 1,
                'total_price': 160000,
                'amount_paid': 160000,
                'start_date': '2026-10-01',
                'is_active': 1,
              });
              await db.insert('schedule_slots', {
                'id': 1,
                'student_id': 1,
                'teacher_id': 1,
                'day_of_week': 1,
                'start_time': '17:00',
                'duration_minutes': 60,
                'room': 'Iglesia',
              });
            },
          ),
        );

        await DatabaseService.upgradeSchemaToV3(v2Db);
        final migratedRepo = MusicAcademyRepository(
          databaseService: DatabaseService(injectedDatabase: v2Db),
        );
        final students = await migratedRepo.getStudents();
        final schedules = await migratedRepo.getClassSchedules();
        final rooms = await migratedRepo.getRooms();

        expect(students.length, 1);
        expect(students.first.fullName, 'Alumno Migrado');
        expect(students.first.enrolledInstruments.length, 1);
        expect(schedules.length, 1);
        expect(schedules.first.roomName, 'Iglesia');
        expect(schedules.first.enrollments.length, 1);
        expect(rooms.any((r) => r.name == 'Iglesia'), isTrue);
        await v2Db.close();
      },
    );

    test(
      'Horarios grupales (3 alumnos), salones renombrables y múltiples días por estudiante',
      () async {
        // 1. Renombrar "Salón 1" -> "Iglesia" y crear "Escuelita"
        final salon1 = viewModel.rooms.firstWhere((r) => r.name == 'Salón 1');
        await viewModel.saveRoom(id: salon1.id, name: 'Iglesia');
        final escuelitaId = await viewModel.saveRoom(name: 'Escuelita');

        // 2. Crear 3 estudiantes
        final ids = <int>[];
        for (final name in ['Ana', 'Luis', 'Sofía']) {
          final sid = await viewModel.createStudent(
            fullName: name,
            phone: '3000000000',
            guardianName: '',
            guardianPhone: '',
            modality: Modality.academia,
            instrument: 'Guitarra',
            teacherId: 1,
            billingType: BillingType.pack,
            packSize: 4,
            price: 160000,
            generalNotes: '',
            initialCycleTitle: 'Diciembre',
          );
          ids.add(sid);
        }

        // 3. Crear horario de Lunes 17:00-18:00 en "Iglesia" con los 3 estudiantes
        final mondaySchedId = await viewModel.saveClassSchedule(
          title: 'Grupo Lunes 5-6',
          dayOfWeek: 1,
          startTime: '17:00',
          durationMinutes: 60,
          roomId: salon1.id,
          roomName: 'Iglesia',
          teacherId: 1,
          instrument: 'Guitarra',
          enrolledStudentIds: ids,
        );

        // 4. Agregar un segundo día (Jueves 16:00 en Escuelita) para Ana
        await viewModel.saveClassSchedule(
          dayOfWeek: 4,
          startTime: '16:00',
          durationMinutes: 60,
          roomId: escuelitaId,
          roomName: 'Escuelita',
          teacherId: 1,
          instrument: 'Guitarra',
          enrolledStudentIds: [ids.first],
        );

        final sched = viewModel.classSchedules.firstWhere(
          (s) => s.id == mondaySchedId,
        );
        expect(sched.enrollments.length, 3);
        expect(sched.timeRangeLabel, '17:00 - 18:00');
        expect(sched.roomName, 'Iglesia');

        // Ana debe aparecer en 2 días distintos
        final anaSlots = await viewModel.getStudentScheduleSlots(ids.first);
        expect(anaSlots.length, 2);

        // 5. Pasar lista grupal a los 3 alumnos
        await viewModel.recordGroupAttendance(
          entries:
              ids.map((sid) {
                final st = viewModel.findStudentById(sid)!;
                return (
                  cycleId: st.activeCycle!.id,
                  studentId: sid,
                  teacherId: 1,
                  status: AttendanceStatus.vista,
                  countsAsTaken: true,
                  instrument: 'Guitarra',
                  teacherRateOverride: null as double?,
                );
              }).toList(),
          topicNotes: 'Acordes básicos',
          homework: 'Practicar ritmo',
        );

        for (final sid in ids) {
          expect(viewModel.findStudentById(sid)!.classesTaken, 1);
        }
      },
    );

    test(
      'Becas (100% y 50%), múltiples instrumentos por estudiante y agrupación por instrumento',
      () async {
        await viewModel.saveTeacher(
          name: 'Profe Camila',
          phone: '3101112233',
          instruments: 'Técnica Vocal / Canto',
          defaultRatePerClass: 30000,
        );
        final camila = viewModel.teachers.firstWhere(
          (t) => t.name == 'Profe Camila',
        );

        // Estudiante con beca 100%
        final fullBecaId = await viewModel.createStudent(
          fullName: 'Daniel Becado',
          phone: '3011112233',
          guardianName: '',
          guardianPhone: '',
          modality: Modality.academia,
          instrument: 'Piano / Teclado',
          teacherId: 1,
          billingType: BillingType.pack,
          packSize: 4,
          price: 180000,
          generalNotes: '',
          initialCycleTitle: 'Diciembre',
          isScholarship: true,
          scholarshipPercent: 100,
          scholarshipReason: 'Rendimiento / Talento',
        );

        // Estudiante con beca 50% viendo Técnica Vocal (Camila) + Piano (Director)
        final dualId = await viewModel.createStudent(
          fullName: 'Valeria Dual',
          phone: '3022223344',
          guardianName: '',
          guardianPhone: '',
          modality: Modality.academia,
          instrument: 'Técnica Vocal / Canto + Piano / Teclado',
          teacherId: camila.id,
          billingType: BillingType.pack,
          packSize: 8,
          price: 300000,
          generalNotes: '',
          initialCycleTitle: 'Diciembre',
          isScholarship: true,
          scholarshipPercent: 50,
          scholarshipReason: 'Condición económica',
          instruments: [
            (
              instrument: 'Técnica Vocal / Canto',
              teacherId: camila.id,
              customTeacherRate: null,
            ),
            (
              instrument: 'Piano / Teclado',
              teacherId: 1,
              customTeacherRate: null,
            ),
          ],
        );

        final becado = viewModel.findStudentById(fullBecaId)!;
        expect(becado.isFullScholarship, isTrue);
        expect(becado.activeCycle!.totalPrice, 0.0);
        expect(becado.paymentStatus, PaymentStatus.alDia);

        final dual = viewModel.findStudentById(dualId)!;
        expect(dual.hasPartialScholarship, isTrue);
        expect(dual.activeCycle!.totalPrice, 150000.0);
        expect(dual.instrumentList.length, 2);

        // Agrupación por instrumento: Valeria aparece tanto en Piano como en Técnica Vocal
        final grouped = viewModel.studentsGroupedByInstrument;
        expect(grouped['Piano / Teclado']!.length, 2);
        expect(grouped['Técnica Vocal / Canto']!.length, 1);

        // Al registrar clase de Técnica Vocal, se liquida a Profe Camila ($30.000)
        await viewModel.recordClassSession(
          cycleId: dual.activeCycle!.id,
          studentId: dual.id,
          teacherId: camila.id,
          status: AttendanceStatus.vista,
          topicNotes: 'Respiración',
          homework: '',
          instrument: 'Técnica Vocal / Canto',
        );
        final camilaPayroll = viewModel.teacherPayrolls.firstWhere(
          (p) => p.teacher.id == camila.id,
        );
        expect(camilaPayroll.unpaidTotalAmount, 30000);
      },
    );

    test(
      'Planificación de meses próximos (Enero) y pago por adelantado a profesores',
      () async {
        await viewModel.saveTeacher(
          name: 'Profe Andrés',
          phone: '3159990011',
          instruments: 'Batería',
          defaultRatePerClass: 35000,
        );
        final andres = viewModel.teachers.firstWhere(
          (t) => t.name == 'Profe Andrés',
        );

        final stId = await viewModel.createStudent(
          fullName: 'Camilo Batería',
          phone: '3180001122',
          guardianName: '',
          guardianPhone: '',
          modality: Modality.academia,
          instrument: 'Batería',
          teacherId: andres.id,
          billingType: BillingType.pack,
          packSize: 4,
          price: 200000,
          generalNotes: '',
          initialCycleTitle: 'Diciembre 2026',
          initialPeriodMonth: '2026-12',
          initialStartDate: '2026-12-01',
        );

        // 1. Planificar Enero 2027 sin cerrar Diciembre 2026
        final plannedCount = await viewModel.planMonthCycles(
          periodMonth: '2027-01',
          startDate: '2027-01-12',
          studentIds: [stId],
        );
        expect(plannedCount, 1);
        expect(
          viewModel.findStudentById(stId)!.activeCycle!.resolvedPeriodMonth,
          '2026-12',
        );
        expect(
          viewModel.cycleForStudentInMonth(stId, '2027-01')!.status,
          BillingCycleStatus.planned,
        );

        // 2. Activar Enero 2027
        await viewModel.activatePlannedMonth('2027-01');
        expect(
          viewModel.findStudentById(stId)!.activeCycle!.resolvedPeriodMonth,
          '2027-01',
        );

        // 3. Registrar pago por adelantado de Diciembre 2026 para Profe Andrés ($140.000)
        final advanceId = await viewModel.recordTeacherAdvance(
          teacher: andres,
          periodMonth: '2026-12',
          amount: 140000,
          coversFullMonth: true,
          paymentMethod: 'Nequi',
          notes: 'Pago total diciembre por adelantado',
          paymentDate: '2026-12-02',
        );

        var andresPayroll = viewModel.teacherPayrolls.firstWhere(
          (p) => p.teacher.id == andres.id,
        );
        expect(andresPayroll.isMonthPrepaidInFull('2026-12'), isTrue);
        expect(viewModel.financialSummary.academiaExpenses, 140000);

        // 4. Si Andrés dicta una clase en 2026-12, queda cubierta automáticamente ($0 pendiente)
        final cycleId = viewModel.findStudentById(stId)!.activeCycle!.id;
        await viewModel.recordClassSession(
          cycleId: cycleId,
          studentId: stId,
          teacherId: andres.id,
          status: AttendanceStatus.vista,
          topicNotes: 'Groove',
          homework: '',
          sessionDate: '2026-12-05',
        );

        andresPayroll = viewModel.teacherPayrolls.firstWhere(
          (p) => p.teacher.id == andres.id,
        );
        expect(andresPayroll.unpaidClassesCount, 0);
        expect(andresPayroll.unpaidTotalAmount, 0);

        // 5. Si se anula el pago adelantado, se revierte el egreso y la sesión queda pendiente
        await viewModel.deleteTeacherAdvance(advanceId);
        andresPayroll = viewModel.teacherPayrolls.firstWhere(
          (p) => p.teacher.id == andres.id,
        );
        expect(andresPayroll.unpaidClassesCount, 1);
        expect(andresPayroll.unpaidTotalAmount, 35000);
        expect(viewModel.financialSummary.academiaExpenses, 0);
      },
    );

    testWidgets(
      'Nuevas vistas (grupos, salones, becas, adelantos, meses) sin overflow en pantalla estrecha',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        late AppViewModel vm;
        await tester.runAsync(() async {
          final db = await createTestDb(seedDemoData: true);
          final repo = MusicAcademyRepository(databaseService: db);
          vm = AppViewModel(repository: repo);
          await vm.loadAll();
        });

        await tester.pumpWidget(MusicAcademyApp(viewModel: vm));
        await tester.pumpAndSettle();

        // 1. Alumnos -> agrupar por instrumento
        await tester.tap(find.text('Alumnos'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Por Instrumento'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Por Instrumento'));
        await tester.pumpAndSettle();
        expect(find.text('Becados'), findsOneWidget);

        // 2. Agenda -> Salones + Crear Horario
        await tester.tap(find.text('Agenda'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Salones'));
        await tester.pumpAndSettle();
        expect(find.text('Salones y Lugares de Clase'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        // 3. Profes -> Pagar por Adelantado
        await tester.tap(find.text('Profes'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Pagar por Adelantado').first,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Pagar por Adelantado'), findsWidgets);
        await tester.tap(find.text('Pagar por Adelantado').first);
        await tester.pumpAndSettle();
        expect(find.text('Registrar Pago por Adelantado'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        // 4. Finanzas -> Planificar Meses
        await tester.tap(find.text('Finanzas'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Planificar Meses'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Planificar Meses'));
        await tester.pumpAndSettle();
        expect(find.text('Organizar Meses y Punto de Inicio'), findsOneWidget);
      },
    );

    test(
      'Migración SQLite v3 -> v4 conserva datos y persiste theme_mode',
      () async {
        sqfliteFfiInit();
        final v3Db = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(
            version: 3,
            singleInstance: false,
            onCreate: (db, _) async {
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
                  onboarding_completed INTEGER NOT NULL DEFAULT 1,
                  planning_start_month TEXT NOT NULL DEFAULT ''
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
                CREATE TABLE rooms (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  name TEXT NOT NULL,
                  color_hex TEXT NOT NULL DEFAULT '#3949AB',
                  is_active INTEGER NOT NULL DEFAULT 1,
                  sort_order INTEGER NOT NULL DEFAULT 0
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
                  scholarship_reason TEXT NOT NULL DEFAULT ''
                )
              ''');
              await db.execute('''
                CREATE TABLE student_instruments (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  student_id INTEGER NOT NULL,
                  instrument TEXT NOT NULL,
                  teacher_id INTEGER NOT NULL,
                  custom_teacher_rate REAL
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
                  discount_percent REAL NOT NULL DEFAULT 0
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
                  notes TEXT NOT NULL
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
                  advance_id INTEGER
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
                  is_active INTEGER NOT NULL DEFAULT 1
                )
              ''');
              await db.execute('''
                CREATE TABLE schedule_enrollments (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  schedule_id INTEGER NOT NULL,
                  student_id INTEGER NOT NULL,
                  instrument TEXT NOT NULL DEFAULT ''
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
                  room TEXT NOT NULL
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
                  expense_id INTEGER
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
              await db.insert('app_settings', {
                'id': 1,
                'academy_name': 'Academia v3',
                'owner_teacher_name': 'Profe v3',
                'owner_phone': '3001112233',
                'country_code': '57',
                'currency_code': 'COP',
                'payment_instructions': 'Nequi',
                'default_monthly_classes': 4,
                'onboarding_completed': 1,
                'planning_start_month': '2026-12',
              });
              await db.insert('teachers', {
                'id': 1,
                'name': 'Profe v3',
                'phone': '3001112233',
                'instruments': 'Piano',
                'default_rate_per_class': 0,
                'is_owner': 1,
                'is_active': 1,
              });
              await db.insert('students', {
                'id': 1,
                'full_name': 'Elena v3',
                'phone': '3009990000',
                'guardian_name': '',
                'guardian_phone': '',
                'modality': 'academia',
                'instrument': 'Piano',
                'teacher_id': 1,
                'default_billing_type': 'pack',
                'default_pack_size': 4,
                'default_price': 180000,
                'general_notes': '',
                'is_active': 1,
                'created_at': '2026-12-01',
              });
            },
          ),
        );

        await DatabaseService.upgradeSchemaToV4(v3Db);
        await DatabaseService.upgradeSchemaToV5(v3Db);
        final migratedRepo = MusicAcademyRepository(
          databaseService: DatabaseService(injectedDatabase: v3Db),
        );
        final vm = AppViewModel(repository: migratedRepo);
        await vm.loadAll();

        expect(vm.settings.academyName, 'Academia v3');
        expect(vm.settings.themeMode, 'system');
        expect(vm.students.length, 1);
        expect(vm.students.first.fullName, 'Elena v3');

        await vm.setThemeMode('dark');
        final reloaded = await migratedRepo.getSettings();
        expect(reloaded.themeMode, 'dark');
        await v3Db.close();
      },
    );

    testWidgets(
      'Modo Oscuro y Modo Claro sin overflow en pantalla estrecha (360x780)',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        late AppViewModel vm;
        await tester.runAsync(() async {
          final db = await createTestDb(seedDemoData: true);
          final repo = MusicAcademyRepository(databaseService: db);
          vm = AppViewModel(repository: repo);
          await vm.loadAll();
          await vm.setThemeMode('dark');
        });

        await tester.pumpWidget(MusicAcademyApp(viewModel: vm));
        await tester.pumpAndSettle();

        // Recorrer todas las pestañas y sub-pestañas en modo oscuro
        await tester.tap(find.text('Alumnos'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Filtros'));
        await tester.pumpAndSettle();
        expect(find.text('Filtrar Estudiantes'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Agenda'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bitácora'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Profes'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Finanzas'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Movimientos'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sistema'));
        await tester.pumpAndSettle();
        expect(find.text('Personalizar Academia y Tema'), findsOneWidget);
      },
    );

    test('Serie financiera de 6 meses agrupa ingresos y gastos', () async {
      final db = await createTestDb(seedDemoData: true);
      final repo = MusicAcademyRepository(databaseService: db);
      final vm = AppViewModel(repository: repo);
      await vm.loadAll();

      expect(vm.monthlyFinanceSeries.length, 6);
      final currentPoint = vm.monthlyFinanceSeries.last;
      expect(currentPoint.periodMonth, vm.selectedPeriodMonth);
      expect(
        currentPoint.income + currentPoint.expenses,
        greaterThanOrEqualTo(0),
      );
    });

    test('Pausar y reactivar estudiante con filtro Pausados', () async {
      final db = await createTestDb(seedDemoData: false);
      final repo = MusicAcademyRepository(databaseService: db);
      final vm = AppViewModel(repository: repo);
      await vm.loadAll();

      final studentId = await vm.createStudent(
        fullName: 'Sofía Pausada',
        phone: '3001119988',
        guardianName: '',
        guardianPhone: '',
        modality: Modality.academia,
        instrument: 'Piano / Teclado',
        teacherId: 1,
        billingType: BillingType.pack,
        packSize: 4,
        price: 160000,
        generalNotes: '',
        initialCycleTitle: 'Mensualidad',
      );
      expect(vm.students.any((s) => s.id == studentId), isTrue);
      expect(vm.pausedStudents, isEmpty);

      await vm.setStudentActive(studentId, isActive: false);
      expect(vm.students.any((s) => s.id == studentId), isFalse);
      expect(vm.pausedStudents.any((s) => s.id == studentId), isTrue);

      vm.setShowPausedStudents(true);
      expect(vm.filteredStudents.any((s) => s.id == studentId), isTrue);

      await vm.setStudentActive(studentId, isActive: true);
      expect(vm.students.any((s) => s.id == studentId), isTrue);
      expect(vm.pausedStudents, isEmpty);
    });

    test('Comprobante de pago por WhatsApp incluye monto, método y saldo', () async {
      final db = await createTestDb(seedDemoData: false);
      final repo = MusicAcademyRepository(databaseService: db);
      final vm = AppViewModel(repository: repo);
      await vm.loadAll();

      final studentId = await vm.createStudent(
        fullName: 'Mateo Recibo',
        phone: '3002223344',
        guardianName: '',
        guardianPhone: '',
        modality: Modality.academia,
        instrument: 'Guitarra',
        teacherId: 1,
        billingType: BillingType.pack,
        packSize: 4,
        price: 160000,
        generalNotes: '',
        initialCycleTitle: 'Mensualidad',
        initialPaymentAmount: 80000,
        initialPaymentMethod: 'Nequi',
      );
      final student = vm.findStudentById(studentId)!;
      final receipt = WhatsAppTemplateService.buildPaymentReceiptMessage(
        student: student,
        settings: vm.settings,
        amount: 80000,
        method: 'Nequi',
        paymentDate: '2026-12-03',
        notes: 'Abono quincena',
      );

      expect(receipt, contains('comprobante de pago'));
      expect(receipt, contains('Mateo Recibo'));
      expect(receipt, contains('Nequi'));
      expect(receipt, contains('80.000'));
    });

    test('Detector de cruces de horario detecta salón y profe ocupado', () async {
      final db = await createTestDb(seedDemoData: false);
      final repo = MusicAcademyRepository(databaseService: db);
      final vm = AppViewModel(repository: repo);
      await vm.loadAll();

      await vm.saveClassSchedule(
        title: 'Grupo Lunes',
        dayOfWeek: 1,
        startTime: '17:00',
        durationMinutes: 60,
        roomName: 'Salón 1',
        teacherId: 1,
        instrument: 'Guitarra',
        enrolledStudentIds: const [],
      );

      final conflicts = vm.findScheduleConflicts(
        dayOfWeek: 1,
        startTime: '17:30',
        durationMinutes: 60,
        teacherId: 1,
        roomName: 'Salón 1',
      );
      expect(conflicts, isNotEmpty);
      expect(conflicts.first.reason, contains('Profe'));

      final noConflict = vm.findScheduleConflicts(
        dayOfWeek: 1,
        startTime: '18:00',
        durationMinutes: 60,
        teacherId: 1,
        roomName: 'Salón 1',
      );
      expect(noConflict, isEmpty);
    });

    test('Asistencia rápida 1-tap con deshacer y notas pedagógicas', () async {
      final db = await createTestDb(seedDemoData: false);
      final repo = MusicAcademyRepository(databaseService: db);
      final vm = AppViewModel(repository: repo);
      await vm.loadAll();

      final studentId = await vm.createStudent(
        fullName: 'Lucía Swipe',
        phone: '3004445566',
        guardianName: '',
        guardianPhone: '',
        modality: Modality.academia,
        instrument: 'Técnica Vocal / Canto',
        teacherId: 1,
        billingType: BillingType.pack,
        packSize: 4,
        price: 160000,
        generalNotes: 'Inicial',
        initialCycleTitle: 'Mensualidad',
      );
      var student = vm.findStudentById(studentId)!;
      expect(student.classesTaken, 0);

      final sessionId = await vm.recordQuickAttendance(student);
      expect(sessionId, isNotNull);
      student = vm.findStudentById(studentId)!;
      expect(student.classesTaken, 1);

      await vm.deleteClassSession(sessionId!, student.activeCycle!.id);
      student = vm.findStudentById(studentId)!;
      expect(student.classesTaken, 0);

      await vm.updateStudentNotes(studentId, 'Trabajando respiración');
      student = vm.findStudentById(studentId)!;
      expect(student.generalNotes, 'Trabajando respiración');
    });

    test('MonthlyReportService genera resumen WhatsApp y CSV válidos', () async {
      final db = await createTestDb(seedDemoData: true);
      final repo = MusicAcademyRepository(databaseService: db);
      final vm = AppViewModel(repository: repo);
      await vm.loadAll();

      final summary = MonthlyReportService.buildWhatsAppSummary(
        settings: vm.settings,
        periodLabel: 'Diciembre 2026',
        summary: vm.financialSummary,
        payrolls: vm.teacherPayrolls,
        activeStudentsCount: vm.students.length,
        pausedStudentsCount: vm.pausedStudents.length,
      );
      final csv = MonthlyReportService.buildCsvReport(
        periodLabel: 'Diciembre 2026',
        payments: vm.allPayments,
        expenses: vm.expenses,
        summary: vm.financialSummary,
      );

      expect(summary, contains('Cierre Financiero'));
      expect(summary, contains('Diciembre 2026'));
      expect(
        csv,
        contains('Tipo,Fecha,Concepto/Estudiante,Categoria/Metodo,Modalidad,Valor'),
      );
      expect(csv, contains('Utilidad Neta'));
    });

    testWidgets(
      'Búsqueda global y gráfica financiera sin overflow en 360x780 (Light)',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        late AppViewModel vm;
        await tester.runAsync(() async {
          final db = await createTestDb(seedDemoData: true);
          final repo = MusicAcademyRepository(databaseService: db);
          vm = AppViewModel(repository: repo);
          await vm.loadAll();
          await vm.setThemeMode('light');
        });

        await tester.pumpWidget(MusicAcademyApp(viewModel: vm));
        await tester.pumpAndSettle();

        // Abrir Búsqueda Global desde AppBar
        await tester.tap(find.byIcon(Icons.search_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Búsqueda Rápida'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        // Verificar gráfica financiera y modal de cierre en Finanzas -> Resumen
        await tester.tap(find.text('Finanzas'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Últimos 6 meses'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Últimos 6 meses'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Exportar Cierre del Mes'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Exportar Cierre del Mes'), findsOneWidget);
      },
    );

    test('Becas exactas en 3 modos: Tarifa pactada, Descuento COP y Porcentaje decimal', () async {
      final db = await createTestDb(seedDemoData: false);
      final repo = MusicAcademyRepository(databaseService: db);
      final vm = AppViewModel(repository: repo);
      await vm.loadAll();

      // 1. Tarifa pactada exacta: base $110.000 -> paga $90.000 (18.18%)
      final sFixedId = await vm.createStudent(
        fullName: 'Beca Tarifa Exacta',
        phone: '3001112200',
        guardianName: '',
        guardianPhone: '',
        modality: Modality.academia,
        instrument: 'Guitarra',
        teacherId: 1,
        billingType: BillingType.pack,
        packSize: 4,
        price: 110000,
        generalNotes: '',
        initialCycleTitle: 'Mensualidad',
        isScholarship: true,
        scholarshipType: ScholarshipType.fixedPrice,
        scholarshipValue: 90000,
        initialPaymentAmount: 90000,
        initialPaymentMethod: 'Nequi',
      );
      final sFixed = vm.findStudentById(sFixedId)!;
      expect(sFixed.netDefaultPrice, 90000);
      expect(sFixed.effectiveScholarshipPercent, 18.18);
      expect(sFixed.balanceDue, 0);
      expect(sFixed.paymentStatus, PaymentStatus.alDia);
      expect(sFixed.scholarshipBadgeLabel, contains('90.000'));

      // 2. Descuento fijo en COP: base $160.000 - $25.000 = $135.000
      final sDiscId = await vm.createStudent(
        fullName: 'Beca Descuento Fijo',
        phone: '3001112201',
        guardianName: '',
        guardianPhone: '',
        modality: Modality.academia,
        instrument: 'Piano / Teclado',
        teacherId: 1,
        billingType: BillingType.pack,
        packSize: 4,
        price: 160000,
        generalNotes: '',
        initialCycleTitle: 'Mensualidad',
        isScholarship: true,
        scholarshipType: ScholarshipType.fixedDiscount,
        scholarshipValue: 25000,
      );
      final sDisc = vm.findStudentById(sDiscId)!;
      expect(sDisc.netDefaultPrice, 135000);
      expect(sDisc.scholarshipBadgeLabel, contains('25.000'));

      // 3. Porcentaje con decimales: 18.5% de $160.000 = $130.400
      final sPctId = await vm.createStudent(
        fullName: 'Beca Decimal',
        phone: '3001112202',
        guardianName: '',
        guardianPhone: '',
        modality: Modality.academia,
        instrument: 'Batería',
        teacherId: 1,
        billingType: BillingType.pack,
        packSize: 4,
        price: 160000,
        generalNotes: '',
        initialCycleTitle: 'Mensualidad',
        isScholarship: true,
        scholarshipType: ScholarshipType.percent,
        scholarshipValue: 18.5,
      );
      final sPct = vm.findStudentById(sPctId)!;
      expect(sPct.netDefaultPrice, 130400);
      expect(sPct.scholarshipBadgeLabel, 'Beca 18.5%');
    });

    test('Migración SQLite v4 a v5 preserva becas y gastos y siembra categorías', () async {
      final v4Db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 4,
          singleInstance: false,
          onCreate: (db, _) async {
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
                scholarship_reason TEXT NOT NULL DEFAULT ''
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
            await db.insert('students', {
              'full_name': 'Alumno V4',
              'phone': '3000000000',
              'guardian_name': '',
              'guardian_phone': '',
              'modality': 'academia',
              'instrument': 'Guitarra',
              'teacher_id': 1,
              'default_billing_type': 'pack',
              'default_pack_size': 4,
              'default_price': 160000,
              'general_notes': '',
              'is_active': 1,
              'created_at': '2026-10-01',
              'is_scholarship': 1,
              'scholarship_percent': 25,
              'scholarship_reason': 'Talento',
            });
            await db.insert('expenses', {
              'category': 'Arriendo',
              'description': 'Local',
              'amount': 500000,
              'expense_date': '2026-10-05',
              'modality': 'academia',
            });
          },
        ),
      );

      await DatabaseService.upgradeSchemaToV5(v4Db);

      final students = await v4Db.query('students');
      expect(students.first['scholarship_type'], 'percent');
      expect((students.first['scholarship_value'] as num).toDouble(), 25.0);

      final expenses = await v4Db.query('expenses');
      expect(expenses.first['payment_method'], 'Efectivo');

      final categories = await v4Db.query('finance_categories');
      expect(categories.length, greaterThanOrEqualTo(14));

      await v4Db.close();
    });

    test('Finanzas CRUD: categorías personalizadas, ingresos extra, edición de gastos y pagos', () async {
      final db = await createTestDb(seedDemoData: false);
      final repo = MusicAcademyRepository(databaseService: db);
      final vm = AppViewModel(repository: repo);
      await vm.loadAll();

      // 1. Crear y renombrar categoría de ingreso extra
      final catId = await vm.saveFinanceCategory(
        type: 'income',
        name: 'Venta de Partituras',
      );
      expect(
        vm.incomeCategories.any((c) => c.name == 'Venta de Partituras'),
        isTrue,
      );

      final today = PeriodHelper.currentMonthIso();
      await vm.addExtraIncome(
        category: 'Venta de Partituras',
        description: 'Libro método piano',
        amount: 45000,
        modality: Modality.academia,
        paymentMethod: 'Nequi',
        incomeDate: '$today-10',
      );
      expect(vm.extraIncomes.length, 1);
      expect(vm.financialSummary.totalExtraIncome, 45000);

      // Renombrar categoría en cascada
      await vm.saveFinanceCategory(
        id: catId,
        type: 'income',
        name: 'Libros y Partituras',
      );
      expect(vm.extraIncomes.first.category, 'Libros y Partituras');

      // Editar ingreso extra
      await vm.updateExtraIncome(
        incomeId: vm.extraIncomes.first.id,
        category: 'Libros y Partituras',
        description: '2 libros piano',
        amount: 90000,
        modality: Modality.particular,
        paymentMethod: 'Efectivo',
        incomeDate: '$today-12',
      );
      expect(vm.extraIncomes.first.amount, 90000);
      expect(vm.financialSummary.particularExtraIncome, 90000);

      // 2. Crear y editar gasto
      await vm.addExpense(
        category: 'Arriendo',
        description: 'Salón principal',
        amount: 200000,
        modality: Modality.academia,
        paymentMethod: 'Transferencia',
        expenseDate: '$today-05',
      );
      await vm.updateExpense(
        expenseId: vm.expenses.first.id,
        category: 'Arriendo',
        description: 'Salón principal ajustado',
        amount: 220000,
        modality: Modality.academia,
        paymentMethod: 'Nequi',
        expenseDate: '$today-06',
      );
      expect(vm.expenses.first.amount, 220000);
      expect(vm.expenses.first.paymentMethod, 'Nequi');

      // 3. Crear estudiante, abonar y editar pago recalculando saldo
      final stId = await vm.createStudent(
        fullName: 'Carlos Pago Editado',
        phone: '3008887766',
        guardianName: '',
        guardianPhone: '',
        modality: Modality.academia,
        instrument: 'Guitarra',
        teacherId: 1,
        billingType: BillingType.pack,
        packSize: 4,
        price: 160000,
        generalNotes: '',
        initialCycleTitle: 'Mensualidad',
        initialPaymentAmount: 50000,
        initialPaymentMethod: 'Efectivo',
      );
      var student = vm.findStudentById(stId)!;
      expect(student.balanceDue, 110000);

      final payment = vm.allPayments.firstWhere((p) => p.studentId == stId);
      await vm.updatePayment(
        paymentId: payment.id,
        cycleId: payment.cycleId,
        amount: 160000,
        paymentDate: '$today-15',
        method: 'Nequi',
        notes: 'Pago completo corregido',
      );
      student = vm.findStudentById(stId)!;
      expect(student.amountPaid, 160000);
      expect(student.balanceDue, 0);
      expect(student.paymentStatus, PaymentStatus.alDia);

      // 4. Desglose, balances por método y CSV
      expect(vm.expenseCategoryBreakdown.isNotEmpty, isTrue);
      expect(vm.incomeCategoryBreakdown.length, 2);
      expect(vm.paymentMethodBalances.any((b) => b.method == 'Nequi'), isTrue);

      final csv = MonthlyReportService.buildCsvReport(
        periodLabel: 'Periodo',
        payments: vm.filteredFinancePayments,
        expenses: vm.filteredExpenses,
        extraIncomes: vm.filteredExtraIncomes,
        summary: vm.financialSummary,
      );
      expect(csv, contains('Ingreso Extra'));
      expect(csv, contains('Libros y Partituras'));

      // 5. Eliminar ingreso extra
      await vm.deleteExtraIncome(vm.extraIncomes.first.id);
      expect(vm.extraIncomes, isEmpty);
    });

    testWidgets(
      'Finanzas avanzadas y becas de 3 modos sin overflow en 360x780 (Light y Dark)',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        late AppViewModel vm;
        await tester.runAsync(() async {
          final db = await createTestDb(seedDemoData: true);
          final repo = MusicAcademyRepository(databaseService: db);
          vm = AppViewModel(repository: repo);
          await vm.loadAll();
          await vm.addExtraIncome(
            category: 'Venta de Accesorios / Instrumentos',
            description: 'Cuerdas guitarra',
            amount: 35000,
            modality: Modality.academia,
            paymentMethod: 'Nequi',
          );
          await vm.setThemeMode('dark');
        });

        await tester.pumpWidget(MusicAcademyApp(viewModel: vm));
        await tester.pumpAndSettle();

        // 1. Finanzas -> Resumen (Desglose + Caja por Método)
        await tester.tap(find.text('Finanzas'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Desglose por Categoría'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Desglose por Categoría'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Caja por Método de Pago'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Caja por Método de Pago'), findsOneWidget);

        // 2. Abrir modal unificado de Movimiento
        await tester.tap(find.text('Movimiento'));
        await tester.pumpAndSettle();
        expect(find.text('Registrar Gasto / Egreso'), findsOneWidget);
        await tester.tap(find.text('Ingreso Extra'));
        await tester.pumpAndSettle();
        expect(find.text('Registrar Ingreso Extra'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        // 3. Abrir Estudiantes -> Nuevo Estudiante -> Beca 3 modos (en Light)
        await tester.runAsync(() async {
          await vm.setThemeMode('light');
        });
        await tester.pumpAndSettle();
        await tester.tap(find.text('Alumnos'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Nuevo Estudiante'));
        await tester.pumpAndSettle();

        final becaSwitch = find.text('Estudiante con Beca');
        await tester.scrollUntilVisible(
          becaSwitch,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(becaSwitch);
        await tester.pumpAndSettle();
        expect(find.text('Tarifa'), findsOneWidget);
        expect(find.text('Desc. COP'), findsOneWidget);
        expect(find.text('Porcentaje %'), findsOneWidget);
        await tester.tap(find.text('Tarifa'));
        await tester.pumpAndSettle();
        expect(find.text('Valor final que paga (COP)'), findsOneWidget);
      },
    );
  });
}
