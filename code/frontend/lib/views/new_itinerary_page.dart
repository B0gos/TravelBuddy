import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../helpers/export.dart';
import '../helpers/itinerary_files.dart'
    if (dart.library.js_interop) '../helpers/itinerary_files_web.dart'
    as files;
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
  final _dateFieldKey = GlobalKey<FormFieldState<DateTimeRange>>();
  final _destination = TextEditingController();
  final _budget = TextEditingController();
  Itinerary? _preview;
  bool _showingImportedTrip = false;
  bool _isImporting = false;

  @override
  void dispose() {
    _destination.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _pickDates(FormFieldState<DateTimeRange> field) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final initial = field.value;
    final lastDate = DateTime(today.year + 2, 12, 31);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: initial != null && initial.start.isBefore(today)
          ? initial.start
          : today,
      lastDate: initial != null && initial.end.isAfter(lastDate)
          ? initial.end
          : lastDate,
      initialDateRange: initial,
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

  Future<void> _importItinerary() async {
    if (_isImporting) return;
    setState(() => _isImporting = true);
    try {
      final source = await files.readItineraryFile();
      if (!mounted || source == null) return;
      final trip = decodeItinerary(source);
      _destination.text = trip.destination;
      _budget.text = trip.budget.toStringAsFixed(2);
      _dateFieldKey.currentState?.didChange(
        DateTimeRange(start: trip.startDate, end: trip.endDate),
      );
      setState(() {
        _preview = trip;
        _showingImportedTrip = true;
      });
      FocusScope.of(context).unfocus();
    } on FormatException catch (error) {
      _showFileError(error.message);
    } catch (_) {
      _showFileError('Could not read the itinerary file.');
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  void _exportItinerary(Itinerary itinerary) {
    try {
      files.downloadItineraryFile(encodeItinerary(itinerary));
    } catch (_) {
      _showFileError('Could not download the itinerary file.');
    }
  }

  void _showFileError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Widget _itineraryActions(Itinerary itinerary) {
    const style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, 48)),
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    );
    final edit = FilledButton.tonalIcon(
      onPressed: () => _editPreview(itinerary),
      style: style,
      icon: const Icon(Icons.edit_outlined, size: 18),
      label: const Text('Edit itinerary'),
    );
    final save = FilledButton.icon(
      onPressed: () => Navigator.of(context).pop(itinerary),
      style: style,
      icon: const Icon(Icons.check),
      label: const Text('Save itinerary'),
    );
    if (!kIsWeb) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [edit, const SizedBox(height: 12), save],
      );
    }

    final export = OutlinedButton.icon(
      onPressed: () => _exportItinerary(itinerary),
      style: style,
      icon: const Icon(Icons.download_outlined, size: 18),
      label: const Text('Export itinerary'),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final tripActions = constraints.maxWidth < 340 * scale
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [edit, const SizedBox(height: 12), export],
              )
            : Row(
                children: [
                  Expanded(child: edit),
                  const SizedBox(width: 12),
                  Expanded(child: export),
                ],
              );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [tripActions, const SizedBox(height: 12), save],
        );
      },
    );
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
              if (kIsWeb)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _isImporting ? null : _importItinerary,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Import itinerary'),
                  ),
                ),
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
                      key: _dateFieldKey,
                      validator: (value) =>
                          value == null ? 'Select your travel dates.' : null,
                      onSaved: (value) {
                        setState(() {
                          _showingImportedTrip = false;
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
                  _showingImportedTrip
                      ? 'Itinerary for ${preview.destination}'
                      : 'Sample itinerary for ${preview.destination}',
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
                const SizedBox(height: 20),
                _itineraryActions(preview),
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
