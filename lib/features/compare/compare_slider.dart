import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

class CompareSlider extends StatefulWidget {
  const CompareSlider({
    required this.before,
    required this.after,
    this.aspectRatio = 1,
    this.beforeWidth,
    this.beforeHeight,
    this.afterWidth,
    this.afterHeight,
    this.onZoomChanged,
    super.key,
  });

  final Uint8List before;
  final Uint8List after;
  final double aspectRatio;
  final int? beforeWidth;
  final int? beforeHeight;
  final int? afterWidth;
  final int? afterHeight;
  final ValueChanged<bool>? onZoomChanged;

  @override
  State<CompareSlider> createState() => _CompareSliderState();
}

class _CompareSliderState extends State<CompareSlider> {
  static const double _handleWidth = 24.0;
  static const double _handleHeight = 32.0;
  static const double _handleHitSlop = 28.0;

  double _position = 0.5;
  double _scale = 1;
  Offset _translation = Offset.zero;
  double _gestureStartScale = 1;
  Offset _gestureStartTranslation = Offset.zero;
  Offset _gestureStartFocalPoint = Offset.zero;
  bool _adjustDividerOnDrag = false;

  void _notifyZoomChanged() {
    widget.onZoomChanged?.call(_scale > 1.01);
  }

  void _resetView() {
    setState(() {
      _scale = 1;
      _translation = Offset.zero;
      _position = 0.5;
    });
    _notifyZoomChanged();
  }

