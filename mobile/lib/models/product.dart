import 'money.dart';

/// A product as the shop lists it, and as the product page shows it.
class Product {
  Product({
    required this.id,
    required this.name,
    required this.slug,
    this.category,
    this.price,
    this.compareAtPrice,
    this.currency = 'KES',
    this.callToOrder = false,
    this.thumbnail,
    this.images = const [],
    this.inStock = true,
    this.isDigital = false,
    this.description,
    this.storeId,
    this.storeSlug,
    this.storeName,
    this.storeWhatsapp,
    this.variants = const [],
  });

  final String id;
  final String name;
  final String slug;
  final String? category;
  final double? price;
  final double? compareAtPrice;
  final String currency;
  final bool callToOrder;
  final String? thumbnail;
  final List<String> images;
  final bool inStock;
  final bool isDigital;
  final String? description;
  final String? storeId;
  final String? storeSlug;
  final String? storeName;
  final String? storeWhatsapp;
  final List<Variant> variants;

  /// Priced items can go in the cart; "price on request" items are asked about on WhatsApp.
  bool get hasPrice => !callToOrder && price != null;

  bool get onSale => hasPrice && compareAtPrice != null && compareAtPrice! > price!;

  /// The pictures to show, the thumbnail first, with no repeats.
  List<String> get pictures {
    final seen = <String>{};
    return [?thumbnail, ...images].where(seen.add).toList();
  }

  String? get storeKey => storeSlug ?? storeId;

  factory Product.fromJson(Map<String, dynamic> json) {
    final images = (json['images'] as List?)?.map((e) => e?.toString()).whereType<String>().where((e) => e.isNotEmpty).toList() ?? const <String>[];
    final variants = (json['variants'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(Variant.fromJson)
            .where((v) => v.status == 'active')
            .toList() ??
        const <Variant>[];
    return Product(
      id: json['id'].toString(),
      name: asText(json['name']) ?? 'Product',
      slug: json['slug'].toString(),
      category: asText(json['category']),
      price: asAmount(json['price']),
      compareAtPrice: asAmount(json['compare_at_price']),
      currency: asText(json['currency']) ?? 'KES',
      callToOrder: json['call_to_order'] == true,
      thumbnail: asText(json['thumbnail']),
      images: images,
      inStock: json['in_stock'] != false,
      isDigital: json['is_digital'] == true,
      description: asText(json['description']),
      storeId: asText(json['brand_profile_id']),
      storeSlug: asText(json['brand_profile_slug']),
      storeName: asText(json['brand_name']),
      storeWhatsapp: asText(json['brand_whatsapp_number']),
      variants: variants,
    );
  }

  /// The parts the cart and wishlist keep on the phone.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slug': slug,
        'category': category,
        'price': price,
        'compare_at_price': compareAtPrice,
        'currency': currency,
        'call_to_order': callToOrder,
        'thumbnail': thumbnail,
        'in_stock': inStock,
        'is_digital': isDigital,
        'brand_profile_id': storeId,
        'brand_profile_slug': storeSlug,
        'brand_name': storeName,
      };
}

class Variant {
  Variant({required this.id, required this.name, this.price, this.stock, this.status = 'active'});

  final String id;
  final String name;
  final double? price;
  final int? stock;
  final String status;

  factory Variant.fromJson(Map<String, dynamic> json) => Variant(
        id: json['id'].toString(),
        name: asText(json['name']) ?? 'Option',
        price: asAmount(json['price']),
        stock: asInt(json['stock_quantity']),
        status: asText(json['status']) ?? 'active',
      );
}

/// One page of products and how many match in all.
class ProductPage {
  ProductPage(this.items, this.total);
  final List<Product> items;
  final int total;
}

extension ProductCopy on Product {
  /// The same product with these options (the phone copy keeps none).
  Product withVariants(List<Variant> variants) => Product(
        id: id,
        name: name,
        slug: slug,
        category: category,
        price: price,
        compareAtPrice: compareAtPrice,
        currency: currency,
        callToOrder: callToOrder,
        thumbnail: thumbnail,
        images: images,
        inStock: inStock,
        isDigital: isDigital,
        description: description,
        storeId: storeId,
        storeSlug: storeSlug,
        storeName: storeName,
        storeWhatsapp: storeWhatsapp,
        variants: variants,
      );
}

/// What the search box offers while typing (GET /search/suggest).
class Suggestions {
  const Suggestions({this.categories = const [], this.stores = const [], this.products = const []});
  final List<String> categories;
  final List<({String key, String name})> stores;
  final List<({String slug, String name, String? store})> products;

  bool get isEmpty => categories.isEmpty && stores.isEmpty && products.isEmpty;

  factory Suggestions.fromJson(Map<String, dynamic> json) => Suggestions(
        categories: [for (final c in (json['categories'] as List? ?? const []).whereType<Map>()) ?asText(c['name'])],
        stores: [
          for (final s in (json['stores'] as List? ?? const []).whereType<Map>())
            if (asText(s['slug'] ?? s['id']) case final key?) (key: key, name: asText(s['brand_name']) ?? 'Store'),
        ],
        products: [
          for (final p in (json['products'] as List? ?? const []).whereType<Map>())
            if (asText(p['slug']) case final slug?) (slug: slug, name: asText(p['name']) ?? 'Product', store: asText(p['brand_name'])),
        ],
      );
}
