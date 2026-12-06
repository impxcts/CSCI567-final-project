import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Takes photos with the device camera (a file picker on desktop web).
class CameraService {
  CameraService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Returns the JPEG bytes, or null if the person backed out.
  Future<Uint8List?> takePhoto({
    double maxDimension = 1024,
    int quality = 60,
  }) async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      maxWidth: maxDimension,
      maxHeight: maxDimension,
      imageQuality: quality,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }
}
