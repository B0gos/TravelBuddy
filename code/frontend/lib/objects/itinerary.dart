import 'dart:collection';

import 'itinerary-item.dart';

class Itinerary {
  Itinerary({
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.budget,
    required Iterable<ItineraryItem> items,
  }) : items = List.unmodifiable(items);

  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final double budget;
  final List<ItineraryItem> items;

  /// Days appear chronologically. Activities keep their order within each day.
  Map<DateTime, List<ItineraryItem>> get itemsByDay {
    final days = SplayTreeMap<DateTime, List<ItineraryItem>>();
    for (final item in items) {
      final date = item.date;
      final day = DateTime(date.year, date.month, date.day);
      days.putIfAbsent(day, () => []).add(item);
    }
    return days;
  }
}
