import 'money.dart';

/// A Paystack payment the server has started: where to pay, and the reference to check afterwards.
class PaymentStart {
  const PaymentStart({required this.url, required this.reference, this.amount, this.currency = 'KES'});
  final String url;
  final String reference;
  final double? amount;
  final String currency;

  factory PaymentStart.fromJson(Map<String, dynamic> json) => PaymentStart(
        url: json['authorization_url'].toString(),
        reference: json['reference'].toString(),
        amount: asAmount(json['amount']),
        currency: asText(json['currency']) ?? 'KES',
      );
}

/// What the server found when it checked the payment with Paystack.
class PaymentResult {
  const PaymentResult({required this.paid, this.orderNumber, this.downloadUrl, this.downloadName, this.storeWhatsapp, this.message});
  final bool paid;
  final String? orderNumber;
  final String? downloadUrl;
  final String? downloadName;
  final String? storeWhatsapp;
  final String? message;

  factory PaymentResult.fromJson(Map<String, dynamic> json) {
    final contact = json['brand_contact'];
    return PaymentResult(
      paid: json['status'] == 'success',
      orderNumber: asText(json['order_number']),
      downloadUrl: asText(json['download_url']),
      downloadName: asText(json['download_file_name']),
      storeWhatsapp: contact is Map ? asText(contact['whatsapp_number']) : null,
      message: asText(json['message']),
    );
  }
}

/// The payment form's phone number in the +254 form the server asks for. Null when it isn't a Kenyan mobile number.
String? paymentPhone(String typed) {
  var digits = typed.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('0') && digits.length == 10) digits = '254${digits.substring(1)}';
  if ((digits.startsWith('7') || digits.startsWith('1')) && digits.length == 9) digits = '254$digits';
  if (!digits.startsWith('254') || digits.length != 12) return null;
  return '+$digits';
}
