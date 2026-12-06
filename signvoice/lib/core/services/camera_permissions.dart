/// The camera permission as the screens need it (plan 13.4): the outcomes
/// are kept apart because each has its own message and action.
library;

/// The camera permission state.
enum CameraPermission {
  granted,

  /// Denied, but the app may ask again.
  denied,

  /// Denied with "don't ask again": only the app settings can change it.
  permanentlyDenied,

  /// Blocked by a device policy or parental control.
  restricted,
}

/// Reads and requests the camera permission.
abstract interface class CameraPermissions {
  /// The current state, without asking.
  Future<CameraPermission> status();

  /// Shows the system prompt when Android allows it.
  Future<CameraPermission> request();

  /// Opens this app's page in the system settings.
  Future<void> openSettings();
}

/// A fixed answer, for the browser preview and tests.
class FixedCameraPermissions implements CameraPermissions {
  FixedCameraPermissions(this.current, {CameraPermission? afterRequest})
    : afterRequest = afterRequest ?? current;

  /// What [status] reports.
  CameraPermission current;

  /// What [request] reports (and then [status]).
  CameraPermission afterRequest;

  /// How often [request] was called.
  int requests = 0;

  /// How often [openSettings] was called.
  int settingsOpened = 0;

  @override
  Future<CameraPermission> status() async => current;

  @override
  Future<CameraPermission> request() async {
    requests++;
    return current = afterRequest;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}
