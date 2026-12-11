import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/helpers/export.dart';
import 'package:frontend/objects/itinerary-item.dart';
import 'package:frontend/objects/itinerary.dart';

void main() {
  final first = DateTime(2026, 12, 31);
  final second = DateTime(2027, 1, 1);
  final trip = Itinerary(
    destination: 'Seattle',
    startDate: first,
    endDate: second,
    budget: 500.25,
    items: [
      ItineraryItem(date: second, title: 'Pike Place Market'),
      ItineraryItem(date: second, title: 'Coffee with friends'),
      ItineraryItem(date: first, title: 'Waterfront walk'),
    ],
  );

  test('round trips trip details, assigned days, and activity order', () {
    final restored = decodeItinerary(encodeItinerary(trip));

    expect(restored.destination, trip.destination);
    expect(restored.startDate, first);
    expect(restored.endDate, second);
    expect(restored.budget, 500.25);
    expect(
      restored.items.map((item) => (item.date, item.title)),
      trip.items.map((item) => (item.date, item.title)),
    );
  });

  test('exports place IDs without retaining Google-provided place text', () {
    const placeId = 'ChIJexample123';
    final itineraryWithPlace = Itinerary(
      destination: 'Seattle',
      startDate: first,
      endDate: second,
      budget: 500.25,
      items: [
        ItineraryItem(
          date: first,
          title: 'Pike Place Market',
          googlePlaceId: placeId,
        ),
      ],
    );

    final encoded = encodeItinerary(itineraryWithPlace);
    final activity = (jsonDecode(encoded)['activities'] as List).single as Map;
    expect(activity['title'], 'Google Maps place');
    expect(activity['googlePlaceId'], placeId);

    final restored = decodeItinerary(encoded).items.single;
    expect(restored.googlePlaceId, placeId);
    expect(restored.title, 'Google Maps place');
    expect(encoded, isNot(contains('Pike Place Market')));
  });

  test('rejects invalid, unsupported, and out-of-range itinerary data', () {
    final valid = jsonDecode(encodeItinerary(trip)) as Map<String, dynamic>;
    final invalidFiles = [
      'not JSON',
      '{}',
      jsonEncode({...valid, 'version': 2}),
      jsonEncode({...valid, 'startDate': '2026-02-30'}),
      jsonEncode({...valid, 'budget': -1}),
      jsonEncode({
        ...valid,
        'activities': [
          {'date': '2027-01-02', 'title': 'Too late'},
        ],
      }),
    ];
    for (final source in invalidFiles) {
      expect(() => decodeItinerary(source), throwsFormatException);
    }
  });
}
