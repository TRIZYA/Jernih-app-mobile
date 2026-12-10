import 'package:image/image.dart' as img;

import '../processing/image_orientation.dart';
import '../processing/image_enhancement.dart';
import 'upscale_engine.dart';

class ClassicEngine implements UpscaleEngine {
  @override
  String get name => 'Cadangan klasik';

  @override
  Future<UpscaleResult> upscale(
    UpscaleRequest request, {
    void Function(UpscaleProgress progress)? onProgress,
  }) async {
    if (request.scale != 2 && request.scale != 4) {
      throw ArgumentError('Skala hanya mendukung 2x atau 4x.');
    }

    final decoded = img.decodeImage(request.bytes);
    if (decoded == null) {
      throw const FormatException('File gambar tidak dapat dibaca.');
    }
    final image = applyExifOrientation(decoded);

    onProgress?.call(const UpscaleProgress(completed: 0, total: 1));
    final result = img.copyResize(
      image,
      width: image.width * request.scale,
      height: image.height * request.scale,
      interpolation: img.Interpolation.average,
    );
    final polished = applyImageEnhancement(
      result,
      noiseReduction: request.noiseReduction,
      sharpness: request.sharpness,
      contrast: request.contrast,
    );
    onProgress?.call(const UpscaleProgress(completed: 1, total: 1));

    final encoded = img.encodePng(polished);
    return UpscaleResult(
      bytes: encoded,
      width: polished.width,
      height: polished.height,
      engineName: name,
    );
  }
}
