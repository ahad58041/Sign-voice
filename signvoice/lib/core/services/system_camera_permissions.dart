import 'package:permission_handler/permission_handler.dart';

import 'package:signvoice/core/services/camera_permissions.dart';

/// [CameraPermissions] on `permission_handler` (D10).
class SystemCameraPermissions implements CameraPermissions {
  const SystemCameraPermissions();

  @override
  Future<CameraPermission> status() async =>
      _map(await Permission.camera.status);

  @override
  Future<CameraPermission> request() async =>
      _map(await Permission.camera.request());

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
