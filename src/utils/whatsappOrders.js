import { ordersApi } from '../services/affiliateApi';

export const isWhatsApp = (order) => order.channel === 'whatsapp';
export const needsPrice = (order) => isWhatsApp(order) && !Number(order.total_amount);
export const canSetPrice = (order) => isWhatsApp(order) && !['fulfilled', 'cancelled'].includes(order.status);

// Asks for the price agreed in the chat. Returns false if the person cancels.
export async function askAndSetPrice(order) {
  const current = Number(order.unit_price) || '';
  const answer = window.prompt(`Agreed price for ONE item, in KES (quantity ${order.quantity}):`, current);
  if (answer === null) return false;
  const price = Number(String(answer).replace(/[,\s]/g, ''));
  if (!Number.isFinite(price) || price <= 0) throw new Error('Enter a price greater than zero.');
  await ordersApi.setPrice(order.id, price);
  return true;
}
