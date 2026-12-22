import 'money.dart';

/// A choice in a filter: what the API takes, and what people read.
class Choice {
  const Choice(this.value, this.label);
  final String value;
  final String label;

  static List<Choice> listFrom(Object? raw) => (raw as List? ?? const [])
      .map((e) {
        if (e is Map) return Choice(e['value'].toString(), (e['label'] ?? e['value']).toString());
        if (e is String) return Choice(e, e);
        return null;
      })
      .whereType<Choice>()
      .toList();
}

/// Booking links must be web addresses; anything else is not shown.
String _bookUrl(Object? raw) {
  final url = asText(raw);
  if (url == null || !url.startsWith('https://')) throw const FormatException('listing without a booking link');
  return url;
}

/// A car from Garime, booked on garime.co.ke.
class Car {
  Car({
    required this.slug,
    required this.title,
    required this.dailyRate,
    required this.bookUrl,
    this.category,
    this.year,
    this.transmission,
    this.seats,
    this.outOfTownRate,
    this.hireCity,
    this.driver,
    this.place,
    this.photo,
    this.operator,
    this.operatorVerified = false,
  });

  final String slug;
  final String title;
  final String dailyRate;
  final String bookUrl;
  final String? category;
  final int? year;
  final String? transmission;
  final int? seats;
  final String? outOfTownRate;
  final String? hireCity;
  final String? driver;
  final String? place;
  final String? photo;
  final String? operator;
  final bool operatorVerified;

  /// "2020 · Automatic · 5 seats"
  String get facts => [
        if (year != null) '$year',
        ?transmission,
        if (seats != null) '$seats seats',
        ?driver,
      ].join(' · ');

  factory Car.fromJson(Map<String, dynamic> json) => Car(
        slug: json['slug'].toString(),
        title: asText(json['title']) ?? 'Car',
        dailyRate: asText(json['daily_rate']) ?? (throw const FormatException('car without a price')),
        bookUrl: _bookUrl(json['book_url']),
        category: asText(json['category']),
        year: asInt(json['year']),
        transmission: asText(json['transmission']),
        seats: asInt(json['seats']),
        outOfTownRate: asText(json['out_of_town_rate']),
        hireCity: asText(json['hire_city']),
        driver: asText(json['driver']),
        place: asText(json['place']),
        photo: asText(json['photo']),
        operator: asText(json['operator']),
        operatorVerified: json['operator_verified'] == true,
      );
}

/// A place to stay from Mahali Stays, booked on mahali.co.ke.
class Stay {
  Stay({
    required this.slug,
    required this.title,
    required this.nightly,
    required this.bookUrl,
    this.type,
    this.city,
    this.area,
    this.guests,
    this.bedrooms,
    this.bathrooms,
    this.rating,
    this.ratingCount,
    this.photo,
  });

  final String slug;
  final String title;
  final String nightly;
  final String bookUrl;
  final String? type;
  final String? city;
  final String? area;
  final int? guests;
  final int? bedrooms;
  final int? bathrooms;
  final double? rating;
  final int? ratingCount;
  final String? photo;

  String get place => [?area, ?city].join(', ');

  String get facts => [
        ?type,
        if (guests != null) '$guests guests',
        if (bedrooms != null) '$bedrooms ${bedrooms == 1 ? 'bedroom' : 'bedrooms'}',
        if (bathrooms != null) '$bathrooms ${bathrooms == 1 ? 'bath' : 'baths'}',
      ].join(' · ');

  factory Stay.fromJson(Map<String, dynamic> json) {
    final rating = json['rating'] is Map ? json['rating'] as Map : null;
    return Stay(
      slug: json['slug'].toString(),
      title: asText(json['title']) ?? 'Place',
      nightly: asText(json['nightly']) ?? (throw const FormatException('place without a price')),
      bookUrl: _bookUrl(json['book_url']),
      type: asText(json['type']),
      city: asText(json['city']),
      area: asText(json['area']),
      guests: asInt(json['guests']),
      bedrooms: asInt(json['bedrooms']),
      bathrooms: asInt(json['bathrooms']),
      rating: asAmount(rating?['average']),
      ratingCount: asInt(rating?['count']),
      photo: asText(json['photo']),
    );
  }
}

class Destination {
  Destination(this.name, this.count, this.from);
  final String name;
  final int count;
  final String? from;
}

/// One page of partner listings with the filter choices the API offers.
class Listings<T> {
  Listings({
    required this.ok,
    required this.items,
    required this.total,
    required this.page,
    required this.pages,
    required this.options,
    this.destinations = const [],
    this.browseUrl,
  });

  /// False when the partner site did not answer; the list is then empty.
  final bool ok;
  final List<T> items;
  final int total;
  final int page;
  final int pages;
  final Map<String, List<Choice>> options;
  final List<Destination> destinations;
  final String? browseUrl;

  bool get hasMore => page < pages;

  static Listings<T> fromJson<T>(Map<String, dynamic> json, T? Function(Map<String, dynamic>) item) {
    final raw = json['options'] is Map ? json['options'] as Map : const {};
    final options = <String, List<Choice>>{};
    raw.forEach((key, value) {
      if (key != 'destinations') options[key.toString()] = Choice.listFrom(value);
    });
    final destinations = (raw['destinations'] as List? ?? const [])
        .whereType<Map>()
        .map((d) => Destination(d['name'].toString(), asInt(d['count']) ?? 0, asText(d['from'])))
        .toList();
    return Listings<T>(
      ok: json['ok'] != false,
      items: (json['items'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((e) {
            try {
              return item(e);
            } catch (_) {
              return null; // one odd listing should not hide the rest
            }
          })
          .whereType<T>()
          .toList(),
      total: asInt(json['total']) ?? 0,
      page: asInt(json['page']) ?? 1,
      pages: asInt(json['pages']) ?? 1,
      options: options,
      destinations: destinations,
      browseUrl: asText(json['browse_url']),
    );
  }
}
