import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/objects/itinerary.dart';
import 'package:frontend/objects/itinerary-item.dart';

void main() {
  test('groups activities by calendar day in chronological order', () {
    final first = DateTime(2026, 12, 31);
    final second = DateTime(2027, 1, 1);
    final museum = ItineraryItem(date: second, title: 'Museum');
    final market = ItineraryItem(date: first, title: 'Market');
    final dinner =
        ItineraryItem(date: DateTime(2026, 12, 31, 18), title: 'Dinner');
    final trip = Itinerary(
        destination: 'Seattle',
        startDate: first,
        endDate: second,
        budget: 500,
        items: [museum, market, dinner]);
    final days = trip.itemsByDay;
    expect(days.keys.toList(), [first, second]);
    expect(days[first], [market, dinner]);
    expect(days[second], [museum]);
  });
}
