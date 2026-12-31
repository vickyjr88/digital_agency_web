import 'dart:typed_data';

import 'money.dart';

/// One of the signed-in seller's shops (a brand profile on the API).
class SellerStore {
  const SellerStore({required this.id, required this.name, this.slug, this.category, this.brandId, this.details = const {}});
  final String id;
  final String name;
  final String? slug;
  final String? category;
  final String? brandId;

  /// The shop's saved details as the API gave them, to fill the shop details form.
  final Map<String, dynamic> details;

  factory SellerStore.fromJson(Map<String, dynamic> json) => SellerStore(
        id: json['id'].toString(),
        name: asText(json['brand_name']) ?? 'Your shop',
        slug: asText(json['slug']),
        category: asText(json['business_category']),
        brandId: asText(json['brand_id']),
        details: json,
      );
}

/// The seller's figures for a period (GET /affiliate-analytics/brand/dashboard).
class SellerStats {
  const SellerStats({
    this.sales = 0,
    this.orders = 0,
    this.fulfilled = 0,
    this.clicks = 0,
    this.commissions = 0,
    this.activeProducts = 0,
    this.creators = 0,
  });
  final double sales;
  final int orders;
  final int fulfilled;
  final int clicks;
  final double commissions;
  final int activeProducts;
  final int creators;

  factory SellerStats.fromJson(Map<String, dynamic> j) => SellerStats(
        sales: asAmount(j['total_sales']) ?? 0,
        orders: asInt(j['total_orders']) ?? 0,
        fulfilled: asInt(j['total_orders_fulfilled']) ?? 0,
        clicks: asInt(j['total_clicks']) ?? 0,
        commissions: asAmount(j['total_commissions_paid']) ?? 0,
        activeProducts: asInt(j['active_products']) ?? 0,
        creators: asInt(j['active_affiliates']) ?? 0,
      );
}

/// A creator's own figures for a period (GET /affiliate-analytics/influencer/dashboard).
class CreatorStats {
  const CreatorStats({this.clicks = 0, this.orders = 0, this.fulfilled = 0, this.sales = 0, this.earned = 0, this.pending = 0, this.available = 0});
  final int clicks;
  final int orders;
  final int fulfilled;
  final double sales;
  final double earned;
  final double pending;
  final double available;

  factory CreatorStats.fromJson(Map<String, dynamic> j) => CreatorStats(
        clicks: asInt(j['total_clicks']) ?? 0,
        orders: asInt(j['total_orders']) ?? 0,
        fulfilled: asInt(j['total_orders_fulfilled']) ?? 0,
        sales: asAmount(j['total_sales']) ?? 0,
        earned: asAmount(j['total_commissions_earned']) ?? 0,
        pending: asAmount(j['pending_commissions']) ?? 0,
        available: asAmount(j['available_to_withdraw']) ?? 0,
      );
}

/// A creator's link for one product (GET /affiliate/links). The shared address is built from the slug, on volt254.co.ke.
class CreatorLink {
  const CreatorLink({required this.productId, required this.code, this.slug, required this.productName, this.thumbnail, this.clicks = 0, this.orders = 0, this.earned = 0, this.commission});
  final String productId;
  final String code;
  final String? slug;
  final String productName;
  final String? thumbnail;
  final int clicks;
  final int orders;
  final double earned;

  /// What the creator earns per sale, as words ("10% a sale").
  final String? commission;

  factory CreatorLink.fromJson(Map<String, dynamic> j) {
    final p = j['product'] is Map ? j['product'] as Map : const {};
    final type = asText(p['commission_type']);
    final rate = asAmount(p['commission_rate']);
    final fixed = asAmount(p['fixed_commission']);
    String? commission;
    if (type == 'fixed' && fixed != null) {
      commission = '${formatMoney(fixed)} a sale';
    } else if (rate != null) {
      commission = '${rate % 1 == 0 ? rate.toInt() : rate}% a sale';
    }
    return CreatorLink(
      productId: j['product_id'].toString(),
      code: asText(j['affiliate_code']) ?? '',
      slug: asText(p['slug']),
      productName: asText(p['name']) ?? 'Product',
      thumbnail: asText(p['thumbnail']),
      clicks: asInt(j['clicks']) ?? 0,
      orders: asInt(j['orders']) ?? 0,
      earned: asAmount(j['total_commission_earned']) ?? 0,
      commission: commission,
    );
  }
}

