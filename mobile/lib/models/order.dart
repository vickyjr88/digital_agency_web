import 'money.dart';

/// A digital product bought with the account's email address.
class DigitalPurchase {
  const DigitalPurchase({required this.id, required this.productName, this.thumbnail, this.accessToken, this.downloadsLeft = 0, this.downloads = 0, this.status = 'active', this.boughtAt, this.expiresAt});
  final String id;
  final String productName;
  final String? thumbnail;
  final String? accessToken;
  final int downloadsLeft;
  final int downloads;
  final String status;
  final DateTime? boughtAt;
  final DateTime? expiresAt;

  bool get canDownload => status == 'active' && accessToken != null && downloadsLeft > 0 && (expiresAt == null || expiresAt!.isAfter(DateTime.now()));

  String get note {
    if (status == 'refunded') return 'Refunded';
    if (expiresAt != null && !expiresAt!.isAfter(DateTime.now())) return 'This download has expired. The seller can help.';
    if (downloadsLeft <= 0) return 'No downloads left. The seller can help.';
    return '$downloadsLeft ${downloadsLeft == 1 ? 'download' : 'downloads'} left';
  }

  factory DigitalPurchase.fromJson(Map<String, dynamic> j) => DigitalPurchase(
        id: j['id'].toString(),
        productName: asText(j['product_name']) ?? 'Digital product',
        thumbnail: asText(j['product_thumbnail']),
        accessToken: asText(j['access_token']),
        downloadsLeft: asInt(j['downloads_remaining']) ?? 0,
        downloads: asInt(j['download_count']) ?? 0,
        status: asText(j['status']) ?? 'active',
        boughtAt: DateTime.tryParse(asText(j['created_at']) ?? ''),
        expiresAt: DateTime.tryParse(asText(j['expires_at']) ?? ''),
      );
}

/// What the shopper types at checkout. Kept on the phone for next time (not the notes).
class Customer {
  const Customer({this.name = '', this.phone = '', this.deliveryArea = '', this.notes = ''});

  final String name;
  final String phone;
  final String deliveryArea;
  final String notes;

  Map<String, dynamic> toJson() => {'name': name, 'phone': phone, 'delivery_area': deliveryArea};

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        name: asText(json['name']) ?? '',
        phone: asText(json['phone']) ?? '',
        deliveryArea: asText(json['delivery_area']) ?? '',
      );
}

/// The saved order: its reference and one WhatsApp message per store in the cart.
class OrderReceipt {
  OrderReceipt(this.reference, this.stores);
  final String reference;
  final List<StoreMessage> stores;

  factory OrderReceipt.fromJson(Map<String, dynamic> json) => OrderReceipt(
        json['reference'].toString(),
        (json['stores'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((s) => StoreMessage(
                  asText(s['brand_name']) ?? 'the store',
                  s['whatsapp_url'].toString(),
                ))
            .toList(),
      );
}

class StoreMessage {
  StoreMessage(this.storeName, this.whatsappUrl);
  final String storeName;
  final String whatsappUrl;
}

/// One of the shopper's orders as the account lists it (GET /me/orders): one store's part of a cart.
class MyOrder {
  const MyOrder({
    required this.reference,
    required this.storeName,
    required this.items,
    required this.total,
    required this.toBeConfirmed,
    required this.status,
    this.storeWhatsapp,
    this.currency = 'KES',
    this.createdAt,
  });

  final String reference;
  final String storeName;
  final String? storeWhatsapp;
  final List<MyOrderItem> items;
  final double total;
  final bool toBeConfirmed;
  final String status;
  final String currency;
  final DateTime? createdAt;

  factory MyOrder.fromJson(Map<String, dynamic> json) {
    final store = json['store'] is Map ? json['store'] as Map : const {};
    return MyOrder(
      reference: json['reference'].toString(),
      storeName: asText(store['name']) ?? 'the store',
      storeWhatsapp: asText(store['whatsapp']),
      items: (json['items'] as List? ?? const []).whereType<Map<String, dynamic>>().map(MyOrderItem.fromJson).toList(),
      total: asAmount(json['total']) ?? 0,
      toBeConfirmed: json['to_be_confirmed'] == true,
      status: asText(json['status']) ?? 'pending',
      currency: asText(json['currency']) ?? 'KES',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal(),
    );
  }

  String get statusLabel => const {
        'pending': 'Sent to the store',
        'contacted': 'The store has been in touch',
        'in_progress': 'Being prepared',
        'fulfilled': 'Completed',
        'cancelled': 'Cancelled',
      }[status] ??
      status;
}

class MyOrderItem {
  const MyOrderItem({required this.name, required this.quantity, this.slug, this.thumbnail, this.total, this.status = 'pending', this.digital = false});
  final String name;
  final String? slug;
  final String? thumbnail;
  final int quantity;
  final double? total;
  final String status;
  final bool digital;

  factory MyOrderItem.fromJson(Map<String, dynamic> json) => MyOrderItem(
        name: asText(json['name']) ?? 'Product',
        slug: asText(json['slug']),
        thumbnail: asText(json['thumbnail']),
        quantity: asInt(json['quantity']) ?? 1,
        total: asAmount(json['total']),
        status: asText(json['status']) ?? 'pending',
        digital: json['digital'] == true,
      );
}
