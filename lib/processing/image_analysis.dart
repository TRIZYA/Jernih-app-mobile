import 'dart:math' as math;

import 'package:image/image.dart' as img;

class ImageAnalysis {
  const ImageAnalysis({
    required this.blurVariance,
    required this.suggestedPreset,
    required this.suggestedScale,
  });

  final double blurVariance;
  final String suggestedPreset;
  final int suggestedScale;

  bool get isLikelyBlurry => blurVariance < 100;
}

ImageAnalysis analyzeImageForSuggestion(img.Image image) {
  final gray = img.grayscale(
    img.copyResize(
      image,
      width: math.min(image.width, 320),
      height: math.min(image.height, 320),
    ),
  );

  var sum = 0.0;
  var sumSquared = 0.0;
  var count = 0;
  for (var y = 1; y < gray.height - 1; y++) {
    for (var x = 1; x < gray.width - 1; x++) {
      final laplacian =
          gray.getPixel(x - 1, y).luminance -
          (4 * gray.getPixel(x, y).luminance) +
          gray.getPixel(x + 1, y).luminance +
          gray.getPixel(x, y - 1).luminance +
          gray.getPixel(x, y + 1).luminance;
      final value = laplacian.toDouble();
      sum += value;
      sumSquared += value * value;
      count++;
    }
  }

  if (count == 0) {
    return const ImageAnalysis(
      blurVariance: 0,
      suggestedPreset: 'Foto',
      suggestedScale: 2,
    );
  }

  final mean = sum / count;
  final variance = (sumSquared / count) - (mean * mean);
  final likelyBlurry = variance < 100;
  return ImageAnalysis(
    blurVariance: variance,
    suggestedPreset: likelyBlurry ? 'Foto' : 'Ilustrasi',
    suggestedScale: image.width * image.height < 500 * 1000 ? 4 : 2,
  );
}
