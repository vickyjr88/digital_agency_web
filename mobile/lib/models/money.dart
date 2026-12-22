/// Prices come from the API as numbers or as decimal strings ("1500.00").
double? asAmount(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int? asInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

String? asText(Object? value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

/// "KES 12,500" — whole shillings, with thousands separators.
String formatMoney(double amount, [String currency = 'KES']) {
  final whole = amount.round();
  final digits = whole.abs().toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return '$currency ${whole < 0 ? '-' : ''}$out';
}