  void _showNativeResult(BuildContext context) {
    final dpr = MediaQuery.of(context).devicePixelRatio;
    showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (dialogContext) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Hasil skala asli'),
            actions: [
              IconButton(
                tooltip: 'Tutup',
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          body: InteractiveViewer(
            constrained: false,
            minScale: 0.25,
            maxScale: 8,
            child: Image.memory(
              widget.after,
              // scale = dpr -> 1 piksel gambar = 1 piksel layar
              scale: dpr,
              fit: BoxFit.none,
              filterQuality: FilterQuality.none,
            ),
          ),
        ),
      ),
    );
  }

  /// Ukuran scene: native (1 piksel hasil = 1 piksel layar) atau fit.
  Size _computeSceneSize(Size viewportSize, double dpr) {
    final aspectRatio = widget.aspectRatio.isFinite && widget.aspectRatio > 0
        ? widget.aspectRatio
        : 1.0;

    final w = widget.afterWidth;
    final h = widget.afterHeight;
    final hasNative = w != null && h != null && w > 0 && h > 0;

    if (hasNative) {
      return Size(w / dpr, h / dpr);
    }

    return aspectRatio > viewportSize.width / viewportSize.height
        ? Size(viewportSize.width, viewportSize.width / aspectRatio)
        : Size(viewportSize.height * aspectRatio, viewportSize.height);
  }

  double _dividerX(Size viewportSize, Size sceneSize) {
    final center = Offset(viewportSize.width / 2, viewportSize.height / 2);
    final sceneLeft = (viewportSize.width - sceneSize.width) / 2;
    return center.dx +
        _translation.dx +
        _scale * (sceneLeft + sceneSize.width * _position - center.dx);
  }

  double _positionFromViewportX(
    double x, {
    required Size viewportSize,
    required Size sceneSize,
  }) {
    final cx = viewportSize.width / 2;
    final sceneLeft = (viewportSize.width - sceneSize.width) / 2;
    final sceneX = (x - cx - _translation.dx) / _scale + cx - sceneLeft;
    return (sceneX / sceneSize.width).clamp(0.0, 1.0).toDouble();
  }

  Offset _clampTranslation(
    Offset translation, {
    required Size viewportSize,
    required Size sceneSize,
    required double scale,
  }) {
    double clampAxis(double value, double viewportExtent, double sceneExtent) {
      final scaledExtent = sceneExtent * scale;
      if (scaledExtent <= viewportExtent) return 0;
      final limit = (scaledExtent - viewportExtent) / 2;
      return value.clamp(-limit, limit).toDouble();
    }

    return Offset(
      clampAxis(translation.dx, viewportSize.width, sceneSize.width),
      clampAxis(translation.dy, viewportSize.height, sceneSize.height),
    );
  }

  void _changeZoom(
    double factor, {
    required Size viewportSize,
    required Size sceneSize,
  }) {
    final nextScale = (_scale * factor).clamp(1.0, 8.0).toDouble();
    if (nextScale == _scale) return;

    setState(() {
      _scale = nextScale;
      _translation = _clampTranslation(
        _translation,
        viewportSize: viewportSize,
        sceneSize: sceneSize,
        scale: _scale,
      );
    });
    _notifyZoomChanged();
  }

  void _onScaleStart(
    ScaleStartDetails details, {
    required Size viewportSize,
    required Size sceneSize,
  }) {
    _gestureStartScale = _scale;
    _gestureStartTranslation = _translation;
    _gestureStartFocalPoint = details.localFocalPoint;

    final sceneFitsViewport =
        sceneSize.width * _scale <= viewportSize.width + 0.5 &&
        sceneSize.height * _scale <= viewportSize.height + 0.5;
    final nearHandle =
        (details.localFocalPoint.dx - _dividerX(viewportSize, sceneSize))
            .abs() <=
        _handleHitSlop;

    // Geser divider hanya jika gambar muat di viewport (tidak perlu pan)
    // atau jari mulai dekat handle. Selain itu, drag = pan gambar.
    _adjustDividerOnDrag =
        details.pointerCount == 1 &&
        ((_scale <= 1.01 && sceneFitsViewport) || nearHandle);
  }

  void _onScaleUpdate(
    ScaleUpdateDetails details, {
    required Size viewportSize,
    required Size sceneSize,
  }) {
    if (_adjustDividerOnDrag && details.pointerCount == 1) {
      setState(() {
        _position = _positionFromViewportX(
          details.localFocalPoint.dx,
          viewportSize: viewportSize,
          sceneSize: sceneSize,
        );
      });
      return;
    }

    final nextScale = (_gestureStartScale * details.scale)
        .clamp(1.0, 8.0)
        .toDouble();
    final center = Offset(viewportSize.width / 2, viewportSize.height / 2);
    final scaleRatio = nextScale / _gestureStartScale;
    final nextTranslation =
        details.localFocalPoint -
        center -
        (_gestureStartFocalPoint - center - _gestureStartTranslation) *
            scaleRatio;

    setState(() {
      _scale = nextScale;
      _translation = _clampTranslation(
        nextTranslation,
        viewportSize: viewportSize,
        sceneSize: sceneSize,
        scale: _scale,
      );
    });
    _notifyZoomChanged();
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.of(context).devicePixelRatio;

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final viewportHeight = math.min(viewportWidth, 420.0);
        final viewportSize = Size(viewportWidth, viewportHeight);

        final sceneSize = _computeSceneSize(viewportSize, dpr);
        final sceneLeft = (viewportWidth - sceneSize.width) / 2;
        final sceneTop = (viewportHeight - sceneSize.height) / 2;

        final viewportCenter = Offset(viewportWidth / 2, viewportHeight / 2);
        final dividerX = _dividerX(viewportSize, sceneSize);
        final handleLeft = (dividerX - _handleWidth / 2)
            .clamp(0.0, math.max(0.0, viewportWidth - _handleWidth))
            .toDouble();
        final handleTop =
            (viewportCenter.dy + _translation.dy - _handleHeight / 2)
                .clamp(0.0, math.max(0.0, viewportHeight - _handleHeight))
                .toDouble();
        final zoomPercent = (_scale * 100).round();
        final transform = Matrix4.identity()
          ..translateByDouble(_translation.dx, _translation.dy, 0, 1)
          ..scaleByDouble(_scale, _scale, 1, 1);

        // Pada skala asli (atau zoom), tampilkan piksel apa adanya.
        final filterQuality = _scale >= 1
            ? FilterQuality.none
            : FilterQuality.high;

        return Column(
          children: [
            SizedBox(
              key: const Key('comparison-viewport'),
              width: viewportWidth,
              height: viewportHeight,
              child: DecoratedBox(
                decoration: const BoxDecoration(color: Color(0xFF202020)),
                child: ClipRect(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onScaleStart: (details) => _onScaleStart(
                      details,
                      viewportSize: viewportSize,
                      sceneSize: sceneSize,
                    ),
                    onScaleUpdate: (details) => _onScaleUpdate(
                      details,
                      viewportSize: viewportSize,
                      sceneSize: sceneSize,
                    ),
                    onScaleEnd: (_) => _adjustDividerOnDrag = false,
                    child: Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned(
                          left: sceneLeft,
                          top: sceneTop,
                          width: sceneSize.width,
                          height: sceneSize.height,
                          child: Transform(
                            key: const Key('comparison-transform'),
                            alignment: Alignment.center,
                            transform: transform,
                            child: SizedBox(
                              key: const Key('comparison-scene'),
                              width: sceneSize.width,
                              height: sceneSize.height,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.memory(
                                    widget.after,
                                    fit: BoxFit.fill,
                                    filterQuality: filterQuality,
                                  ),
                                  ClipRect(
                                    key: const Key('comparison-original-clip'),
                                    clipper: _LeftFractionClipper(_position),
                                    child: Image.memory(
                                      widget.before,
                                      fit: BoxFit.fill,
                                      filterQuality: filterQuality,
                                    ),
                                  ),
                                  Positioned(
                                    left: sceneSize.width * _position - 1,
                                    top: 0,
                                    bottom: 0,
                                    child: Container(
                                      // garis tetap 2px layar walau di-zoom
                                      width: 2 / _scale,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Label di luar scene: selalu terlihat di viewport.
                        const Positioned(
                          left: 12,
                          top: 12,
                          child: IgnorePointer(child: _CompareLabel('Asli')),
                        ),
                        const Positioned(
                          right: 12,
                          top: 12,
                          child: IgnorePointer(child: _CompareLabel('Hasil')),
                        ),
                        Positioned(
                          left: handleLeft,
                          top: handleTop,
                          child: IgnorePointer(
                            child: Container(
                              key: const Key('compare-divider-handle'),
                              width: _handleWidth,
                              height: _handleHeight,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x33000000),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.drag_indicator,
                                size: 18,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Perkecil',
                  onPressed: () => _changeZoom(
                    0.8,
                    viewportSize: viewportSize,
                    sceneSize: sceneSize,
                  ),
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 48,
                  child: Text('$zoomPercent%', textAlign: TextAlign.center),
                ),
                IconButton(
                  tooltip: 'Perbesar',
                  onPressed: () => _changeZoom(
                    1.25,
                    viewportSize: viewportSize,
                    sceneSize: sceneSize,
                  ),
                  icon: const Icon(Icons.add),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Atur ulang tampilan',
                  onPressed: _resetView,
                  icon: const Icon(Icons.zoom_out_map),
                ),
                IconButton(
                  tooltip: 'Lihat hasil skala asli',
                  onPressed: () => _showNativeResult(context),
                  icon: const Icon(Icons.open_in_full),
                ),
              ],
            ),
            Slider(
              value: _position,
              semanticFormatterCallback: (value) =>
                  '${(value * 100).round()} persen',
              onChanged: (value) => setState(() => _position = value),
            ),
            Semantics(
              label: 'Batas perbandingan Asli dan Hasil',
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text('Asli'), Text('Hasil')],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Memotong sisi kiri scene sebesar [fraction] (0 = hanya hasil, 1 = hanya asli).
class _LeftFractionClipper extends CustomClipper<Rect> {
  const _LeftFractionClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, size.width * fraction, size.height);
  }

  @override
  bool shouldReclip(_LeftFractionClipper oldClipper) {
    return oldClipper.fraction != fraction;
  }
}

class _CompareLabel extends StatelessWidget {
  const _CompareLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(label, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}
