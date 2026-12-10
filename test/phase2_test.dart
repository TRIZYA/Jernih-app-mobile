import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:jernih_app/engines/classic_engine.dart';
import 'package:jernih_app/engines/upscale_engine.dart';
import 'package:jernih_app/processing/isolate_runner.dart';
import 'package:jernih_app/processing/tiling.dart';
import 'package:jernih_app/processing/image_analysis.dart';
import 'package:jernih_app/processing/image_enhancement.dart';

void main() {
  test('tiling plan covers image edges', () {
    final plan = createTilingPlan(
      imageWidth: 300,
      imageHeight: 200,
      tileSize: 128,
      padding: 12,
    );

    expect(plan.tiles, hasLength(6));
    expect(plan.tiles.last.x, 256);
    expect(plan.tiles.last.y, 128);
    expect(plan.tiles.last.width, 44);
    expect(plan.tiles.last.height, 72);
  });

  test('classic engine performs a real 2x upscale', () async {
    final source = img.Image(width: 64, height: 48);
    img.fill(source, color: img.ColorRgb8(120, 140, 160));
    final bytes = img.encodeJpg(source, quality: 90);

    final result = await ClassicEngine().upscale(
      UpscaleRequest(
        bytes: bytes,
        scale: 2,
        mode: UpscaleMode.classic,
        preset: UpscalePreset.photo,
      ),
    );

    expect(result.width, 128);
    expect(result.height, 96);
    expect(result.engineName, 'Cadangan klasik');
    expect(result.bytes, isNotEmpty);
  });

  test('isolate runner can be cancelled immediately', () async {
    final runner = IsolateRunner(engine: ClassicEngine());

    final source = img.Image(width: 1024, height: 1024);
    img.fill(source, color: img.ColorRgb8(255, 255, 255));

    final future = runner.run(
      UpscaleRequest(
        bytes: img.encodePng(source),
        scale: 2,
        mode: UpscaleMode.classic,
        preset: UpscalePreset.photo,
      ),
    );
    runner.cancel();

    await expectLater(future, throwsA(isA<ProcessCancelledException>()));
  });

  test('photo fixture remains readable', () async {
    final file = File('test/fixtures/photo_blur.jpg');
    final bytes = await file.readAsBytes();

    expect(bytes, isNotEmpty);
    expect(img.decodeImage(bytes), isNotNull);
  });

  test('image analysis returns a local suggestion', () {
    final source = img.Image(width: 64, height: 48);
    img.fill(source, color: img.ColorRgb8(120, 140, 160));

    final analysis = analyzeImageForSuggestion(source);

    expect(analysis.blurVariance, isA<double>());
    expect(analysis.suggestedPreset, isNotEmpty);
    expect([2, 4], contains(analysis.suggestedScale));
  });

  test('enhancement returns a usable image', () {
    final source = img.Image(width: 32, height: 32);
    img.fill(source, color: img.ColorRgb8(100, 120, 140));

    final result = applyImageEnhancement(
      source,
      noiseReduction: 35,
      sharpness: 65,
      contrast: 15,
    );

    expect(result.width, 32);
    expect(result.height, 32);
  });

  test('disabled enhancement keeps pixels unchanged', () {
    final source = img.Image(width: 32, height: 32);
    img.fill(source, color: img.ColorRgb8(120, 140, 160));

    final result = applyImageEnhancement(
      source,
      noiseReduction: 0,
      sharpness: 0,
      contrast: 0,
    );

    expect(result.getPixel(16, 16).r, 120);
    expect(result.getPixel(16, 16).g, 140);
    expect(result.getPixel(16, 16).b, 160);
  });

  test('enhancement matches web sharpening and contrast formulas', () {
    expect(adjustPixelChannel(120, 80, 50, 0).round(), 136);
    expect(adjustPixelChannel(200, 200, 0, 20).round(), 212);
  });
}
