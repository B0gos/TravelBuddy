import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/helpers/google_places_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('search sends the query and trip destination to the backend', () async {
    final client = MockClient((request) async {
      expect(request.url, Uri.parse('https://api.example/api/places/search'));
      expect(jsonDecode(request.body), {
        'query': 'pizza places',
        'destination': 'Seattle',
      });
      return http.Response(
        jsonEncode({
          'places': [
            {
              'placeId': 'ChIJexample',
              'name': 'Example Pizzeria',
              'address': '1 Main Street, Seattle',
            },
          ],
        }),
        200,
      );
    });
    final api = GooglePlacesApi(
      client: client,
      baseUri: Uri.parse('https://api.example'),
    );

    final places = await api.searchPlaces(
      query: 'pizza places',
      destination: 'Seattle',
    );

    expect(places.single.placeId, 'ChIJexample');
    expect(places.single.name, 'Example Pizzeria');
    expect(places.single.address, '1 Main Street, Seattle');
    api.close();
  });

  test('surfaces backend errors to the caller', () async {
    final api = GooglePlacesApi(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'error': 'Place search is not configured.'}),
          503,
        ),
      ),
      baseUri: Uri.parse('https://api.example'),
    );

    await expectLater(
      api.searchPlaces(query: 'pizza', destination: 'Seattle'),
      throwsA(
        isA<PlacesApiException>().having(
          (error) => error.message,
          'message',
          'Place search is not configured.',
        ),
      ),
    );
    api.close();
  });
}
