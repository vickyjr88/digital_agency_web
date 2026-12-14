import { createContext, useContext, useEffect, useMemo, useState } from 'react';
import { gaItem, gaValue, track } from '../utils/analytics';
import { record } from '../utils/shopEvents';

const KEY = 'store254_cart';
const CartContext = createContext(null);

const lineKey = (item) => `${item.product_id}:${item.variant_id || ''}`;

function load() {
  try {
    const saved = JSON.parse(localStorage.getItem(KEY));
    return Array.isArray(saved) ? saved : [];
  } catch {
    return [];
  }
}

// What a listing needs to remember about a product while it sits in the cart.
export function cartItemFrom(product, extra = {}) {
  const unpriced = !!product.call_to_order || product.price == null;
  return {
    product_id: product.id || product.product_id,
    slug: product.slug,
    name: product.name,
    price: unpriced ? null : parseFloat(product.price),
    thumbnail: product.thumbnail || null,
    brand_profile_id: product.brand_profile_id || null,
    brand_name: product.brand_name || null,
    affiliate_code: product.affiliate_code || null,
    variant_id: null,
    ...extra,
  };
}

export function CartProvider({ children }) {
  const [items, setItems] = useState(load);
  const [isOpen, setIsOpen] = useState(false);

  useEffect(() => {
    localStorage.setItem(KEY, JSON.stringify(items));
  }, [items]);

  const value = useMemo(() => ({
    items,
    count: items.reduce((sum, item) => sum + item.quantity, 0),
    isOpen,
    open: () => setIsOpen(true),
    close: () => setIsOpen(false),
    has: (item) => items.some((i) => lineKey(i) === lineKey(item)),
    add: (item, quantity = 1) => {
      track('add_to_cart', { ...gaValue([{ ...item, quantity }]), items: [gaItem(item, quantity)] });
      record('cart', { product_id: item.product_id });
      setItems((current) => {
        const found = current.find((i) => lineKey(i) === lineKey(item));
        if (!found) return [...current, { ...item, quantity }];
        return current.map((i) => (i === found ? { ...i, ...item, quantity: Math.min(i.quantity + quantity, 99) } : i));
      });
    },
    setQuantity: (item, quantity) => setItems((current) =>
      current.map((i) => (lineKey(i) === lineKey(item) ? { ...i, quantity: Math.min(Math.max(quantity, 1), 99) } : i))),
    remove: (item) => setItems((current) => current.filter((i) => lineKey(i) !== lineKey(item))),
    clear: () => setItems([]),
  }), [items, isOpen]);

  return <CartContext.Provider value={value}>{children}</CartContext.Provider>;
}

export const useCart = () => useContext(CartContext);
