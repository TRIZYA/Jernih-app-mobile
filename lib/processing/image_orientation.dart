import 'package:image/image.dart' as img;

img.Image applyExifOrientation(img.Image image) {
  final orientation = image.exif.imageIfd.orientation;
  if (orientation == null || orientation == 1) {
    return img.Image.from(image);
  }
  return img.bakeOrientation(image);
}
