import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../models/travel.dart';
import '../widgets/common.dart';

/// Car hire from Garime and short stays from Mahali Stays. Booking happens on their sites.
class TravelScreen extends StatelessWidget {
  const TravelScreen({super.key, this.initialTab = 0});

  /// 0: car hire, 1: stays.
  final int initialTab;

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        initialIndex: initialTab,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Travel'),
            bottom: const TabBar(tabs: [
              Tab(icon: Icon(Icons.directions_car_outlined), text: 'Car hire'),
              Tab(icon: Icon(Icons.hotel_outlined), text: 'Stays'),
            ]),
          ),
          body: const TabBarView(children: [CarHireTab(), StaysTab()]),
        ),
      );
}

/// A filter shown as a chip that opens a list of choices.
class FilterChipMenu extends StatelessWidget {
  const FilterChipMenu({super.key, required this.label, required this.choices, required this.value, required this.onChanged});

  final String label;
  final List<Choice> choices;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final picked = choices.where((c) => c.value == value).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(picked?.label ?? label),
        selected: picked != null,
        onSelected: (_) async {
          final result = await showModalBottomSheet<(String?,)>(
            context: context,
            showDragHandle: true,
            builder: (context) => SafeArea(
              child: ListView(shrinkWrap: true, children: [
                ListTile(title: Text(label, style: Theme.of(context).textTheme.titleMedium)),
                ListTile(
                  leading: Icon(value == null ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                  title: const Text('Any'),
                  onTap: () => Navigator.pop(context, (null,)),
                ),
                for (final c in choices)
                  ListTile(
                    leading: Icon(value == c.value ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                    title: Text(c.label),
                    onTap: () => Navigator.pop(context, (c.value,)),
                  ),
              ]),
            ),
          );
          if (result != null && result.$1 != value) onChanged(result.$1);
        },
      ),
    );
  }
}

/// Keeps a partner list's pages, filters and errors.
mixin _ListingsState<W extends StatefulWidget, T> on State<W> {
  late final ApiClient api = context.read<ApiClient>();
  Listings<T>? last;
  List<T> items = [];
  bool loading = false;
  String? error;
  int _request = 0;

  String get section;
  Future<Listings<T>> fetch(int page);

  Future<void> reload() => _load(1);

  Future<void> more() async {
    final l = last;
    if (loading || l == null || !l.hasMore) return;
    await _load(l.page + 1);
  }

  Future<void> _load(int page) async {
    final request = ++_request;
    setState(() {
      loading = true;
      if (page == 1) error = null;
    });
    try {
      final result = await fetch(page);
      if (!mounted || request != _request) return;
      setState(() {
        last = result;
        items = page == 1 ? result.items : [...items, ...result.items];
        if (!result.ok && items.isEmpty) error = 'The partner site is not answering right now. Try again in a minute.';
      });
    } on ApiException catch (e) {
      if (mounted && request == _request) setState(() => error = e.message);
    } finally {
      if (mounted && request == _request) setState(() => loading = false);
    }
  }

  void filtered(String name, String? value) {
    if (value != null) api.travelEvent(section, 'filter', detail: '$name=$value');
    reload();
  }

  Widget listBody({required List<Widget> filters, required Widget Function(T) card, required String emptyText}) {
    final header = SliverToBoxAdapter(
      child: SizedBox(
        height: 56,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(12, 10, 12, 4), children: filters),
      ),
    );
    return RefreshIndicator(
      onRefresh: reload,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 500) more();
          return false;
        },
        child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
          header,
          if (last != null && items.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Text('${last!.total} found', style: Theme.of(context).textTheme.bodySmall),
              ),
            ),
          if (items.isEmpty && loading)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
          else if (items.isEmpty)
            SliverFillRemaining(
              child: error != null
                  ? MessageView(icon: Icons.wifi_off, title: 'This list did not load', body: error, action: 'Try again', onAction: reload)
                  : MessageView(icon: Icons.search_off, title: 'Nothing matches', body: emptyText),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => card(items[i]),
              ),
            ),
          if (items.isNotEmpty && loading)
            const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ]),
      ),
    );
  }
}

class CarHireTab extends StatefulWidget {
  const CarHireTab({super.key});
  @override
  State<CarHireTab> createState() => _CarHireTabState();
}

class _CarHireTabState extends State<CarHireTab> with AutomaticKeepAliveClientMixin, _ListingsState<CarHireTab, Car> {
  String? _q, _county, _category, _driver, _sort;
  Timer? _debounce;

  @override
  bool get wantKeepAlive => true;
  @override
  String get section => 'car-hire';

  @override
  Future<Listings<Car>> fetch(int page) =>
      api.cars(q: _q, county: _county, category: _category, driver: _driver, sort: _sort, page: page);

