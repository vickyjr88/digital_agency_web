import { createContext, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { toast } from 'sonner';
import { cartItemFrom } from './CartContext';
import { useAuth } from './AuthContext';
import { wishlistApi } from '../services/affiliateApi';
import { record } from '../utils/shopEvents';

// Signed out, the wishlist is kept on this device, like the cart, so shoppers need no account.
// Signed in, it is kept on the account; what was saved on the device moves there at sign-in.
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

function store(items) {
  try { localStorage.setItem(KEY, JSON.stringify(items)); } catch { /* private browsing */ }
}

const reason = error => error?.response?.data?.detail || 'Please try again.';

export function WishlistProvider({ children }) {
  const { user, loading } = useAuth();
  const signedIn = !!user;
  const [items, setItems] = useState(load);
  const [synced, setSynced] = useState(false); // showing the account's list
  const account = useRef(undefined);
  const latest = useRef(items); // what is showing now, including saves made while the account loads
  useEffect(() => { latest.current = items; }, [items]);

  // Signing in: hand over what this device saved, then show the account's list.
  // Signing out: show this device's list again (empty once it has been handed over).
  useEffect(() => {
    if (loading) return undefined;
    const id = user?.id ?? null;
    if (account.current === id) return undefined;
    account.current = id;
    setSynced(false);
    if (!id) {
      setItems(load());
      return undefined;
    }
    let current = true;
    const sent = new Set();
    const handOver = async () => {
      let list = null;
      // Repeat until nothing new was saved on this device while the last request was out.
      for (;;) {
        const fresh = latest.current.filter(i => !sent.has(i.product_id));
        if (!fresh.length && list) return list;
        fresh.forEach(i => sent.add(i.product_id));
        const r = fresh.length
          ? await wishlistApi.merge(fresh.map(i => ({ product_id: i.product_id, affiliate_code: i.affiliate_code || null })))
          : await wishlistApi.list();
        if (!current) return null;
        list = r.data || [];
      }
    };
    handOver()
      .then(list => {
        if (!current || !list) return;
        store([]);
        setItems(list);
        setSynced(true);
      })
      .catch(() => {
        // Keep showing this device's list; it is handed over on the next visit.
        if (current) account.current = undefined;
      });
    return () => { current = false; };
  }, [user?.id, loading]);

  // Until the account's list is showing (signed out, or the hand-over failed), keep this
  // device's list, and other open tabs, in step.
  const onDevice = !(signedIn && synced);
  useEffect(() => {
    if (onDevice) store(items);
  }, [items, onDevice]);

  useEffect(() => {
    if (!onDevice) return undefined;
    const sync = event => { if (event.key === KEY) setItems(load()); };
    window.addEventListener('storage', sync);
    return () => window.removeEventListener('storage', sync);
  }, [onDevice]);

  const value = useMemo(() => {
    const onAccount = !onDevice;

    const remove = id => {
      const before = items;
      setItems(current => current.filter(i => i.product_id !== id));
      if (onAccount) {
        wishlistApi.remove(id).catch(error => {
          setItems(before);
          toast.error('Could not remove it from your wishlist', { description: reason(error) });
        });
      }
    };

    return {
      items,
      count: items.length,
      onAccount,
      has: id => items.some(i => i.product_id === id),
      /** Saves the product, or takes it off if it is already saved. Says which it did. */
      toggle: product => {
        const item = cartItemFrom(product);
        if (items.some(i => i.product_id === item.product_id)) {
          remove(item.product_id);
          return false;
        }
        const before = items;
        setItems(current => [item, ...current.filter(i => i.product_id !== item.product_id)].slice(0, LIMIT));
        if (onAccount) {
          wishlistApi.save(item.product_id, item.affiliate_code).catch(error => {
            setItems(before);
            toast.error('Could not save it to your wishlist', { description: reason(error) });
          });
        }
        record('wishlist', { product_id: item.product_id });
        return true;
      },
      remove,
    };
  }, [items, onDevice]);

  return <WishlistContext.Provider value={value}>{children}</WishlistContext.Provider>;
}

export const useWishlist = () => useContext(WishlistContext);
