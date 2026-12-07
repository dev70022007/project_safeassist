import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeassist/app.dart';

void main() {
  testWidgets('SafeAssistApp renders 4 navigation tabs and link banner',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SafeAssistApp());

    expect(find.text('SafeAssist'), findsOneWidget);
    expect(find.text('No active chair'), findsOneWidget);
    expect(find.text('Link: Disconnected'), findsOneWidget);

    expect(find.text('Connect'), findsOneWidget);
    expect(find.text('Control'), findsOneWidget);
    expect(find.text('Dispatch'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);

    await tester.tap(find.text('Control'));
    await tester.pumpAndSettle();
    expect(find.text('Manual Control'), findsOneWidget);

    await tester.tap(find.text('Dispatch'));
    await tester.pumpAndSettle();
    expect(find.text('Dispatch'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Status'));
    await tester.pumpAndSettle();
    expect(find.text('Chair Status'), findsOneWidget);
  });
}
