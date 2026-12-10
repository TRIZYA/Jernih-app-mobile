import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:image/image.dart' as img;

import '../processing/image_orientation.dart';
import '../processing/tiling.dart';
import '../processing/image_enhancement.dart';
import 'upscale_engine.dart';

class OnnxEngine implements UpscaleEngine {
  OnnxEngine({this.preferredProvider = OrtProvider.CPU});

  final OrtProvider preferredProvider;

  @override
  String get name => 'Real-ESRGAN ONNX (${preferredProvider.name})';

  @override
  Future<UpscaleResult> upscale(
    UpscaleRequest request, {
    void Function(UpscaleProgress progress)? onProgress,
  }) async {
    if (request.scale != 2 && request.scale != 4) {
      throw ArgumentError('Skala ONNX hanya mendukung 2x atau 4x.');
    }

    final decoded = img.decodeImage(request.bytes);
    if (decoded == null) {
      throw const FormatException('File gambar tidak dapat dibaca.');
    }
    final oriented = applyExifOrientation(decoded);
    final whiteSource = img.Image(
      width: oriented.width,
      height: oriented.height,
    );
    img.fill(
      whiteSource,
      color: img.ColorRgb8(255, 255, 255),
    );
    img.compositeImage(whiteSource, oriented);
    final source = applyPreUpscaleNoiseReduction(
      whiteSource,
      request.noiseReduction,
    );

    final runtime = OnnxRuntime();
    final available = await runtime.getAvailableProviders();
    final providers = <OrtProvider>[];
    if (available.contains(preferredProvider)) {
      providers.add(preferredProvider);
    }
    if (available.contains(OrtProvider.CPU) &&
        !providers.contains(OrtProvider.CPU)) {
      providers.add(OrtProvider.CPU);
    }
    if (available.contains(OrtProvider.XNNPACK) &&
        !providers.contains(OrtProvider.XNNPACK)) {
      providers.add(OrtProvider.XNNPACK);
    }

    final session = await runtime.createSessionFromAsset(
      'assets/models/realesr-general-x4v3.onnx',
      options: OrtSessionOptions(
        intraOpNumThreads: 2,
        providers: providers.isEmpty ? null : providers,
        useArena: true,
      ),
    );

    try {
      final inputName = session.inputNames.first;
      final outputName = session.outputNames.first;
      const tileSize = 128;
      final plan = createTilingPlan(
        imageWidth: source.width,
        imageHeight: source.height,
        tileSize: tileSize,
        padding: 12,
      );

      final canvas = img.Image(
        width: source.width * request.scale,
        height: source.height * request.scale,
      );
      img.fill(
        canvas,
        color: img.ColorRgb8(255, 255, 255),
      );

      for (var index = 0; index < plan.tiles.length; index++) {
        if (request.isCancelled?.call() ?? false) {
          throw const UpscaleCancelledException();
        }
        final tile = plan.tiles[index];
        final padded = copyTileWithPadding(source, tile, plan.padding);
        final normalized = Float32List(padded.width * padded.height * 3);
        final planeSize = padded.width * padded.height;
        for (var y = 0; y < padded.height; y++) {
          for (var x = 0; x < padded.width; x++) {
            final pixelIndex = y * padded.width + x;
            final pixel = padded.getPixel(x, y);
            normalized[pixelIndex] = pixel.r / 255;
            normalized[planeSize + pixelIndex] = pixel.g / 255;
            normalized[planeSize * 2 + pixelIndex] = pixel.b / 255;
          }
        }

        final input = await OrtValue.fromList(normalized, [
          1,
          3,
          padded.height,
          padded.width,
        ]);

        final outputs = <String, OrtValue>{};
        try {
          outputs.addAll(
            await session.run(
              {inputName: input},
              options: OrtRunOptions(
                terminate: request.isCancelled?.call() ?? false,
              ),
            ),
          );
          if (request.isCancelled?.call() ?? false) {
            throw const UpscaleCancelledException();
          }
          final output = outputs[outputName] ?? outputs.values.first;
          final outputData = await output.asFlattenedList();
          final shape = output.shape;
          if (shape.length < 4) {
            throw StateError('Shape output ONNX tidak valid: $shape');
          }

          final outHeight = shape[2];
          final outWidth = shape[3];
          if (outHeight < tile.height * 4 || outWidth < tile.width * 4) {
            throw StateError(
              'Output ONNX terlalu kecil: ${outWidth}x$outHeight',
            );
          }

          final tileOutput = img.Image(width: outWidth, height: outHeight);
          final planeSize = outHeight * outWidth;
          for (var y = 0; y < outHeight; y++) {
            for (var x = 0; x < outWidth; x++) {
              final pixelIndex = y * outWidth + x;
              if (pixelIndex + (planeSize * 2) >= outputData.length) continue;

              final r = (outputData[pixelIndex] as num).clamp(0, 1) * 255;
              final g =
                  (outputData[planeSize + pixelIndex] as num).clamp(0, 1) * 255;
              final b =
                  (outputData[(planeSize * 2) + pixelIndex] as num).clamp(
                    0,
                    1,
                  ) *
                  255;
              tileOutput.setPixelRgba(
                x,
                y,
                r.round(),
                g.round(),
                b.round(),
                255,
              );
            }
          }

          final left = math.max(0, tile.x - plan.padding);
          final top = math.max(0, tile.y - plan.padding);
          final cropX = (tile.x - left) * 4;
          final cropY = (tile.y - top) * 4;
          final cropWidth = tile.width * 4;
          final cropHeight = tile.height * 4;
          final destinationWidth = tile.width * request.scale;
          final destinationHeight = tile.height * request.scale;
          final core = img.copyCrop(
            tileOutput,
            x: cropX,
            y: cropY,
            width: math.min(cropWidth, tileOutput.width - cropX),
            height: math.min(cropHeight, tileOutput.height - cropY),
          );
          final composited = request.scale == 4
              ? core
              : img.copyResize(
                  core,
                  width: destinationWidth,
                  height: destinationHeight,
                  interpolation: img.Interpolation.cubic,
                );
          img.compositeImage(
            canvas,
            composited,
            dstX: tile.x * request.scale,
            dstY: tile.y * request.scale,
          );
        } finally {
          for (final disposedOutput in outputs.values) {
            await disposedOutput.dispose();
          }
          await input.dispose();
        }

        onProgress?.call(
          UpscaleProgress(completed: index + 1, total: plan.tiles.length),
        );
      }

      final polished = applyImageEnhancement(
        canvas,
        noiseReduction: request.noiseReduction,
        sharpness: request.sharpness,
        contrast: request.contrast,
        applyNoiseReduction: false,
      );
      final encoded = img.encodePng(polished);
      return UpscaleResult(
        bytes: encoded,
        width: polished.width,
        height: polished.height,
        engineName: name,
      );
    } finally {
      await session.close();
    }
  }
}