/// A creator asking to promote one of the seller's products (GET /affiliate/pending-approvals).
class CreatorRequest {
  const CreatorRequest({required this.id, required this.productId, required this.creatorName, this.message, this.instagram, this.followers, this.tiktok});
  final String id;
  final String productId;
  final String creatorName;
  final String? message;
  final String? instagram;
  final int? followers;
  final String? tiktok;

  factory CreatorRequest.fromJson(Map<String, dynamic> j) {
    final c = j['influencer'] is Map ? j['influencer'] as Map : const {};
    return CreatorRequest(
      id: j['id'].toString(),
      productId: j['product_id'].toString(),
      creatorName: asText(c['display_name']) ?? asText(c['name']) ?? 'A creator',
      message: asText(j['application_message']),
      instagram: asText(c['instagram_handle']),
      followers: asInt(c['instagram_followers']),
      tiktok: asText(c['tiktok_handle']),
    );
  }
}

/// A product in the seller's own list (GET /products/my-products).
class SellerProduct {
  const SellerProduct({
    required this.id,
    required this.name,
    required this.slug,
    this.price,
    this.currency = 'KES',
    this.callToOrder = false,
    this.thumbnail,
    this.status = 'active',
    this.inStock = true,
    this.category,
    this.storeName,
    this.clicks = 0,
    this.orders = 0,
  });

  final int clicks;
  final int orders;
  final String id;
  final String name;
  final String slug;
  final double? price;
  final String currency;
  final bool callToOrder;
  final String? thumbnail;
  final String status;
  final bool inStock;
  final String? category;
  final String? storeName;

  factory SellerProduct.fromJson(Map<String, dynamic> json) => SellerProduct(
        id: json['id'].toString(),
        name: asText(json['name']) ?? 'Product',
        slug: json['slug'].toString(),
        price: asAmount(json['price']),
        currency: asText(json['currency']) ?? 'KES',
        callToOrder: json['call_to_order'] == true,
        thumbnail: asText(json['thumbnail']),
        status: asText(json['status']) ?? 'active',
        inStock: json['in_stock'] != false,
        category: asText(json['category']),
        storeName: asText(json['brand_name']),
        clicks: asInt(json['total_clicks']) ?? 0,
        orders: asInt(json['total_orders']) ?? 0,
      );

  String get priceLabel => callToOrder || price == null ? 'Price on request' : formatMoney(price!, currency);

  String get statusLabel => switch (status) {
        'active' => inStock ? 'Live' : 'Out of stock',
        'paused' => 'Paused',
        'archived' => 'Archived',
        'draft' => 'Draft',
        _ => status,
      };
}

/// A picture the seller picked, ready to send.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.name});
  final Uint8List bytes;
  final String name;

  /// The picture's real type, read from its first bytes. Null when it isn't JPEG, PNG, WebP or GIF.
  String? get mimeType => photoMimeType(bytes);
}

const maxPhotos = 10;
const maxPhotoBytes = 10 * 1024 * 1024;

