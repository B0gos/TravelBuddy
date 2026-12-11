import 'package:flutter/material.dart';

import '../objects/itinerary.dart';
import 'edit_itinerary_page.dart';
import 'new_itinerary_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<Itinerary> _itineraries = [];

  Future<void> _createItinerary() async {
    final itinerary = await Navigator.of(context).push<Itinerary>(
      MaterialPageRoute(builder: (_) => const NewItineraryPage()),
    );
    if (!mounted || itinerary == null) return;
    setState(() => _itineraries.add(itinerary));
  }

  Future<void> _editItinerary(int index) async {
    final itinerary = await Navigator.of(context).push<Itinerary>(
      MaterialPageRoute(
        builder: (_) => EditItineraryPage(itinerary: _itineraries[index]),
      ),
    );
    if (!mounted || itinerary == null) return;
    setState(() => _itineraries[index] = itinerary);
  }

  Future<void> _deleteItinerary(Itinerary itinerary) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete itinerary?'),
        content: Text(
          'Delete the itinerary for ${itinerary.destination}? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _itineraries.remove(itinerary));
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('TravelBuddy')),
      body: _itineraries.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.luggage_outlined, size: 48),
                    SizedBox(height: 16),
                    Text(
                      'No itineraries yet',
                      style: TextStyle(fontSize: 20),
                    ),
                    SizedBox(height: 8),
                    Text('Create an itinerary to start planning your trip.'),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _itineraries.length,
              itemBuilder: (context, index) {
                final itinerary = _itineraries[index];
                final startDate =
                    localizations.formatMediumDate(itinerary.startDate);
                final endDate =
                    localizations.formatMediumDate(itinerary.endDate);
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    title: Text(itinerary.destination),
                    subtitle: Text(
                      '$startDate – $endDate\n'
                      'Budget: \$${itinerary.budget.toStringAsFixed(2)}',
                    ),
                    isThreeLine: true,
                    trailing: TextButton.icon(
                      onPressed: () => _deleteItinerary(itinerary),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    onTap: () => _editItinerary(index),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createItinerary,
        icon: const Icon(Icons.add),
        label: const Text('New itinerary'),
      ),
    );
  }
}
