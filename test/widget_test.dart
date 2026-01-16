import 'package:flutter_test/flutter_test.dart';

import 'package:racer/main.dart';

void main() {
  testWidgets('Main menu displays correctly', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const RacerApp());

    // Verify that the title is displayed
    expect(find.text('RACER'), findsOneWidget);
    expect(find.text('GRAND PRIX RACING RPG'), findsOneWidget);

    // Verify menu buttons exist
    expect(find.text('QUICK RACE'), findsOneWidget);
    expect(find.text('CAREER'), findsOneWidget);
    expect(find.text('GARAGE'), findsOneWidget);
    expect(find.text('MULTIPLAYER'), findsOneWidget);
    expect(find.text('SETTINGS'), findsOneWidget);
  });
}
