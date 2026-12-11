import 'package:flutter/material.dart';

import '../helpers/google_places_api.dart';
import '../objects/itinerary-item.dart';
import '../objects/itinerary.dart';
import '../objects/google-place.dart';
import 'google_place_search_page.dart';

class EditItineraryPage extends StatefulWidget {
  const EditItineraryPage({
    super.key,
    required this.itinerary,
    this.placesApi,
  });

  final Itinerary itinerary;
  final GooglePlacesApi? placesApi;

  @override
  State<EditItineraryPage> createState() => _EditItineraryPageState();
}

class _EditItineraryPageState extends State<EditItineraryPage> {
  late final _days = widget.itinerary.itemsByDay;
  late final GooglePlacesApi _placesApi;
  late final bool _ownsPlacesApi;
  final Map<String, Future<GooglePlace>> _placeDetails = {};

  @override
  void initState() {
    super.initState();
    _ownsPlacesApi = widget.placesApi == null;
    _placesApi = widget.placesApi ?? GooglePlacesApi();
  }

  @override
  void dispose() {
    if (_ownsPlacesApi) _placesApi.close();
    super.dispose();
  }

  Future<String?> _askForName({
    required String prompt,
    required String action,
    String initialName = '',
  }) {
    final formKey = GlobalKey<FormState>();
    var title = initialName;
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(prompt),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: initialName,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Activity name'),
            onChanged: (value) => title = value,
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Enter an activity name.' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, title.trim());
              }
            },
            child: Text(action),
          ),
        ],
      ),
    );
  }

  Future<DateTime?> _pickDay(DateTime initialDate) => showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: widget.itinerary.startDate,
        lastDate: widget.itinerary.endDate,
        helpText: 'Choose a trip day',
      );

  Future<void> _addActivity() async {
    final trip = widget.itinerary;
    final day = DateUtils.isSameDay(trip.startDate, trip.endDate)
        ? DateUtils.dateOnly(trip.startDate)
        : await _pickDay(trip.startDate);
    if (!mounted || day == null) return;
    final title = await _askForName(prompt: 'Add activity', action: 'Add');
    if (!mounted || title == null) return;
    setState(() {
      _days
          .putIfAbsent(day, () => [])
          .add(ItineraryItem(date: day, title: title));
    });
  }

  Future<void> _addPlace() async {
    final trip = widget.itinerary;
    final place = await Navigator.of(context).push<GooglePlace>(
      MaterialPageRoute(
        builder: (_) => GooglePlaceSearchPage(
          destination: trip.destination,
          placesApi: _placesApi,
        ),
      ),
    );
    if (!mounted || place == null) return;
    final day = DateUtils.isSameDay(trip.startDate, trip.endDate)
        ? DateUtils.dateOnly(trip.startDate)
        : await _pickDay(trip.startDate);
    if (!mounted || day == null) return;

    setState(() {
      _placeDetails[place.placeId] = Future.value(place);
      _days.putIfAbsent(day, () => []).add(
            ItineraryItem(
              date: day,
              title: 'Google Maps place',
              googlePlaceId: place.placeId,
            ),
          );
    });
  }

  Future<GooglePlace> _getPlaceDetails(String placeId) =>
      _placeDetails.putIfAbsent(
        placeId,
        () => _placesApi.getPlaceDetails(placeId),
      );

  Future<void> _renameActivity(DateTime day, int index) async {
    final item = _days[day]![index];
    final updatedTitle = await _askForName(
      prompt: 'Rename activity',
      action: 'Rename',
      initialName: item.title,
    );
    if (!mounted || updatedTitle == null) return;
    setState(() {
      _days[day]![index] = ItineraryItem(date: item.date, title: updatedTitle);
    });
  }

  void _removeActivity(DateTime day, int index) {
    final items = _days[day]!;
    items.removeAt(index);
    if (items.isEmpty) _days.remove(day);
  }

  Future<void> _moveActivity(DateTime day, int index) async {
    final nextDay = await _pickDay(day);
    if (!mounted || nextDay == null || nextDay == day) return;
    _placeActivity(
      (day: day, item: _days[day]![index]),
      nextDay,
      _days[nextDay]?.length ?? 0,
    );
  }

  void _placeActivity(_ActivityDrag source, DateTime day, int insertionIndex) {
    final oldIndex = _days[source.day]?.indexOf(source.item) ?? -1;
    if (oldIndex < 0) return;
    final sameDay = source.day == day;
    final targetIndex = sameDay && oldIndex < insertionIndex
        ? insertionIndex - 1
        : insertionIndex;
    if (sameDay && oldIndex == targetIndex) return;
    setState(() {
      _removeActivity(source.day, oldIndex);
      final item = sameDay
          ? source.item
          : ItineraryItem(
              date: day,
              title: source.item.title,
              googlePlaceId: source.item.googlePlaceId,
            );
      _days.putIfAbsent(day, () => []).insert(targetIndex, item);
    });
  }

  void _reorderActivity(DateTime day, int index, int offset) {
    final items = _days[day]!;
    setState(() => items.insert(index + offset, items.removeAt(index)));
  }

  void _save() {
    final trip = widget.itinerary;
    Navigator.pop(
      context,
      Itinerary(
        destination: trip.destination,
        startDate: trip.startDate,
        endDate: trip.endDate,
        budget: trip.budget,
        items: _days.values.expand((items) => items),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tripStart = widget.itinerary.startDate;
    final tripEnd = widget.itinerary.endDate;
    final dayCount = DateTime.utc(tripEnd.year, tripEnd.month, tripEnd.day)
            .difference(
                DateTime.utc(tripStart.year, tripStart.month, tripStart.day))
            .inDays +
        1;
    final trip = widget.itinerary;
    final canMoveBetweenDays =
        !DateUtils.isSameDay(trip.startDate, trip.endDate);
    return Scaffold(
      appBar: AppBar(title: const Text('Edit itinerary')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trip.destination,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton.icon(
                                onPressed: _addActivity,
                                icon: const Icon(Icons.add),
                                label: const Text('Add activity'),
                              ),
                              TextButton.icon(
                                onPressed: _addPlace,
                                icon: const Icon(Icons.location_searching),
                                label: const Text('Find a place'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SliverList.builder(
                      itemCount: dayCount,
                      itemBuilder: (context, index) {
                        final day =
                            DateUtils.addDaysToDate(trip.startDate, index);
                        return _buildDay(context, day, canMoveBetweenDays);
                      },
                    ),
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _save,
                            child: const Text('Save changes'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDay(
      BuildContext context, DateTime day, bool canMoveBetweenDays) {
    final items = _days[day] ?? const <ItineraryItem>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ActivityDropTarget(
          onDrop: (source, _) => _placeActivity(source, day, items.length),
          child: Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(
              MaterialLocalizations.of(context).formatFullDate(day),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
        ),
        if (items.isEmpty)
          _ActivityDropTarget(
            onDrop: (source, _) => _placeActivity(source, day, 0),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('No activities'),
            ),
          ),
        for (final (index, item) in items.indexed)
          _ActivityDropTarget(
            key: ObjectKey(item),
            splitRow: true,
            onDrop: (source, after) =>
                _placeActivity(source, day, index + (after ? 1 : 0)),
            child: _buildActivityTile(
              context,
              day,
              index,
              item,
              canMoveBetweenDays,
            ),
          ),
      ],
    );
  }

  Widget _buildActivityTile(
    BuildContext context,
    DateTime day,
    int index,
    ItineraryItem item,
    bool canMoveBetweenDays,
  ) {
    final placeId = item.googlePlaceId;
    if (placeId == null) {
      return _buildActivityTileContent(
        context,
        day,
        index,
        item,
        canMoveBetweenDays,
        title: item.title,
      );
    }

    return FutureBuilder<GooglePlace>(
      future: _getPlaceDetails(placeId),
      builder: (context, snapshot) {
        final title = snapshot.data?.name ??
          (snapshot.hasError
              ? 'Place details unavailable'
              : 'Loading place details…');
        final subtitle = snapshot.hasError
          ? '${snapshot.error}\nGoogle Maps'
          : snapshot.data == null
              ? null
              : '${snapshot.data!.address}\nGoogle Maps';
        return _buildActivityTileContent(
          context,
          day,
          index,
          item,
          canMoveBetweenDays,
          title: title,
          subtitle: subtitle,
        );
      },
    );
  }

  Widget _buildActivityTileContent(
    BuildContext context,
    DateTime day,
    int index,
    ItineraryItem item,
    bool canMoveBetweenDays, {
    required String title,
    String? subtitle,
  }) {
    final items = _days[day]!;
    return ListTile(
      leading: canMoveBetweenDays || items.length > 1
          ? Draggable<_ActivityDrag>(
            data: (day: day, item: item),
            maxSimultaneousDrags: 1,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: _dragLabel(context, title),
            child: Semantics(
              label: 'Drag $title',
              child: const MouseRegion(
                cursor: SystemMouseCursors.grab,
                child: Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(Icons.drag_handle),
                ),
              ),
            ),
          )
          : null,
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (item.googlePlaceId == null)
          IconButton(
            tooltip: 'Rename $title',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _renameActivity(day, index),
          ),
          IconButton(
          tooltip: 'Remove $title',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => setState(() => _removeActivity(day, index)),
          ),
          PopupMenuButton<_ActivityMove>(
          tooltip: 'Move $title',
          enabled: canMoveBetweenDays || items.length > 1,
          onSelected: (move) {
            switch (move) {
              case _ActivityMove.up:
                _reorderActivity(day, index, -1);
              case _ActivityMove.down:
                _reorderActivity(day, index, 1);
              case _ActivityMove.anotherDay:
                _moveActivity(day, index);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: _ActivityMove.up,
              enabled: index > 0,
              child: const Text('Move up'),
            ),
            PopupMenuItem(
              value: _ActivityMove.down,
              enabled: index < items.length - 1,
              child: const Text('Move down'),
            ),
            if (canMoveBetweenDays)
              const PopupMenuItem(
                value: _ActivityMove.anotherDay,
                child: Text('Move to another day'),
              ),
          ],
          ),
        ],
      ),
    );
  }
}

Widget _dragLabel(BuildContext context, String title) {
  final theme = Theme.of(context);
  return Transform.translate(
    offset: const Offset(12, 10),
    child: Material(
      key: const ValueKey('activity-drag-label'),
      color: theme.colorScheme.primaryContainer,
      elevation: 3,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
      ),
    ),
  );
}

enum _ActivityMove { up, down, anotherDay }

typedef _ActivityDrag = ({DateTime day, ItineraryItem item});

class _ActivityDropTarget extends StatefulWidget {
  const _ActivityDropTarget({
    super.key,
    this.splitRow = false,
    required this.onDrop,
    required this.child,
  });

  final bool splitRow;
  final void Function(_ActivityDrag source, bool after) onDrop;
  final Widget child;

  @override
  State<_ActivityDropTarget> createState() => _ActivityDropTargetState();
}

class _ActivityDropTargetState extends State<_ActivityDropTarget> {
  bool _after = false;

  bool _isAfter(Offset position) {
    if (!widget.splitRow) return true;
    final box = context.findRenderObject()! as RenderBox;
    return box.globalToLocal(position).dy >= box.size.height / 2;
  }

  @override
  Widget build(BuildContext context) {
    final marker =
        BorderSide(color: Theme.of(context).colorScheme.primary, width: 2);
    return DragTarget<_ActivityDrag>(
      onWillAcceptWithDetails: (_) => true,
      onMove: (details) {
        final after = _isAfter(details.offset);
        if (after != _after) setState(() => _after = after);
      },
      onAcceptWithDetails: (details) =>
          widget.onDrop(details.data, _isAfter(details.offset)),
      builder: (context, candidates, rejected) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: candidates.isEmpty
              ? null
              : _after
                  ? Border(bottom: marker)
                  : Border(top: marker),
        ),
        child: widget.child,
      ),
    );
  }
}
