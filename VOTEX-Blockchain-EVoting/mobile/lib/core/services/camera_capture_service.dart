import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class CapturedMediaResult {
  final Uint8List bytes;
  final String mimeType;
  final String captureSource; // live_camera | document_picker

  const CapturedMediaResult({
    required this.bytes,
    required this.mimeType,
    required this.captureSource,
  });

  String get base64Data => base64Encode(bytes);
}

class CameraCaptureException implements Exception {
  final String code;
  final String message;
  const CameraCaptureException(this.code, this.message);

  @override
  String toString() => message;
}

/// Cross-platform native camera & private document image capture service.
/// Uses native Android/iOS camera permissions & hardware intents.
class VotexCameraService {
  static const _channel = MethodChannel('civic.votex/camera');

  bool get isNativeMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<CapturedMediaResult> captureLiveSelfie() async {
    if (!isNativeMobile) {
      throw const CameraCaptureException(
        'UNSUPPORTED_CAMERA_PLATFORM',
        'Live front-camera facial capture is supported on Android & iOS mobile devices.',
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('captureLiveSelfie');
      if (raw == null || raw['bytes'] == null) {
        throw const CameraCaptureException('EMPTY_CAPTURE', 'No selfie frame captured.');
      }
      return CapturedMediaResult(
        bytes: raw['bytes'] as Uint8List,
        mimeType: raw['mimeType']?.toString() ?? 'image/jpeg',
        captureSource: raw['captureSource']?.toString() ?? 'live_camera',
      );
    } on PlatformException catch (e) {
      throw CameraCaptureException(
        e.code,
        e.message ?? 'Camera capture failed (${e.code}).',
      );
    }
  }

  Future<CapturedMediaResult> captureDocumentPhoto() async {
    if (!isNativeMobile) {
      throw const CameraCaptureException(
        'UNSUPPORTED_CAMERA_PLATFORM',
        'Camera document capture requires an Android or iOS mobile device.',
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('captureDocumentPhoto');
      if (raw == null || raw['bytes'] == null) {
        throw const CameraCaptureException('EMPTY_CAPTURE', 'No document photo captured.');
      }
      return CapturedMediaResult(
        bytes: raw['bytes'] as Uint8List,
        mimeType: raw['mimeType']?.toString() ?? 'image/jpeg',
        captureSource: 'live_camera',
      );
    } on PlatformException catch (e) {
      throw CameraCaptureException(
        e.code,
        e.message ?? 'Document camera capture failed (${e.code}).',
      );
    }
  }

  Future<CapturedMediaResult> pickDocumentImage() async {
    if (!isNativeMobile) {
      throw const CameraCaptureException(
        'UNSUPPORTED_PICKER_PLATFORM',
        'Document picker requires an Android or iOS mobile device.',
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('pickDocumentImage');
      if (raw == null || raw['bytes'] == null) {
        throw const CameraCaptureException('EMPTY_PICK', 'No document image selected.');
      }
      return CapturedMediaResult(
        bytes: raw['bytes'] as Uint8List,
        mimeType: raw['mimeType']?.toString() ?? 'image/jpeg',
        captureSource: 'document_picker',
      );
    } on PlatformException catch (e) {
      throw CameraCaptureException(
        e.code,
        e.message ?? 'Document selection failed (${e.code}).',
      );
    }
  }
}
