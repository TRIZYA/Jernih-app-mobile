import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:jernih_app/engines/engine_selector.dart';
import 'package:jernih_app/engines/upscale_engine.dart';

void main() {
  test('classic mode is selected and produces a real result', () async {
    final source = img.Image(width: 32, height: 24);
    img.fill(source, color: img.ColorRgb8(100, 120, 140));

    final selector = EngineSelector();
    final result = await selector.upscale(
      UpscaleRequest(
        bytes: img.encodePng(source),
        scale: 2,
        mode: UpscaleMode.classic,
        preset: UpscalePreset.photo,
      ),
    );

    final decoded = img.decodeImage(result.bytes);
    expect(result.engineName, 'Cadangan klasik');
    expect(decoded?.width, 64);
    expect(decoded?.height, 48);
  });

  test('engine selector tracks cancellation and reset', () {
    final selector = EngineSelector();

    expect(selector.isCancelled, isFalse);
    selector.cancel();
    expect(selector.isCancelled, isTrue);
    selector.reset();
    expect(selector.isCancelled, isFalse);
  });
}
