import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

import '../../../core/error/failure.dart';
import '../domain/profile_photo.dart';

/// [PhotoPicker] over the `image_picker` plugin.
///
/// The photo is scaled down and re-compressed on the device, so a phone
/// camera's 5-10 MB picture arrives well under the server's 2 MB limit.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  static const _maxSide = 1024.0;
  static const _quality = 85;

  final ImagePicker _picker;

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: _maxSide,
        maxHeight: _maxSide,
        imageQuality: _quality,
        preferredCameraDevice: CameraDevice.front,
      );
      if (file == null) return null;
      return PickedPhoto(bytes: await file.readAsBytes(), filename: file.name);
    } on PlatformException {
      // Usually access to the camera or photos was refused.
      throw const ServiceUnavailableFailure(
        'Could not open your photos. Please allow access in your phone settings and try again.',
      );
    }
  }
}