  @override
  void initState() {
    super.initState();
    api.travelEvent(section, 'visit');
    reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  List<Choice> _options(String key) => last?.options[key] ?? const [];

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: TextField(
          decoration: const InputDecoration(hintText: 'Search cars, e.g. Prado', prefixIcon: Icon(Icons.search), border: OutlineInputBorder(), isDense: true),
          textInputAction: TextInputAction.search,
          onChanged: (text) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 500), () {
              _q = text.trim().isEmpty ? null : text.trim();
              reload().then((_) {
                if (_q != null && _q!.length >= 2) api.travelEvent(section, 'search', detail: _q, results: last?.total);
              });
            });
          },
        ),
      ),
      Expanded(
        child: listBody(
          emptyText: 'Try another county or kind of car.',
          filters: [
            FilterChipMenu(label: 'County', choices: _options('counties'), value: _county, onChanged: (v) => setState(() { _county = v; filtered('county', v); })),
            FilterChipMenu(label: 'Kind of car', choices: _options('categories'), value: _category, onChanged: (v) => setState(() { _category = v; filtered('category', v); })),
            FilterChipMenu(label: 'Driver', choices: _options('drivers'), value: _driver, onChanged: (v) => setState(() { _driver = v; filtered('driver', v); })),
            FilterChipMenu(label: 'Sort', choices: _options('sorts'), value: _sort, onChanged: (v) => setState(() { _sort = v; filtered('sort', v); })),
          ],
          card: (car) => _CarCard(car: car, onBook: () {
            api.travelEvent(section, 'open', item: car.slug, label: car.title);
            openExternal(context, car.bookUrl);
          }),
        ),
      ),
    ]);
  }
}

class _CarCard extends StatelessWidget {
  const _CarCard({required this.car, required this.onBook});
  final Car car;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onBook,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(aspectRatio: 16 / 9, child: NetImage(car.photo, icon: Icons.directions_car_outlined)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(car.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              if (car.facts.isNotEmpty) Text(car.facts, style: theme.textTheme.bodySmall),
              if (car.place != null)
                Row(children: [
                  const Icon(Icons.place_outlined, size: 16),
                  const SizedBox(width: 4),
                  Expanded(child: Text(car.place!, style: theme.textTheme.bodySmall)),
                ]),
              const SizedBox(height: 8),
              Text('${car.dailyRate} a day', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              if (car.outOfTownRate != null)
                Text(
                  '${car.outOfTownRate} a day if it leaves ${car.hireCity ?? 'the hire town'}',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              const SizedBox(height: 10),
              Row(children: [
                if (car.operator != null)
                  Expanded(
                    child: Row(children: [
                      if (car.operatorVerified) const Icon(Icons.verified, size: 16, color: Colors.blue),
                      if (car.operatorVerified) const SizedBox(width: 4),
                      Flexible(child: Text(car.operator!, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall)),
                    ]),
                  )
                else
                  const Spacer(),
                FilledButton.tonalIcon(onPressed: onBook, icon: const Icon(Icons.open_in_new, size: 18), label: const Text('Book on Garime')),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class StaysTab extends StatefulWidget {
  const StaysTab({super.key});
  @override
  State<StaysTab> createState() => _StaysTabState();
}

class _StaysTabState extends State<StaysTab> with AutomaticKeepAliveClientMixin, _ListingsState<StaysTab, Stay> {
  String? _city, _type, _sort;
  int? _guests;

  @override
  bool get wantKeepAlive => true;
  @override
  String get section => 'stays';

  @override
  Future<Listings<Stay>> fetch(int page) => api.stays(city: _city, guests: _guests, type: _type, sort: _sort, page: page);

  @override
  void initState() {
    super.initState();
    api.travelEvent(section, 'visit');
    reload();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cities = [for (final d in last?.destinations ?? const <Destination>[]) Choice(d.name, '${d.name} (${d.count})')];
    final guests = [for (var i = 1; i <= 10; i++) Choice('$i', i == 1 ? '1 guest' : '$i guests')];
    return listBody(
      emptyText: 'Try another town or fewer guests.',
      filters: [
        FilterChipMenu(label: 'Where', choices: cities, value: _city, onChanged: (v) => setState(() { _city = v; filtered('city', v); })),
        FilterChipMenu(
          label: 'Guests',
          choices: guests,
          value: _guests?.toString(),
          onChanged: (v) => setState(() { _guests = v == null ? null : int.parse(v); filtered('guests', v); }),
        ),
        FilterChipMenu(label: 'Kind of place', choices: last?.options['types'] ?? const [], value: _type, onChanged: (v) => setState(() { _type = v; filtered('type', v); })),
        FilterChipMenu(label: 'Sort', choices: last?.options['sorts'] ?? const [], value: _sort, onChanged: (v) => setState(() { _sort = v; filtered('sort', v); })),
      ],
      card: (stay) => _StayCard(stay: stay, onBook: () {
        api.travelEvent(section, 'open', item: stay.slug, label: stay.title);
        openExternal(context, stay.bookUrl);
      }),
    );
  }
}

class _StayCard extends StatelessWidget {
  const _StayCard({required this.stay, required this.onBook});
  final Stay stay;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onBook,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(aspectRatio: 16 / 9, child: NetImage(stay.photo, icon: Icons.hotel_outlined)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(stay.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                if (stay.rating != null) ...[
                  const Icon(Icons.star, size: 18, color: Colors.amber),
                  Text(' ${stay.rating!.toStringAsFixed(1)} (${stay.ratingCount})', style: theme.textTheme.bodySmall),
                ],
              ]),
              if (stay.place.isNotEmpty) Text(stay.place, style: theme.textTheme.bodySmall),
              if (stay.facts.isNotEmpty) Text(stay.facts, style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text('${stay.nightly} a night', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
                FilledButton.tonalIcon(onPressed: onBook, icon: const Icon(Icons.open_in_new, size: 18), label: const Text('Book on Mahali')),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
