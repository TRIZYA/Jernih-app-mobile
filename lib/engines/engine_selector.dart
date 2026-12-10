import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'classic_engine.dart';
import 'onnx_engine.dart';
import 'upscale_engine.dart';

class EngineSelectionException implements Exception {
  const EngineSelectionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class EngineSelector {
  EngineSelector();

  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
  }

  void reset() {
    _cancelled = false;
  }

  bool get isCancelled => _cancelled;

  Future<UpscaleResult> upscale(
    UpscaleRequest request, {
    void Function(UpscaleProgress progress)? onProgress,
  }) async {
    switch (request.mode) {
      case UpscaleMode.classic:
        return ClassicEngine().upscale(request, onProgress: onProgress);
      case UpscaleMode.fast:
        try {
          return await OnnxEngine(preferredProvider: OrtProvider.CPU)
              .upscale(request, onProgress: onProgress);
        } on UpscaleCancelledException {
          rethrow;
        } catch (_) {
          return ClassicEngine().upscale(request, onProgress: onProgress);
        }
      case UpscaleMode.quality:
        try {
          return await OnnxEngine(preferredProvider: OrtProvider.CPU)
              .upscale(request, onProgress: onProgress);
        } on UpscaleCancelledException {
          rethrow;
        } catch (_) {
          return ClassicEngine().upscale(request, onProgress: onProgress);
        }
    }
  }
}
