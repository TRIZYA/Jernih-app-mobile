import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:jernih_app/processing/image_orientation.dart';

void main() {
  test('orientation helper preserves normal image dimensions', () {
    final source = img.Image(width: 40, height: 24);
    img.fill(source, color: img.ColorRgb8(120, 140, 160));

    final oriented = applyExifOrientation(source);

    expect(oriented.width, 40);
    expect(oriented.height, 24);
  });
}
