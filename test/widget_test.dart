// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:park_easy/main.dart';

void main() {
  testWidgets('Login page renders expected content', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ParkEasyApp());

    expect(find.text('PARKEASY'), findsOneWidget);
    expect(find.text('Selamat Datang Kembali'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
    expect(find.text('Login dengan Google'), findsOneWidget);
  });
}
