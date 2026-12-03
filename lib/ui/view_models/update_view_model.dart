import 'package:flutter/foundation.dart';
import '../../data/services/update_service.dart';

enum AppUpdateState {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  restartRequired,
  error,
  unavailable,
}

class UpdateViewModel extends ChangeNotifier {
  UpdateViewModel({UpdateService? updateService, this.appVersion = '1.3.0'})
    : _updateService = updateService ?? ShorebirdUpdateService();

  final UpdateService _updateService;
  final String appVersion;

  AppUpdateState _state = AppUpdateState.idle;
  AppUpdateState get state => _state;

  int? _currentPatchNumber;
  int? get currentPatchNumber => _currentPatchNumber;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _bannerDismissed = false;
  bool get bannerDismissed => _bannerDismissed;

  bool _initialized = false;

  bool get isAvailable => _updateService.isAvailable;

  String get versionLabel =>
      _currentPatchNumber != null
          ? 'v$appVersion • Parche #$_currentPatchNumber'
          : 'v$appVersion • Versión base';

  bool get shouldShowBanner =>
      !_bannerDismissed &&
      (_state == AppUpdateState.available ||
          _state == AppUpdateState.downloading ||
          _state == AppUpdateState.restartRequired);

  Future<void> initializeAndCheckSilently() async {
    if (_initialized) return;
    _initialized = true;

    _currentPatchNumber = await _updateService.readCurrentPatchNumber();

    if (!_updateService.isAvailable) {
      _state = AppUpdateState.unavailable;
      notifyListeners();
      return;
    }

    try {
      final availability = await _updateService.checkForUpdate();
      _state = switch (availability) {
        AppUpdateAvailability.outdated => AppUpdateState.available,
        AppUpdateAvailability.restartRequired => AppUpdateState.restartRequired,
        AppUpdateAvailability.upToDate => AppUpdateState.upToDate,
        AppUpdateAvailability.unavailable => AppUpdateState.unavailable,
      };
    } catch (_) {
      _state = AppUpdateState.idle;
    }
    notifyListeners();
  }

  Future<AppUpdateState> checkForUpdateManually() async {
    _currentPatchNumber = await _updateService.readCurrentPatchNumber();

    if (!_updateService.isAvailable) {
      _state = AppUpdateState.unavailable;
      _errorMessage =
          'Las actualizaciones OTA solo están activas en versiones compiladas con Shorebird.';
      notifyListeners();
      return _state;
    }

    _state = AppUpdateState.checking;
    _bannerDismissed = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final availability = await _updateService.checkForUpdate();
      _state = switch (availability) {
        AppUpdateAvailability.outdated => AppUpdateState.available,
        AppUpdateAvailability.restartRequired => AppUpdateState.restartRequired,
        AppUpdateAvailability.upToDate => AppUpdateState.upToDate,
        AppUpdateAvailability.unavailable => AppUpdateState.unavailable,
      };
    } catch (_) {
      _state = AppUpdateState.error;
      _errorMessage =
          'No se pudo comprobar actualizaciones. Verifica tu conexión a internet.';
    }
    notifyListeners();
    return _state;
  }

  Future<bool> downloadUpdate() async {
    if (!isAvailable || _state == AppUpdateState.downloading) {
      return false;
    }

    _state = AppUpdateState.downloading;
    _bannerDismissed = false;
    _errorMessage = null;
    notifyListeners();

    try {
      await _updateService.downloadUpdate();
      _state = AppUpdateState.restartRequired;
      notifyListeners();
      return true;
    } catch (_) {
      _state = AppUpdateState.error;
      _errorMessage =
          'No se pudo descargar la actualización. Intenta nuevamente con internet.';
      notifyListeners();
      return false;
    }
  }

  void dismissBanner() {
    if (_bannerDismissed) return;
    _bannerDismissed = true;
    notifyListeners();
  }
}
