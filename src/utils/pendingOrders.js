// Orders sent while signed out, kept so they can be added to an account later.
const KEY = 'volt254_pending_orders';

export function pendingOrders() {
  try {
    const saved = JSON.parse(localStorage.getItem(KEY));
    return Array.isArray(saved) ? saved : [];
  } catch {
    return [];
  }
}

export function rememberOrder(reference, phone) {
  try {
    localStorage.setItem(KEY, JSON.stringify([...pendingOrders(), { reference, phone }].slice(-20)));
  } catch { /* private browsing */ }
}

export const clearPendingOrders = () => localStorage.removeItem(KEY);
