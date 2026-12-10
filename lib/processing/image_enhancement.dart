import 'dart:math' as math;

import 'package:image/image.dart' as img;

num adjustPixelChannel(
  num value,
  num neighborAverage,
  num sharpen,
  num contrast,
) {
  final sharpenAmount = (sharpen / 100) * 0.8;
  final sharpened = value + (value - neighborAverage) * sharpenAmount;
  final contrastFactor =
      (259 * (contrast + 255)) / (255 * (259 - contrast));
  return (sharpened - 128) * contrastFactor + 128;
}

img.Image applyPreUpscaleNoiseReduction(
  img.Image source,
  double noiseReduction,
) {
  final strength = (noiseReduction / 100).clamp(0.0, 1.0);
  if (strength <= 0) return source;

  final denoise = img.gaussianBlur(
    source,
    radius: strength < 0.35 ? 1 : strength < 0.75 ? 2 : 3,
  );
  final blend = (strength * 0.35).clamp(0.0, 0.35);
  final blended = img.Image.from(source);
  for (final pixel in blended) {
    final original = source.getPixel(pixel.x, pixel.y);
    final blur = denoise.getPixel(pixel.x, pixel.y);
    pixel.r = (original.r * (1 - blend) + blur.r * blend).round();
    pixel.g = (original.g * (1 - blend) + blur.g * blend).round();
    pixel.b = (original.b * (1 - blend) + blur.b * blend).round();
  }
  return blended;
}

img.Image applyImageEnhancement(
  img.Image source, {
  required double noiseReduction,
  required double sharpness,
  required double contrast,
  bool applyNoiseReduction = true,
}) {
  var result = source;

  if (applyNoiseReduction && noiseReduction > 0) {
    final strength = (noiseReduction / 100).clamp(0.0, 1.0);
    final denoise = img.gaussianBlur(
      result,
      radius: strength < 0.35
          ? 1
          : strength < 0.75
          ? 2
          : 3,
    );
    final blend = (strength * 0.35).clamp(0.0, 0.35);
    final blended = img.Image.from(result);
    for (final pixel in blended) {
      final original = result.getPixel(pixel.x, pixel.y);
      final blur = denoise.getPixel(pixel.x, pixel.y);
      pixel.r = (original.r * (1 - blend) + blur.r * blend).round();
      pixel.g = (original.g * (1 - blend) + blur.g * blend).round();
      pixel.b = (original.b * (1 - blend) + blur.b * blend).round();
    }
    result = blended;
  }

  final contrastAmount = contrast.clamp(-30.0, 30.0);
  if (sharpness > 0 || contrastAmount != 0) {
    final enhanced = img.Image.from(result);
    for (var y = 0; y < result.height; y++) {
      for (var x = 0; x < result.width; x++) {
        if (y == 0 || y == result.height - 1 || x == 0 || x == result.width - 1) {
          continue;
        }
        final pixel = result.getPixel(x, y);
        final neighborAverage = <String, num>{
          'r': (
            result.getPixel(x - 1, y).r +
            result.getPixel(x + 1, y).r +
            result.getPixel(x, y - 1).r +
            result.getPixel(x, y + 1).r
          ) / 4,
          'g': (
            result.getPixel(x - 1, y).g +
            result.getPixel(x + 1, y).g +
            result.getPixel(x, y - 1).g +
            result.getPixel(x, y + 1).g
          ) / 4,
          'b': (
            result.getPixel(x - 1, y).b +
            result.getPixel(x + 1, y).b +
            result.getPixel(x, y - 1).b +
            result.getPixel(x, y + 1).b
          ) / 4,
        };
        final enhancedPixel = enhanced.getPixel(x, y);
        enhancedPixel.r = math
            .max(0, math.min(255, adjustPixelChannel(pixel.r, neighborAverage['r']!, sharpness, contrastAmount).round()))
            .toInt();
        enhancedPixel.g = math
            .max(0, math.min(255, adjustPixelChannel(pixel.g, neighborAverage['g']!, sharpness, contrastAmount).round()))
            .toInt();
        enhancedPixel.b = math
            .max(0, math.min(255, adjustPixelChannel(pixel.b, neighborAverage['b']!, sharpness, contrastAmount).round()))
            .toInt();
      }
    }
    result = enhanced;
  }

  return result;
}
