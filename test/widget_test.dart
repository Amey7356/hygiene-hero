// Basic Flutter widget test for Hygiene Hero app.

import 'package:flutter_test/flutter_test.dart';

import 'package:hygiene_hero/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const HygieneHeroApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Should show landing or home content (e.g. Hygiene Hero title)
    expect(find.text('Hygiene Hero'), findsWidgets);
  });
}
