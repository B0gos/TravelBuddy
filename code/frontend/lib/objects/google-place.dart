class GooglePlace {
  const GooglePlace({
    required this.placeId,
    required this.name,
    required this.address,
  });

  final String placeId;
  final String name;
  final String address;

  factory GooglePlace.fromJson(Map<String, dynamic> json) {
    final placeId = json['placeId'];
    final name = json['name'];
    final address = json['address'];
    if (placeId is! String ||
        placeId.isEmpty ||
        name is! String ||
        name.isEmpty ||
        address is! String) {
      throw const FormatException('Google Places returned an invalid place.');
    }
    return GooglePlace(placeId: placeId, name: name, address: address);
  }
}
