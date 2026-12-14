// The platform side of "set my photo": camera, library and the Settings
// shortcut. Behind a class so tests can stand in for the plugins.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class PhotoPicker {
  const PhotoPicker();

  /// Null when the member backs out. Throws `PlatformException` when the
  /// camera or library is denied.
  Future<Uint8List?> pick(ImageSource source) async {
    final XFile? file = await ImagePicker().pickImage(
      source: source,
      // Room to zoom in; the upload is resized to 1024 afterwards.
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 92,
      preferredCameraDevice: CameraDevice.front,
      // Keeps iOS from asking for library access and sending location.
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }

  /// Android may kill the app while the camera is open; the photo is then
  /// only available from here.
  Future<Uint8List?> lost() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    final LostDataResponse response = await ImagePicker().retrieveLostData();
    return response.file?.readAsBytes();
  }

  Future<void> openSettings() => openAppSettings();
}

final photoPickerProvider = Provider<PhotoPicker>((ref) => const PhotoPicker());
