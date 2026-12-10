import 'dart:typed_data';

enum UpscaleMode { quality, fast, classic }

enum UpscalePreset { photo, document, illustration }

class UpscaleCancelledException implements Exception {
  const UpscaleCancelledException();
}

class UpscaleRequest {
  const UpscaleRequest({
    required this.bytes,
    required this.scale,
    required this.mode,
    required this.preset,
    this.isCancelled,
    this.noiseReduction = 0,
    this.sharpness = 0,
    this.contrast = 0,
  });

  final Uint8List bytes;
  final int scale;
  final UpscaleMode mode;
  final UpscalePreset preset;
  final bool Function()? isCancelled;
  final double noiseReduction;
  final double sharpness;
  final double contrast;
}

class UpscaleProgress {
  const UpscaleProgress({required this.completed, required this.total});

  final int completed;
  final int total;

  double get fraction => total == 0 ? 0 : completed / total;
}

class UpscaleResult {
  const UpscaleResult({
    required this.bytes,
    required this.width,
    required this.height,
    required this.engineName,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final String engineName;
}

abstract interface class UpscaleEngine {
  String get name;

  Future<UpscaleResult> upscale(
    UpscaleRequest request, {
    void Function(UpscaleProgress progress)? onProgress,
  });
}
