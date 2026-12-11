import 'dart:convert';

import '../objects/itinerary-item.dart';
import '../objects/itinerary.dart';

String encodeItinerary(Itinerary itinerary) {
  return const JsonEncoder.withIndent('  ').convert({
    'format': 'travelbuddy-itinerary',
    'version': 1,
    'destination': itinerary.destination,
    'startDate': _calendarDate(itinerary.startDate),
    'endDate': _calendarDate(itinerary.endDate),
    'budget': itinerary.budget,
    'activities': [
      for (final item in itinerary.items)
        {
          'date': _calendarDate(item.date),
          'title': item.googlePlaceId == null
              ? item.title
              : 'Google Maps place',
          if (item.googlePlaceId != null) 'googlePlaceId': item.googlePlaceId,
        },
    ],
  });
}

Itinerary decodeItinerary(String source) {
  final Object? data;
  try {
    data = jsonDecode(source);
  } on FormatException {
    throw const FormatException('This file is not valid JSON.');
  }
  if (data is! Map<String, dynamic> ||
      data['format'] != 'travelbuddy-itinerary') {
    throw const FormatException('Choose a TravelBuddy itinerary file.');
  }
  if (data['version'] != 1) {
    throw const FormatException('This itinerary file version is unsupported.');
  }

  final destination = data['destination'];
  final budget = data['budget'];
  final activities = data['activities'];
  final startDate = _readCalendarDate(data['startDate']);
  final endDate = _readCalendarDate(data['endDate']);
  if (destination is! String ||
      destination.trim().isEmpty ||
      budget is! num ||
      !budget.isFinite ||
      budget < 0 ||
      activities is! List ||
      endDate.isBefore(startDate)) {
    throw const FormatException('The itinerary has invalid trip details.');
  }

  final items = <ItineraryItem>[];
  for (final activity in activities) {
    if (activity is! Map<String, dynamic>) {
      throw const FormatException('The itinerary has an invalid activity.');
    }
    final title = activity['title'];
    final googlePlaceId = activity['googlePlaceId'];
    String? validGooglePlaceId;
    if (googlePlaceId != null) {
      if (googlePlaceId is! String || googlePlaceId.trim().isEmpty) {
        throw const FormatException('The itinerary has an invalid activity.');
      }
      validGooglePlaceId = googlePlaceId;
    }
    final date = _readCalendarDate(activity['date']);
    if (title is! String ||
        title.trim().isEmpty ||
        date.isBefore(startDate) ||
        date.isAfter(endDate)) {
      throw const FormatException('The itinerary has an invalid activity.');
    }
    items.add(
      ItineraryItem(
        date: date,
        title: title,
        googlePlaceId: validGooglePlaceId,
      ),
    );
  }

  return Itinerary(
    destination: destination,
    startDate: startDate,
    endDate: endDate,
    budget: budget.toDouble(),
    items: items,
  );
}

String _calendarDate(DateTime date) => date.toIso8601String().substring(0, 10);

DateTime _readCalendarDate(Object? value) {
  if (value is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    final date = DateTime.tryParse(value);
    if (date != null && _calendarDate(date) == value) return date;
  }
  throw const FormatException('The itinerary has an invalid date.');
}
