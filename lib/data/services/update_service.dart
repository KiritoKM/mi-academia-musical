import 'package:shorebird_code_push/shorebird_code_push.dart';

enum AppUpdateAvailability {
  upToDate,
  outdated,
  restartRequired,
  unavailable,
}

abstract class UpdateService {
  bool get isAvailable;
  Future<int?> readCurrentPatchNumber();
  Future<AppUpdateAvailability> checkForUpdate();
  Future<void> downloadUpdate();
}

class ShorebirdUpdateService implements UpdateService {
  ShorebirdUpdateService({ShorebirdUpdater? updater})
    : _updater = updater ?? ShorebirdUpdater();

  final ShorebirdUpdater _updater;

  @override
  bool get isAvailable => _updater.isAvailable;

  @override
  Future<int?> readCurrentPatchNumber() async {
    if (!isAvailable) return null;
    try {
      final patch = await _updater.readCurrentPatch();
      return patch?.number;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<AppUpdateAvailability> checkForUpdate() async {
    if (!isAvailable) return AppUpdateAvailability.unavailable;
    final status = await _updater.checkForUpdate();
    return switch (status) {
      UpdateStatus.upToDate => AppUpdateAvailability.upToDate,
      UpdateStatus.outdated => AppUpdateAvailability.outdated,
      UpdateStatus.restartRequired => AppUpdateAvailability.restartRequired,
      UpdateStatus.unavailable => AppUpdateAvailability.unavailable,
    };
  }

  @override
  Future<void> downloadUpdate() async {
    if (!isAvailable) return;
    await _updater.update();
  }
}
