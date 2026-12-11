import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../objects/google-place.dart';

class GooglePlacesApi {
  GooglePlacesApi({http.Client? client, Uri? baseUri})
      : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _baseUri = baseUri ??
            Uri.parse(
              const String.fromEnvironment(
                'API_BASE_URL',
                defaultValue: 'http://localhost:3000',
              ),
            );

  final http.Client _client;
  final bool _ownsClient;
  final Uri _baseUri;

  Future<List<GooglePlace>> searchPlaces({
    required String query,
    required String destination,
  }) async {
    final response = await _post('/api/places/search', {
      'query': query,
      'destination': destination,
    });
    final places = response['places'];
    if (places is! List) {
      throw const PlacesApiException('The place search returned invalid data.');
    }
    return places.map((place) {
      if (place is! Map<String, dynamic>) {
        throw const PlacesApiException(
          'The place search returned invalid data.',
        );
      }
      return _parsePlace(place);
    }).toList(growable: false);
  }

  Future<GooglePlace> getPlaceDetails(String placeId) async {
    final response = await _post('/api/places/details', {
      'placeId': placeId,
    });
    final place = response['place'];
    if (place is! Map<String, dynamic>) {
      throw const PlacesApiException(
        'Google Places returned invalid place details.',
      );
    }
    return _parsePlace(place);
  }

  GooglePlace _parsePlace(Map<String, dynamic> place) {
    try {
      return GooglePlace.fromJson(place);
    } on FormatException catch (error) {
      throw PlacesApiException(error.message.toString());
    }
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, String> body,
  ) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            _baseUri.resolve(path),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
    } on http.ClientException {
      throw const PlacesApiException(
        'Could not reach the TravelBuddy API. Make sure the backend is running.',
      );
    } on TimeoutException {
      throw const PlacesApiException(
        'The place request timed out. Please try again.',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const PlacesApiException(
          'The TravelBuddy API returned invalid data.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const PlacesApiException(
          'The TravelBuddy API returned invalid data.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded['error'];
      throw PlacesApiException(
        message is String ? message : 'The place request failed.',
      );
    }
    return decoded;
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}

class PlacesApiException implements Exception {
  const PlacesApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