/// JPEG, PNG, WebP or GIF, read from the file's first bytes, as the API checks the type it is sent.
String? photoMimeType(List<int> b) {
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
  if (b.length >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
  if (b.length >= 6 && b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x38) return 'image/gif';
  if (b.length >= 12 &&
      String.fromCharCodes(b.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(b.sublist(8, 12)) == 'WEBP') {
    return 'image/webp';
  }
  return null;
}

/// File name ending that matches the picture's real type.
String photoFileName(PickedPhoto photo, int index) {
  final ext = switch (photo.mimeType) {
    'image/png' => 'png',
    'image/gif' => 'gif',
    'image/webp' => 'webp',
    _ => 'jpg',
  };
  final base = photo.name.replaceAll(RegExp(r'\.[A-Za-z0-9]+$'), '').replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
  return '${base.isEmpty ? 'photo-${index + 1}' : base}.$ext';
}

/// Why a picture can't be added, in plain words. Null when it can.
String? photoProblem(PickedPhoto photo) {
  if (photo.mimeType == null) return 'Only JPEG, PNG, WebP or GIF pictures can be added.';
  if (photo.bytes.length > maxPhotoBytes) return 'Each picture must be under 10 MB.';
  return null;
}

/// Dimensions typed as "30 x 20 x 10" (length x width x height, cm), as on the web form.
/// Returns (value, error): value is null when blank.
(Map<String, double>?, String?) parseDimensions(String text) {
  final raw = text.trim();
  if (raw.isEmpty) return (null, null);
  final parts = raw.split(RegExp(r'\s*(?:x|X|×|\*|,)\s*|\s+')).where((p) => p.isNotEmpty).toList();
  final numbers = parts.map((p) => double.tryParse(p.toLowerCase().replaceAll('cm', ''))).toList();
  if (parts.isEmpty || parts.length > 3 || numbers.any((n) => n == null || !n.isFinite)) {
    return (null, 'Dimensions should look like 30 x 20 x 10 (cm), or leave them blank.');
  }
  if (numbers.any((n) => n! <= 0)) return (null, 'Dimensions must be greater than 0.');
  const keys = ['length', 'width', 'height'];
  return ({for (var i = 0; i < numbers.length; i++) keys[i]: numbers[i]!}, null);
}

/// What the seller typed on the add-product form.
class ProductDraft {
  String? storeId;
  String name = '';
  String description = '';
  String? category;
  bool callToOrder = false;
  String price = '';
  String compareAtPrice = '';
  bool fixedCommission = false;
  String commissionRate = '';
  String commissionAmount = '';
  bool fixedPlatformFee = false;
  String platformFeeRate = '10';
  String platformFeeAmount = '';
  bool trackInventory = false;
  String stockQuantity = '';
  String weight = '';
  String dimensions = '';

  static double? _num(String s) => double.tryParse(s.trim().replaceAll(',', ''));

  /// A draft filled from a saved product (GET /products/{id}), for editing.
  static ProductDraft fromProduct(Map<String, dynamic> json) {
    String text(Object? v) {
      final n = asAmount(v);
      if (n == null) return '';
      return n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toString();
    }

    final dims = json['dimensions'];
    return ProductDraft()
      ..storeId = asText(json['brand_profile_id'])
      ..name = asText(json['name']) ?? ''
      ..description = asText(json['description']) ?? ''
      ..category = asText(json['category'])
      ..callToOrder = json['call_to_order'] == true
      ..price = text(json['price'])
      ..compareAtPrice = text(json['compare_at_price'])
      ..fixedCommission = json['commission_type'] == 'fixed'
      ..commissionRate = text(json['commission_rate'])
      ..commissionAmount = text(json['fixed_commission'])
      ..fixedPlatformFee = json['platform_fee_type'] == 'fixed'
      ..platformFeeRate = text(json['platform_fee_rate'])
      ..platformFeeAmount = text(json['platform_fee_fixed'])
      ..trackInventory = json['track_inventory'] == true
      ..stockQuantity = asInt(json['stock_quantity'])?.toString() ?? ''
      ..weight = text(json['weight'])
      ..dimensions = dims is Map ? ['length', 'width', 'height'].map((k) => text(dims[k])).where((t) => t.isNotEmpty).join(' x ') : '';
  }

  /// The body for PUT /products/{id}. Leaves pictures alone: they change one by one.
  Map<String, Object?> toUpdateJson({required bool showInShop}) {
    final body = toJson()
      ..remove('brand_profile_id')
      ..remove('images')
      ..remove('thumbnail')
      ..remove('is_digital');
    body['status'] = showInShop ? 'active' : 'paused';
    if (fixedPlatformFee) body.remove('platform_fee_rate');
    return body;
  }

  /// The first thing the API would refuse, in plain words, so the seller hears it before sending.
  String? problem() {
    if (name.trim().length < 3) return 'The product name needs at least 3 characters.';
    if (description.trim().length < 10) return 'The description needs at least 10 characters.';
    if (category == null || category!.isEmpty) return 'Pick a category.';
    if (!callToOrder) {
      final p = _num(price);
      if (p == null || p <= 0) return 'Enter a price above 0, or choose "Price on request".';
      if (compareAtPrice.trim().isNotEmpty) {
        final c = _num(compareAtPrice);
        if (c == null || c <= 0) return 'The "was" price must be a number above 0, or leave it blank.';
      }
    }
    if (fixedCommission) {
      final a = _num(commissionAmount);
      if (a == null || a <= 0) return 'The commission amount must be above 0.';
    } else {
      final r = _num(commissionRate);
      if (r == null || r <= 0 || r > 100) return 'The commission must be between 0 and 100%.';
    }
    if (fixedPlatformFee) {
      if (platformFeeAmount.trim().isNotEmpty) {
        final a = _num(platformFeeAmount);
        if (a == null || a < 0) return 'The platform fee must be 0 or more.';
      }
    } else {
      final r = _num(platformFeeRate);
      if (r == null || r < 0 || r > 100) return 'The platform fee must be between 0 and 100%.';
    }
    if (trackInventory && stockQuantity.trim().isNotEmpty) {
      final q = int.tryParse(stockQuantity.trim());
      if (q == null || q < 0) return 'Stock must be a whole number, 0 or more.';
    }
    if (weight.trim().isNotEmpty) {
      final w = _num(weight);
      if (w == null || w <= 0) return 'Weight must be a number above 0, or leave it blank.';
    }
    final (_, dimError) = parseDimensions(dimensions);
    return dimError;
  }

  /// The body for POST /products/, the same fields the web add-product page sends.
  Map<String, Object?> toJson() {
    final body = <String, Object?>{
      'brand_profile_id': storeId,
      'name': name.trim(),
      'description': description.trim(),
      'category': category,
      'call_to_order': callToOrder,
      'price': callToOrder ? null : _num(price),
      'compare_at_price': callToOrder || compareAtPrice.trim().isEmpty ? null : _num(compareAtPrice),
      'commission_type': fixedCommission ? 'fixed' : 'percentage',
      'commission_rate': fixedCommission ? null : _num(commissionRate),
      'fixed_commission': fixedCommission ? _num(commissionAmount) : null,
      'platform_fee_type': fixedPlatformFee ? 'fixed' : 'percentage',
      'platform_fee_fixed': fixedPlatformFee && platformFeeAmount.trim().isNotEmpty ? _num(platformFeeAmount) : null,
      'track_inventory': trackInventory,
      'stock_quantity': trackInventory && stockQuantity.trim().isNotEmpty ? int.tryParse(stockQuantity.trim()) : null,
      'images': <String>[],
      'thumbnail': null,
      'weight': weight.trim().isEmpty ? null : _num(weight),
      'dimensions': parseDimensions(dimensions).$1,
      'is_digital': false,
    };
    // Left out for a fixed fee: the API refuses an empty percentage.
    if (!fixedPlatformFee) body['platform_fee_rate'] = _num(platformFeeRate);
    return body;
  }
}

/// An order for one of the seller's products (GET /orders/brand/orders).
class SellerOrder {
  const SellerOrder({
    required this.id,
    required this.number,
    required this.status,
    required this.quantity,
    required this.total,
    required this.customerName,
    required this.customerPhone,
    this.customerEmail,
    this.notes,
    this.productName,
    this.channel,
    this.currency = 'KES',
    this.createdAt,
  });

  final String id;
  final String number;
  final String status;
  final int quantity;
  final double total;
  final String customerName;
  final String customerPhone;
  final String? customerEmail;
  final String? notes;
  final String? productName;
  final String? channel;
  final String currency;
  final DateTime? createdAt;

  factory SellerOrder.fromJson(Map<String, dynamic> json) {
    final product = json['product'];
    return SellerOrder(
      id: json['id'].toString(),
      number: asText(json['order_number']) ?? '',
      status: asText(json['status']) ?? 'pending',
      quantity: asInt(json['quantity']) ?? 1,
      total: asAmount(json['total_amount']) ?? 0,
      customerName: asText(json['customer_name']) ?? 'Customer',
      customerPhone: asText(json['customer_phone']) ?? '',
      customerEmail: asText(json['customer_email']), // empty on WhatsApp orders
      notes: asText(json['customer_notes']),
      productName: product is Map ? asText(product['name']) : null,
      channel: asText(json['channel']),
      currency: asText(json['currency']) ?? 'KES',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  bool get isWhatsApp => channel == 'whatsapp';
  bool get open => status != 'fulfilled' && status != 'cancelled';

  /// A WhatsApp order's price is agreed in the chat; until then the total is 0.
  bool get needsPrice => isWhatsApp && total <= 0;
  bool get canSetPrice => isWhatsApp && open;

  String get statusLabel => orderStatusLabels[status] ?? status;
}

const orderStatusLabels = {
  'pending': 'New',
  'contacted': 'Contacted',
  'in_progress': 'In progress',
  'fulfilled': 'Fulfilled',
  'cancelled': 'Cancelled',
};

/// A WhatsApp number as the shop form takes it: Kenyan 07… or 01… become +254…, others need their country code.
String? shopWhatsapp(String typed) {
  final digits = typed.replaceAll(RegExp(r'[^\d+]'), '');
  if (RegExp(r'^0[17]\d{8}$').hasMatch(digits)) return '+254${digits.substring(1)}';
  if (RegExp(r'^254\d{9}$').hasMatch(digits)) return '+$digits';
  return RegExp(r'^\+\d{9,15}$').hasMatch(digits) ? digits : null;
}
