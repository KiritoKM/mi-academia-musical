import 'package:music_academy_manager/data/services/database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void initTestDatabaseFactory() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
}

Future<DatabaseService> createTestDb({
  bool seedDemoData = false,
  bool onboardingCompleted = true,
}) {
  initTestDatabaseFactory();
  return DatabaseService.createInMemory(
    factory: databaseFactoryFfi,
    seedDemoData: seedDemoData,
    onboardingCompleted: onboardingCompleted,
  );
}
