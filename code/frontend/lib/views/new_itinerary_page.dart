import 'package:flutter/material.dart';

import '../objects/itinerary.dart';
import '../objects/itinerary-item.dart';
import 'edit_itinerary_page.dart';

class NewItineraryPage extends StatefulWidget {
  const NewItineraryPage({super.key});

  @override
  State<NewItineraryPage> createState() => _NewItineraryPageState();
}

class _NewItineraryPageState extends State<NewItineraryPage> {
  final _formKey = GlobalKey<FormState>();
  final _destination = TextEditingController();
  final _budget = TextEditingController();
  Itinerary? _preview;

  @override
  void dispose() {
    _destination.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _pickDates(FormFieldState<DateTimeRange> field) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 2, 12, 31),
      initialDateRange: field.value,
    );
    if (field.mounted && picked != null) {
      field.didChange(picked);
    }
  }

  void _showPreview() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();
    FocusScope.of(context).unfocus();
  }

  Future<void> _editPreview(Itinerary preview) async {
    final edited = await Navigator.of(context).push<Itinerary>(
      MaterialPageRoute(builder: (_) => EditItineraryPage(itinerary: preview)),
    );
    if (!mounted || edited == null) return;
    setState(() => _preview = edited);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final preview = _preview;

    return Scaffold(
      appBar: AppBar(title: const Text('New itinerary')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            children: [
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _destination,
                      decoration: const InputDecoration(
                        labelText: 'Destination',
                        hintText: 'e.g. Seattle',
                        border: OutlineInputBorder(),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) =>
                          value!.trim().isEmpty ? 'Enter a destination.' : null,
                    ),
                    const SizedBox(height: 16),
                    FormField<DateTimeRange>(
                      validator: (value) =>
                          value == null ? 'Select your travel dates.' : null,
                      onSaved: (value) {
                        setState(() {
                          final dates = value!;
                          _preview = Itinerary(
                            destination: _destination.text.trim(),
                            startDate: dates.start,
                            endDate: dates.end,
                            items: _sampleActivities(dates),
                            budget: double.parse(_budget.text.trim()),
                          );
                        });
                      },
                      builder: (field) {
                        final dates = field.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _pickDates(field),
                              icon: const Icon(Icons.calendar_today_outlined),
                              label: Text(
                                dates == null
                                    ? 'Select travel dates'
                                    : '${localizations.formatMediumDate(dates.start)} – '
                                        '${localizations.formatMediumDate(dates.end)}',
                              ),
                            ),
                            if (field.errorText != null)
                              Text(
                                field.errorText!,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _budget,
                      decoration: const InputDecoration(
                        labelText: 'Trip budget (USD)',
                        prefixText: '\$',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        final amount = value!.trim();
                        final budget = double.tryParse(amount);
                        if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(amount) ||
                            budget == null ||
                            !budget.isFinite) {
                          return 'Enter a budget, for example 500 or 500.50.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _showPreview,
                      child: const Text('Preview sample itinerary'),
                    ),
                  ],
                ),
              ),
              if (preview != null) ...[
                const SizedBox(height: 32),
                Text(
                  'Sample itinerary for ${preview.destination}',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text('Trip budget: \$${preview.budget.toStringAsFixed(2)}'),
                if (preview.items.isEmpty)
                  const Text('No activities in this itinerary.'),
                const SizedBox(height: 8),
                for (final day in preview.itemsByDay.entries)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            localizations.formatFullDate(day.key),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          for (final activity in day.value)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(activity.title),
                            ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => _editPreview(preview),
                  child: const Text('Edit itinerary'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

List<ItineraryItem> _sampleActivities(DateTimeRange dates) {
  final secondDay = DateUtils.addDaysToDate(dates.start, 1);
  return [
    ItineraryItem(date: dates.start, title: 'Explore downtown'),
    ItineraryItem(date: dates.start, title: 'Try a local restaurant'),
    if (dates.end.isAfter(dates.start)) ...[
      ItineraryItem(date: secondDay, title: 'Visit a museum'),
      ItineraryItem(date: secondDay, title: 'Walk through a neighborhood park'),
    ],
  ];
}
