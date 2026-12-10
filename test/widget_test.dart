// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:jernih_app/app.dart';

void main() {
  testWidgets('Jernih workspace loads empty state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const JernihApp());

    expect(find.text('Jernih'), findsWidgets);
    expect(find.text('Siapkan gambar untuk diperjelas'), findsOneWidget);
    expect(find.text('Pilih dari galeri'), findsOneWidget);
    expect(find.text('Ambil foto'), findsOneWidget);
    expect(
      find.text('JPG, PNG, dan WebP diproses sepenuhnya di perangkat.'),
      findsOneWidget,
    );
  });
}
