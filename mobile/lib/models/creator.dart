import 'product.dart';

/// What GET /affiliate/storefront/{id} returns.
class CreatorShop {
  const CreatorShop({required this.id, required this.name, this.bio, this.photo, this.instagram, this.tiktok, this.products = const []});
  final String id;
  final String name;
  final String? bio;
  final String? photo;
  final String? instagram;
  final String? tiktok;
  final List<({Product product, String? code})> products;

  factory CreatorShop.fromJson(Map<String, dynamic> j) {
    final c = j['influencer'] is Map ? j['influencer'] as Map : const {};
    String? text(Object? v) => v == null || v.toString().trim().isEmpty ? null : v.toString().trim();
    return CreatorShop(
      id: c['id'].toString(),
      name: text(c['display_name']) ?? text(c['name']) ?? 'Creator',
      bio: text(c['bio']),
      photo: text(c['profile_image_url']),
      instagram: text(c['instagram_handle']),
      tiktok: text(c['tiktok_handle']),
      products: [
        for (final p in (j['products'] as List? ?? const []).whereType<Map<String, dynamic>>())
          (product: Product.fromJson({...p, 'id': p['product_id']}), code: text(p['affiliate_code'])),
      ],
    );
  }
}
