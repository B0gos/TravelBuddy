import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/main.dart';

void main() {
  testWidgets('create itinerary adds it to the homepage', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('No itineraries yet'), findsOneWidget);
    await tester.tap(find.text('New itinerary'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'Seattle');
    await tester.enterText(fields.last, '500');
    await tester.tap(find.text('Select travel dates'));
    await tester.pumpAndSettle();

    final dialog = find.byType(DateRangePickerDialog);
    final localizations = MaterialLocalizations.of(tester.element(dialog));
    await tester.tap(find.byTooltip(localizations.inputDateModeButtonLabel));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month + 1, 10);
    final endDate = DateTime(now.year, now.month + 1, 11);
    final dateInputs = find.descendant(
      of: dialog,
      matching: find.byType(EditableText),
    );
    await tester.enterText(
      dateInputs.first,
      localizations.formatCompactDate(startDate),
    );
    await tester.enterText(
      dateInputs.last,
      localizations.formatCompactDate(endDate),
    );
    await tester.tap(find.text(localizations.okButtonLabel));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Preview sample itinerary'));
    await tester.pumpAndSettle();
    expect(find.text('Sample itinerary for Seattle'), findsOneWidget);
    final saveButton = find.text('Save itinerary');
    final previewList = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      saveButton,
      120,
      scrollable: previewList.first,
    );
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('No itineraries yet'), findsNothing);
    expect(find.text('Seattle'), findsOneWidget);
    expect(find.textContaining(r'Budget: $500.00'), findsOneWidget);

    await tester.tap(find.text('Seattle'));
    await tester.pumpAndSettle();
    expect(find.text('Edit itinerary'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    final deleteButton = find.widgetWithText(TextButton, 'Delete');
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    expect(find.text('Delete itinerary?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Seattle'), findsOneWidget);

    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No itineraries yet'), findsOneWidget);
  });
}
