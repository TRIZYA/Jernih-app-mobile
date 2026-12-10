import 'dart:math' as math;

import 'package:image/image.dart' as img;

class TileRect {
  const TileRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final int x;
  final int y;
  final int width;
  final int height;
}

class TilingPlan {
  const TilingPlan({
    required this.tiles,
    required this.tileSize,
    required this.padding,
  });

  final List<TileRect> tiles;
  final int tileSize;
  final int padding;
}

TilingPlan createTilingPlan({
  required int imageWidth,
  required int imageHeight,
  int tileSize = 128,
  int padding = 12,
}) {
  if (imageWidth <= 0 || imageHeight <= 0) {
    throw ArgumentError('Dimensi gambar harus lebih besar dari nol.');
  }

  final tiles = <TileRect>[];
  for (var y = 0; y < imageHeight; y += tileSize) {
    for (var x = 0; x < imageWidth; x += tileSize) {
      tiles.add(
        TileRect(
          x: x,
          y: y,
          width: math.min(tileSize, imageWidth - x),
          height: math.min(tileSize, imageHeight - y),
        ),
      );
    }
  }
  return TilingPlan(tiles: tiles, tileSize: tileSize, padding: padding);
}

img.Image copyTileWithPadding(img.Image source, TileRect tile, int padding) {
  final left = math.max(0, tile.x - padding);
  final top = math.max(0, tile.y - padding);
  final right = math.min(source.width, tile.x + tile.width + padding);
  final bottom = math.min(source.height, tile.y + tile.height + padding);

  return img.copyCrop(
    source,
    x: left,
    y: top,
    width: right - left,
    height: bottom - top,
  );
}
