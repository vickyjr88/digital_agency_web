import 'money.dart';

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
