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
    expect(
      find.text('Enter a budget, for example 500 or 500.50.'),
      findsOneWidget,
    );
    expect(find.textContaining('Sample itinerary for'), findsNothing);
  });

  testWidgets(
    'two-day trip previews, saves edits, and discards canceled edits',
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
      final inputs = find.descendant(
        of: dialog,
        matching: find.byType(EditableText),
      );
      await tester.enterText(inputs.first, labels.formatCompactDate(first));
      await tester.enterText(inputs.last, labels.formatCompactDate(second));
      await tester.tap(find.text(labels.okButtonLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preview sample itinerary'));
      await tester.pumpAndSettle();

      expect(find.text('Sample itinerary for Seattle'), findsOneWidget);
      expect(find.text(r'Trip budget: $500.00'), findsOneWidget);
      final previewList = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      for (final (date, activity) in [
        (first, 'Explore downtown'),
        (second, 'Visit a museum'),
      ]) {
        final heading = find.text(labels.formatFullDate(date));
        await tester.scrollUntilVisible(heading, 120, scrollable: previewList);
        final card = find.ancestor(of: heading, matching: find.byType(Card));
        expect(
          find.descendant(of: card, matching: find.text(activity)),
          findsOneWidget,
        );
      }

      final editButton = find.widgetWithText(FilledButton, 'Edit itinerary');
      await tester.scrollUntilVisible(editButton, 120, scrollable: previewList);
      await tester.pumpAndSettle();
      await tester.tap(editButton.hitTestable());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Rename Explore downtown'));
      await tester.pumpAndSettle();
      final renameDialog = find.byType(AlertDialog);
      final nameField = find.descendant(
        of: renameDialog,
        matching: find.byType(TextFormField),
      );
      await tester.enterText(nameField, ' ');
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      expect(find.text('Enter an activity name.'), findsOneWidget);
      await tester.enterText(nameField, ' Pike Place Market ');
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove Visit a museum'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add activity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${second.day}'));
      await tester.tap(find.text(labels.okButtonLabel));
      await tester.pumpAndSettle();
      await tester.enterText(nameField, 'Coffee with friends');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Move Try a local restaurant'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to another day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${second.day}'));
      await tester.tap(find.text(labels.okButtonLabel));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Move Try a local restaurant'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move up'));
      await tester.pumpAndSettle();

      final park = find.text('Walk through a neighborhood park');
      final restaurant = find.text('Try a local restaurant');
      expect(
        tester.getCenter(park).dy,
        lessThan(tester.getCenter(restaurant).dy),
      );
      final parkRow = find.ancestor(of: park, matching: find.byType(ListTile));
      final handle = find.descendant(
        of: parkRow,
        matching: find.byIcon(Icons.drag_handle),
      );
      final restaurantRow = find.ancestor(
        of: restaurant,
        matching: find.byType(ListTile),
      );
      final restaurantBounds = tester.getRect(restaurantRow);
      await dragActivity(
        tester,
        handle,
        restaurantBounds.center + Offset(0, restaurantBounds.height / 4),
      );
      expect(
        tester.getCenter(park).dy,
        greaterThan(tester.getCenter(restaurant).dy),
      );

      final firstHeading = find.text(labels.formatFullDate(first));
      await dragActivity(tester, handle, tester.getCenter(firstHeading));
      expect(
        tester.getCenter(park).dy,
        lessThan(tester.getCenter(restaurant).dy),
      );

      final save = find.widgetWithText(FilledButton, 'Save changes');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Pike Place Market'), findsOneWidget);
      expect(find.text('Explore downtown'), findsNothing);
      expect(find.text('Visit a museum'), findsNothing);
      final secondDay = find.ancestor(
        of: find.text(labels.formatFullDate(second)),
        matching: find.byType(Card),
      );
      final activities = tester
          .widgetList<Text>(
            find.descendant(of: secondDay, matching: find.byType(Text)),
          )
          .map((text) => text.data)
          .skip(1);
      expect(activities, ['Try a local restaurant', 'Coffee with friends']);
      final firstDay = find.ancestor(
        of: firstHeading,
        matching: find.byType(Card),
      );
      expect(find.descendant(of: firstDay, matching: park), findsOneWidget);

      await tester.scrollUntilVisible(editButton, 120, scrollable: previewList);
      await tester.pumpAndSettle();
      await tester.tap(editButton.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove Pike Place Market'));
      await tester.pumpAndSettle();
      final cancelButton = find.widgetWithText(TextButton, 'Cancel');
      await tester.ensureVisible(cancelButton);
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();
      expect(find.byType(NewItineraryPage), findsOneWidget);
      expect(find.text('Pike Place Market'), findsOneWidget);
    },
  );
}

Future<void> dragActivity(
  WidgetTester tester,
  Finder handle,
  Offset destination,
) async {
  final drag = await tester.startGesture(tester.getCenter(handle));
  await drag.moveBy(const Offset(24, 0));
  await tester.pump();
  await drag.moveTo(destination);
  await tester.pump();
  final label = find.byKey(const ValueKey('activity-drag-label'));
  expect(
    find.descendant(of: label, matching: find.byType(Text)),
    findsOneWidget,
  );
  await drag.up();
  await tester.pumpAndSettle();
  expect(label, findsNothing);
}
