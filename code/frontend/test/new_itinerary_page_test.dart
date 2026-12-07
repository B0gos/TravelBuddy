import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/views/new_itinerary_page.dart';

void main() {
  testWidgets('empty form explains all three missing fields', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NewItineraryPage()));
    await tester.tap(find.text('Preview sample itinerary'));
    await tester.pump();

    expect(find.text('Enter a destination.'), findsOneWidget);
    expect(find.text('Select your travel dates.'), findsOneWidget);
    expect(find.text('Enter a budget, for example 500 or 500.50.'),
        findsOneWidget);
    expect(find.textContaining('Sample itinerary for'), findsNothing);
  });

  testWidgets('two-day trip shows submitted details and both activity cards',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NewItineraryPage()));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'Seattle');
    await tester.enterText(fields.last, '500');
    await tester.tap(find.text('Select travel dates'));
    await tester.pumpAndSettle();

    final dialog = find.byType(DateRangePickerDialog);
    final labels = MaterialLocalizations.of(tester.element(dialog));
    await tester.tap(find.byTooltip(labels.inputDateModeButtonLabel));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final first = DateTime(now.year, now.month + 1, 10);
    final second = DateTime(now.year, now.month + 1, 11);
    final inputs =
        find.descendant(of: dialog, matching: find.byType(EditableText));
    await tester.enterText(inputs.first, labels.formatCompactDate(first));
    await tester.enterText(inputs.last, labels.formatCompactDate(second));
    await tester.tap(find.text(labels.okButtonLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview sample itinerary'));
    await tester.pumpAndSettle();

    expect(find.text('Sample itinerary for Seattle'), findsOneWidget);
    expect(find.text(r'Trip budget: $500.00'), findsOneWidget);
    for (final (date, activity) in [
      (first, 'Explore downtown'),
      (second, 'Visit a museum'),
    ]) {
      final heading = find.text(labels.formatFullDate(date));
      await tester.scrollUntilVisible(heading, 120,
          scrollable: find
              .descendant(
                  of: find.byType(ListView), matching: find.byType(Scrollable))
              .first);
      final card = find.ancestor(of: heading, matching: find.byType(Card));
      expect(find.descendant(of: card, matching: find.text(activity)),
          findsOneWidget);
    }
  });
}
