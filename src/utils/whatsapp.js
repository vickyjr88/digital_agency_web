// wa.me links for products that have no public price.

// wa.me needs the number in international form with digits only.
// A local Kenyan number (07… / 01…) is converted to 254….
export function whatsappDigits(number) {
  const digits = String(number || '').replace(/\D/g, '');
  if (digits.length === 10 && digits.startsWith('0')) return `254${digits.slice(1)}`;
  return digits;
}

export function whatsappMessageUrl(number, message) {
  const digits = whatsappDigits(number);
  return digits ? `https://wa.me/${digits}?text=${encodeURIComponent(message)}` : null;
}

export function whatsappInquiryUrl(number, productName, productPath) {
  const link = productPath ? ` ${window.location.origin}${productPath}` : '';
  return whatsappMessageUrl(number, `Hi, I'm interested in "${productName}". What is the price and is it available?${link}`);
}
