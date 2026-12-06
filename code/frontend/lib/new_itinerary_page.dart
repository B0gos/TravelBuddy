import 'package:flutter/material.dart';

class NewItineraryPage extends StatefulWidget {
  const NewItineraryPage({super.key});

  @override
  State<NewItineraryPage> createState() => _NewItineraryPageState();
}

class _NewItineraryPageState extends State<NewItineraryPage> {
  final _formKey = GlobalKey<FormState>();
  final _destination = TextEditingController();
  final _budget = TextEditingController();
  _ItineraryPreview? _preview;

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
                          _preview = _ItineraryPreview(
                            destination: _destination.text.trim(),
                            dates: value!,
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
                const Text('Sample activities for the first two days.'),
                const SizedBox(height: 8),
                for (final (date, activities) in preview.days)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            localizations.formatFullDate(date),
                            style: theme.textTheme.titleMedium,
                          ),
                          for (final activity in activities)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(activity),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ItineraryPreview {
  const _ItineraryPreview({
    required this.destination,
    required this.dates,
    required this.budget,
  });

  final String destination;
  final DateTimeRange dates;
  final double budget;

  
  // hard coded for now
  List<(DateTime, List<String>)> get days => [
    (dates.start, const ['Explore downtown', 'Try a local restaurant']),
    if (dates.end.isAfter(dates.start))
      (
        DateUtils.addDaysToDate(dates.start, 1),
        const ['Visit a museum', 'Walk through a neighborhood park'],
      ),
  ];
}
