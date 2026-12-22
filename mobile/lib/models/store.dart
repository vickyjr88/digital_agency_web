import 'money.dart';
import 'product.dart';

class Store {
  Store({
    required this.id,
    required this.name,
    this.slug,
    this.description,
    this.category,
    this.location,
    this.hours,
    this.website,
    this.instagram,
    this.whatsapp,
    this.productCount,
  });

  final String id;
  final String name;
  final String? slug;
  final String? description;
  final String? category;
  final String? location;
  final String? hours;
  final String? website;
  final String? instagram;
  final String? whatsapp;
  final int? productCount;

  String get key => slug ?? id;

  factory Store.fromJson(Map<String, dynamic> json) => Store(
        id: json['id'].toString(),
        name: asText(json['brand_name']) ?? 'Store',
        slug: asText(json['slug']),
        description: asText(json['business_description']),
        category: asText(json['business_category']),
        location: asText(json['business_location']),
        hours: json['business_hours'] is String ? asText(json['business_hours']) : null,
        website: asText(json['website_url']),
        instagram: asText(json['instagram_handle']),
        whatsapp: asText(json['whatsapp_number']),
        productCount: asInt(json['product_count']),
      );
}

/// A store's page: the store, its categories and one page of its products.
class StorePage {
  StorePage({required this.store, required this.categories, required this.products, required this.total, required this.pages});

  final Store store;
  final List<String> categories;
  final List<Product> products;
  final int total;
  final int pages;

  factory StorePage.fromJson(Map<String, dynamic> json) {
    final store = Store.fromJson(json['brand_profile'] as Map<String, dynamic>);
    final products = (json['products'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((p) => Product.fromJson({
              ...p,
              'brand_profile_id': store.id,
              'brand_profile_slug': store.slug,
              'brand_name': store.name,
              'brand_whatsapp_number': store.whatsapp,
            }))
        .toList();
    return StorePage(
      store: store,
      categories: (json['categories'] as List? ?? const []).map((c) => c.toString()).toList(),
      products: products,
      total: asInt(json['total']) ?? products.length,
      pages: asInt(json['pages']) ?? 1,
    );
  }
}
