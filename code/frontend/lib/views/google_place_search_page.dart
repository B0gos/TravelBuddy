import 'package:flutter/material.dart';

import '../helpers/google_places_api.dart';
import '../objects/google-place.dart';

class GooglePlaceSearchPage extends StatefulWidget {
  const GooglePlaceSearchPage({
    super.key,
    required this.destination,
    this.placesApi,
  });

  final String destination;
  final GooglePlacesApi? placesApi;

  @override
  State<GooglePlaceSearchPage> createState() => _GooglePlaceSearchPageState();
}

class _GooglePlaceSearchPageState extends State<GooglePlaceSearchPage> {
  final _query = TextEditingController();
  late final GooglePlacesApi _placesApi;
  late final bool _ownsPlacesApi;
  List<GooglePlace> _places = [];
  String? _error;
  bool _isSearching = false;
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _ownsPlacesApi = widget.placesApi == null;
    _placesApi = widget.placesApi ?? GooglePlacesApi();
  }

  @override
  void dispose() {
    _query.dispose();
    if (_ownsPlacesApi) _placesApi.close();
    super.dispose();
  }

  Future<void> _search() async {
    if (_isSearching) return;
    final query = _query.text.trim();
    if (query.isEmpty) {
      setState(() => _error = 'Enter a place or place type to search.');
      return;
    }

    setState(() {
      _isSearching = true;
      _hasSearched = true;
      _error = null;
      _places = [];
    });
    try {
      final places = await _placesApi.searchPlaces(
        query: query,
        destination: widget.destination,
      );
      if (!mounted) return;
      setState(() => _places = places);
    } on PlacesApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Find a place')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _query,
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: 'Place or category',
                          hintText: 'e.g. pizza places',
                          helperText: 'Searching near ${widget.destination}',
                          border: const OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => _search(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Search places',
                      onPressed: _isSearching ? null : _search,
                      icon: const Icon(Icons.search),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isSearching
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: theme.colorScheme.error),
                              ),
                            ),
                          )
                        : !_hasSearched
                            ? const Center(
                                child: Text(
                                  'Search for a place name or a category.',
                                ),
                              )
                            : _places.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No places found. Try another search.',
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    itemCount: _places.length,
                                    itemBuilder: (context, index) {
                                      final place = _places[index];
                                      return Card(
                                        child: ListTile(
                                          leading: const Icon(
                                            Icons.location_on_outlined,
                                          ),
                                          title: Text(place.name),
                                          subtitle: Text(place.address),
                                          trailing: const Icon(
                                            Icons.add_circle_outline,
                                          ),
                                          onTap: () =>
                                              Navigator.pop(context, place),
                                        ),
                                      );
                                    },
                                  ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Text(
                  'Place results provided by Google Maps',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
