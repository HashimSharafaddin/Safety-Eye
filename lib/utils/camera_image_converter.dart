import 'dart:io';

import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;

/// Converts a [CameraImage] preview frame to an [img.Image] in RGB.
img.Image? cameraImageToRgb(CameraImage image) {
  try {
    if (image.format.group == ImageFormatGroup.yuv420) {
      return _yuv420ToImage(image);
    }
    if (image.format.group == ImageFormatGroup.bgra8888) {
      return _bgra8888ToImage(image);
    }
  } catch (_) {
    return null;
  }
  return null;
}

/// Prefer YUV on Android and BGRA on iOS for reliable preview formats.
ImageFormatGroup platformImageFormat() {
  if (Platform.isIOS) return ImageFormatGroup.bgra8888;
  return ImageFormatGroup.yuv420;
}

img.Image _bgra8888ToImage(CameraImage image) {
  final plane = image.planes.first;
  final out = img.Image(width: image.width, height: image.height);
  final rowStride = plane.bytesPerRow;
  final bytes = plane.bytes;
  for (var y = 0; y < image.height; y++) {
    final row = y * rowStride;
    for (var x = 0; x < image.width; x++) {
      final o = row + x * 4;
      final b = bytes[o];
      final g = bytes[o + 1];
      final r = bytes[o + 2];
      final a = bytes[o + 3];
      out.setPixelRgba(x, y, r, g, b, a);
    }
  }
  return out;
}

img.Image _yuv420ToImage(CameraImage image) {
  final width = image.width;
  final height = image.height;
  final yPlane = image.planes[0];
  final uPlane = image.planes[1];
  final vPlane = image.planes[2];
  final out = img.Image(width: width, height: height);
  final yRowStride = yPlane.bytesPerRow;
  final uvRowStride = uPlane.bytesPerRow;
  final uvPixelStride = uPlane.bytesPerPixel ?? 1;

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final yIndex = y * yRowStride + x;
      final uvIndex = uvPixelStride * (x >> 1) + uvRowStride * (y >> 1);
      final yp = yPlane.bytes[yIndex];
      final up = uPlane.bytes[uvIndex];
      final vp = vPlane.bytes[uvIndex];
      final r = (yp + vp * 1436 / 1024 - 179).round().clamp(0, 255);
      final g = (yp - up * 46549 / 131072 + 44 - vp * 93604 / 131072 + 91)
          .round()
          .clamp(0, 255);
      final b = (yp + up * 1814 / 1024 - 227).round().clamp(0, 255);
      out.setPixelRgba(x, y, r, g, b, 255);
    }
  }
  return out;
}
