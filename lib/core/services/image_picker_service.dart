import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class PickedImage {
  const PickedImage({required this.name, required this.bytes});
  final String name;
  final Uint8List bytes;

  int get sizeBytes => bytes.length;
  String get extension {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }
}

class ImagePickException implements Exception {
  const ImagePickException(this.code);
  final String code;
}

abstract interface class ImagePickerService {
  /// Returns null when the user cancels. Throws [ImagePickException] on
  /// permission denial or picker failure.
  Future<PickedImage?> pickImage({
    required ImageSource source,
    int maxWidth = 1600,
    int maxHeight = 1600,
    int imageQuality = 85,
  });
}

class DeviceImagePickerService implements ImagePickerService {
  DeviceImagePickerService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedImage?> pickImage({
    required ImageSource source,
    int maxWidth = 1600,
    int maxHeight = 1600,
    int imageQuality = 85,
  }) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: maxWidth.toDouble(),
        maxHeight: maxHeight.toDouble(),
        imageQuality: imageQuality,
      );
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      return PickedImage(name: file.name, bytes: bytes);
    } on Exception catch (error) {
      final message = error.toString().toLowerCase();
      if (message.contains('denied') || message.contains('permission')) {
        throw const ImagePickException('permission_denied');
      }
      throw const ImagePickException('picker_failed');
    }
  }
}

final imagePickerServiceProvider = Provider<ImagePickerService>(
  (ref) => DeviceImagePickerService(),
);

/// Client-side pre-check; the server remains authoritative.
String? validatePickedImage(
  PickedImage image, {
  int maxSizeKb = 10240,
  List<String> allowedExtensions = const [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
  ],
}) {
  if (image.name.trim().isEmpty ||
      image.bytes.isEmpty ||
      image.extension.isEmpty) {
    return 'image_empty';
  }
  final allowed = allowedExtensions.map((e) => e.toLowerCase()).toSet();
  if (!allowed.contains(image.extension)) return 'image_type';
  if (image.sizeBytes > maxSizeKb * 1024) return 'image_size';
  return null;
}
