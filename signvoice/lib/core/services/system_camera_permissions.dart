import 'package:permission_handler/permission_handler.dart';

import 'package:signvoice/core/services/camera_permissions.dart';

/// [CameraPermissions] on `permission_handler` (D10).
class SystemCameraPermissions implements CameraPermissions {
  const SystemCameraPermissions();

  @override
  Future<CameraPermission> status() async =>
      _map(await Permission.camera.status);

  @override
  Future<CameraPermission> request() async {
    final answer = _map(await Permission.camera.request());
    // After "Don't allow" twice Android answers at once, without a dialog,
    // and the plugin can still report plain "denied". If Android would not
    // explain the permission either, asking again is pointless: send the
    // user to the settings instead of a button that seems to do nothing.
    if (answer == CameraPermission.denied &&
        !await Permission.camera.shouldShowRequestRationale) {
      return CameraPermission.permanentlyDenied;
    }
    return answer;
  }

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }

  static CameraPermission _map(PermissionStatus status) {
    if (status.isGranted || status.isLimited) return CameraPermission.granted;
    if (status.isPermanentlyDenied) return CameraPermission.permanentlyDenied;
    if (status.isRestricted) return CameraPermission.restricted;
    return CameraPermission.denied;
  }
}
