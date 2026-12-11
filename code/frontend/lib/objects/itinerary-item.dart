/// One planned activity on a trip's local calendar.
class ItineraryItem {
  const ItineraryItem({
    required this.date,
    required this.title,
    this.googlePlaceId,
  });

  final DateTime date;
  final String title;
  final String? googlePlaceId;
}
