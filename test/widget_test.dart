import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_academy_manager/data/repositories/music_academy_repository.dart';
import 'package:music_academy_manager/data/services/database_service.dart';
import 'package:music_academy_manager/data/services/update_service.dart';
import 'package:music_academy_manager/domain/models/models.dart';
import 'package:music_academy_manager/domain/services/whatsapp_template_service.dart';
import 'package:music_academy_manager/main.dart';
import 'package:music_academy_manager/ui/view_models/app_view_model.dart';
import 'package:music_academy_manager/ui/view_models/update_view_model.dart';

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
  group('Music Academy & Private Classes Business Logic Tests', () {
    late DatabaseService dbService;
    late MusicAcademyRepository repository;
    late AppViewModel viewModel;

    setUp(() async {
      dbService = await DatabaseService.createInMemory(seedDemoData: false);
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
        final demoDb = await DatabaseService.createInMemory(seedDemoData: true);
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
        final firstRunDb = await DatabaseService.createInMemory(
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
          final db = await DatabaseService.createInMemory(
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
        await tester.tap(find.text('Inicio'));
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
        expect(updateVm.versionLabel, 'v1.0.0 • Parche #2');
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
          final db = await DatabaseService.createInMemory(seedDemoData: true);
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

        await tester.scrollUntilVisible(
          find.text('Actualizaciones Remotas (Shorebird)'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Actualizaciones Remotas (Shorebird)'),
          findsOneWidget,
        );
        expect(find.text('v1.0.0 • Parche #1'), findsOneWidget);
      },
    );
  });
}
