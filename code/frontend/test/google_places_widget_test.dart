import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/helpers/google_places_api.dart';
import 'package:frontend/objects/itinerary.dart';
import 'package:frontend/views/edit_itinerary_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('a selected Google place is added to the itinerary', (
    tester,
  ) async {
    final api = GooglePlacesApi(
      client: MockClient((request) async {
        expect(request.url.path, '/api/places/search');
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
      }),
      baseUri: Uri.parse('https://api.example'),
    );
    final itinerary = Itinerary(
      destination: 'Seattle',
      startDate: DateTime(2026, 12, 12),
      endDate: DateTime(2026, 12, 12),
      budget: 500,
      items: const [],
    );
    final harnessKey = GlobalKey<_ItineraryHarnessState>();
    await tester.pumpWidget(
      MaterialApp(
        home: _ItineraryHarness(
          key: harnessKey,
          itinerary: itinerary,
          placesApi: api,
        ),
      ),
    );

    await tester.tap(find.text('Open itinerary editor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find a place'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pizza places');
    await tester.tap(find.byTooltip('Search places'));
    await tester.pumpAndSettle();
    expect(find.text('Example Pizzeria'), findsOneWidget);
    expect(find.text('Place results provided by Google Maps'), findsOneWidget);

    await tester.tap(find.text('Example Pizzeria'));
    await tester.pumpAndSettle();
    expect(find.text('Example Pizzeria'), findsOneWidget);
    expect(find.text('1 Main Street, Seattle\nGoogle Maps'), findsOneWidget);

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    final savedItem = harnessKey.currentState!.savedItinerary!.items.single;
    expect(savedItem.googlePlaceId, 'ChIJexample');
    expect(savedItem.title, 'Google Maps place');
    api.close();
  });
}

class _ItineraryHarness extends StatefulWidget {
  const _ItineraryHarness({
    super.key,
    required this.itinerary,
    required this.placesApi,
  });

  final Itinerary itinerary;
  final GooglePlacesApi placesApi;

  @override
  State<_ItineraryHarness> createState() => _ItineraryHarnessState();
}

class _ItineraryHarnessState extends State<_ItineraryHarness> {
  Itinerary? savedItinerary;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              final saved = await Navigator.of(context).push<Itinerary>(
                MaterialPageRoute(
                  builder: (_) => EditItineraryPage(
                    itinerary: widget.itinerary,
                    placesApi: widget.placesApi,
                  ),
                ),
              );
              if (!mounted || saved == null) return;
              setState(() => savedItinerary = saved);
            },
            child: const Text('Open itinerary editor'),
          ),
        ),
      );
}
