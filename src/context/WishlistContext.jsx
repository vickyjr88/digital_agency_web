import { createContext, useContext, useEffect, useMemo, useState } from 'react';
import { cartItemFrom } from './CartContext';
import { record } from '../utils/shopEvents';

// Kept on this device, like the cart: shoppers do not need an account.
const KEY = 'volt254_wishlist';
const LIMIT = 100;
const WishlistContext = createContext(null);

function load() {
  try {
    const saved = JSON.parse(localStorage.getItem(KEY));
    return Array.isArray(saved) ? saved : [];
  } catch {
    return [];
  }
}

export function WishlistProvider({ children }) {
  const [items, setItems] = useState(load);

  useEffect(() => {
    try { localStorage.setItem(KEY, JSON.stringify(items)); } catch { /* private browsing */ }
  }, [items]);

  // Keep other open tabs in step.
  useEffect(() => {
    const sync = event => { if (event.key === KEY) setItems(load()); };
    window.addEventListener('storage', sync);
    return () => window.removeEventListener('storage', sync);
  }, []);

  const value = useMemo(() => ({
    items,
    count: items.length,
    has: id => items.some(i => i.product_id === id),
    /** Saves the product, or takes it off if it is already saved. Says which it did. */
    toggle: product => {
      const item = cartItemFrom(product);
      if (items.some(i => i.product_id === item.product_id)) {
        setItems(current => current.filter(i => i.product_id !== item.product_id));
        return false;
      }
      setItems(current => [item, ...current.filter(i => i.product_id !== item.product_id)].slice(0, LIMIT));
      record('wishlist', { product_id: item.product_id });
      return true;
    },
    remove: id => setItems(current => current.filter(i => i.product_id !== id)),
  }), [items]);

  return <WishlistContext.Provider value={value}>{children}</WishlistContext.Provider>;
}

export const useWishlist = () => useContext(WishlistContext);
