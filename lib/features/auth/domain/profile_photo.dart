import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable;

/// Where the customer takes their profile photo from.
enum PhotoSource { gallery, camera }

/// A photo the customer picked, already reduced on the device.
@immutable
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.filename});

  /// The server accepts at most 2 MB (`POST /me/avatar`).
  static const maxBytes = 2 * 1024 * 1024;

  final Uint8List bytes;
  final String filename;

  bool get isTooLarge => bytes.length > maxBytes;
}

/// Picks a photo from the device. Returns null when the customer backs out.
///
/// An interface so the view-model never touches the platform plugin, and
/// tests can hand it a photo directly.
abstract interface class PhotoPicker {
  Future<PickedPhoto?> pick(PhotoSource source);
}
