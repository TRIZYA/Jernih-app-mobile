import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:jernih_app/features/compare/compare_slider.dart';

void main() {
  testWidgets('compare slider shows both sides and moves its divider', (
    tester,
  ) async {
    final image = img.Image(width: 8, height: 8);
    final bytes = img.encodePng(image);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompareSlider(before: bytes, after: bytes),
        ),
      ),
    );

    expect(find.text('Asli'), findsWidgets);
    expect(find.text('Hasil'), findsWidgets);
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.value, 0.5);

    await tester.drag(find.byType(Slider), const Offset(80, 0));
    await tester.pumpAndSettle();

    expect(tester.widget<Slider>(find.byType(Slider)).value, greaterThan(0.5));
  });

  testWidgets('slider clips the original image to the divider position', (
    tester,
  ) async {
    final image = img.Image(width: 8, height: 8);
    final bytes = img.encodePng(image);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 700,
            child: CompareSlider(before: bytes, after: bytes, aspectRatio: 2),
          ),
        ),
      ),
    );

    Rect originalClip() {
      final clipper = tester.widget<ClipRect>(
        find.byKey(const Key('comparison-original-clip')),
      );
      final sceneSize = tester.getSize(
        find.byKey(const Key('comparison-scene')),
      );
      return clipper.clipper!.getClip(sceneSize);
    }

    expect(originalClip().width, 200);

    tester.widget<Slider>(find.byType(Slider)).onChanged!(0);
    await tester.pump();
    expect(originalClip().width, 0);

    tester.widget<Slider>(find.byType(Slider)).onChanged!(1);
    await tester.pump();
    expect(originalClip().width, 400);
  });

  testWidgets('comparison scene fits the image aspect ratio', (tester) async {
    final image = img.Image(width: 8, height: 8);
    final bytes = img.encodePng(image);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              height: 700,
              child: CompareSlider(before: bytes, after: bytes, aspectRatio: 2),
            ),
          ),
        ),
      ),
    );

    final scene = tester.widget<SizedBox>(
      find.byKey(const Key('comparison-scene')),
    );
    expect(scene.width, 400);
    expect(scene.height, 200);
  });

  testWidgets('divider handle stays inside the image at both edges', (
    tester,
  ) async {
    final image = img.Image(width: 8, height: 8);
    final bytes = img.encodePng(image);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              height: 700,
              child: CompareSlider(before: bytes, after: bytes, aspectRatio: 2),
            ),
          ),
        ),
      ),
    );

    final sliderFinder = find.byType(Slider);
    tester.widget<Slider>(sliderFinder).onChanged!(0);
    await tester.pump();
    final sceneFinder = find.byKey(const Key('comparison-scene'));
    final handleFinder = find.byKey(const Key('compare-divider-handle'));
    expect(tester.getRect(handleFinder).left, tester.getRect(sceneFinder).left);

    tester.widget<Slider>(sliderFinder).onChanged!(1);
    await tester.pump();
    expect(
      tester.getRect(handleFinder).right,
      tester.getRect(sceneFinder).right,
    );
  });

  testWidgets('divider handle stays small and fixed while zooming', (
    tester,
  ) async {
    final image = img.Image(width: 8, height: 8);
    final bytes = img.encodePng(image);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompareSlider(before: bytes, after: bytes),
        ),
      ),
    );

    final handle = find.byKey(const Key('compare-divider-handle'));
    final handleSizeBefore = tester.getSize(handle);
    expect(handleSizeBefore, const Size(24, 32));
    expect(
      find.ancestor(
        of: handle,
        matching: find.byKey(const Key('comparison-transform')),
      ),
      findsNothing,
    );

    await tester.tap(find.byTooltip('Perbesar'));
    await tester.pump();

    expect(tester.getSize(handle), handleSizeBefore);
  });

  testWidgets('zoom controls update magnification and reset the divider', (
    tester,
  ) async {
    final image = img.Image(width: 8, height: 8);
    final bytes = img.encodePng(image);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompareSlider(before: bytes, after: bytes),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Perbesar'));
    await tester.pump();
    expect(find.text('125%'), findsOneWidget);

    await tester.drag(find.byType(Slider), const Offset(80, 0));
    await tester.pump();
    expect(tester.widget<Slider>(find.byType(Slider)).value, greaterThan(0.5));

    await tester.tap(find.byTooltip('Atur ulang tampilan'));
    await tester.pump();
    expect(find.text('100%'), findsOneWidget);
    expect(tester.widget<Slider>(find.byType(Slider)).value, 0.5);
  });

  testWidgets('uses native result scale by default', (tester) async {
    final image = img.Image(width: 8, height: 8);
    final bytes = img.encodePng(image);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 700,
            child: CompareSlider(
              before: bytes,
              after: bytes,
              aspectRatio: 2,
              beforeWidth: 360,
              beforeHeight: 180,
              afterWidth: 720,
              afterHeight: 360,
            ),
          ),
        ),
      ),
    );

    final scene = tester.widget<SizedBox>(
      find.byKey(const Key('comparison-scene')),
    );
    expect(scene.width, 720);
    expect(scene.height, 360);
  });

  testWidgets('native scale uses the real result dimensions', (tester) async {
    final image = img.Image(width: 8, height: 8);
    final bytes = img.encodePng(image);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 700,
            child: CompareSlider(
              before: bytes,
              after: bytes,
              aspectRatio: 2,
              beforeWidth: 360,
              beforeHeight: 180,
              afterWidth: 720,
              afterHeight: 360,
            ),
          ),
        ),
      ),
    );

    final scene = tester.widget<SizedBox>(
      find.byKey(const Key('comparison-scene')),
    );
    expect(scene.width, 720);
    expect(scene.height, 360);
  });

  testWidgets('zoom and pan do not change the fixed comparison viewport', (
    tester,
  ) async {
    final image = img.Image(width: 8, height: 8);
    final bytes = img.encodePng(image);
    final scrollController = ScrollController();
    var zoomed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: ListView(
              controller: scrollController,
              physics: zoomed ? const NeverScrollableScrollPhysics() : null,
              children: [
                CompareSlider(
                  before: bytes,
                  after: bytes,
                  aspectRatio: 0.5,
                  onZoomChanged: (value) => setState(() => zoomed = value),
                ),
                const SizedBox(height: 800),
              ],
            ),
          ),
        ),
      ),
    );

    final viewport = find.byKey(const Key('comparison-viewport'));
    final viewportRectBefore = tester.getRect(viewport);
    final scrollOffsetBefore = scrollController.offset;

    await tester.tap(find.byTooltip('Perbesar'));
    await tester.pump();
    expect(zoomed, isTrue);
    await tester.dragFrom(
      tester.getTopLeft(viewport) + const Offset(400, 200),
      const Offset(0, -30),
    );
    await tester.pump();

    expect(tester.getRect(viewport), viewportRectBefore);
    expect(scrollController.offset, scrollOffsetBefore);
    final transform = tester.widget<Transform>(
      find.byKey(const Key('comparison-transform')),
    );
    expect(transform.transform.entry(1, 3), isNot(0));
    expect(transform.transform.entry(1, 3), lessThan(0));
    scrollController.dispose();
  });
}
