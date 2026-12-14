import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { CheckCircle, Loader, MessageCircle, Minus, Package, Plus, Trash2, X } from 'lucide-react';
import { useCart } from '../../context/CartContext';
import { ordersApi } from '../../services/affiliateApi';
import { gaItem, gaValue, track } from '../../utils/analytics';
import { useAuth } from '../../context/AuthContext';
import { useMe } from '../../context/MeContext';
import { meApi } from '../../services/affiliateApi';
import { rememberOrder } from '../../utils/pendingOrders';

const CUSTOMER_KEY = 'store254_customer';
const EMPTY = { customer_name: '', customer_phone: '', delivery_area: '', notes: '' };
const kes = (value) => `KES ${value.toLocaleString()}`;

function savedCustomer() {
  try {
    return { ...EMPTY, ...JSON.parse(localStorage.getItem(CUSTOMER_KEY)), notes: '' };
  } catch {
    return EMPTY;
  }
}

function errorText(error) {
  const detail = error.response?.data?.detail;
  if (typeof detail === 'string') return detail;
  if (Array.isArray(detail)) return detail[0]?.msg?.replace(/^Value error, /, '') || 'Check your details.';
  return 'We could not send the order. Check your connection and try again.';
}

export default function CartDrawer() {
  const { items, isOpen, close, setQuantity, remove, clear } = useCart();
  const [form, setForm] = useState(savedCustomer);
  const [sending, setSending] = useState(false);
  const [error, setError] = useState('');
  const [sent, setSent] = useState(null);
  const { user, isAuthenticated } = useAuth();
  const { me, refresh } = useMe();

  // Fill in what the account already knows, without overwriting what was typed.
  useEffect(() => {
    if (!isOpen || !user) return;
    setForm(current => ({
      ...current,
      customer_name: current.customer_name || user.name || '',
      customer_phone: current.customer_phone || me?.details.phone || '',
      delivery_area: current.delivery_area || me?.details.delivery_area || '',
    }));
  }, [isOpen, user, me]);

  useEffect(() => {
    if (!isOpen) {
      setError('');
      setSent(null);
      return undefined;
    }
    const onKey = (event) => event.key === 'Escape' && close();
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [isOpen]); // eslint-disable-line react-hooks/exhaustive-deps

  if (!isOpen) return null;

  const total = items.reduce((sum, i) => sum + (i.price ?? 0) * i.quantity, 0);
  const unpriced = items.filter((i) => i.price == null).length;
  const change = (event) => setForm({ ...form, [event.target.name]: event.target.value });

  const submit = async (event) => {
    event.preventDefault();
    setSending(true);
    setError('');
    // Opened during the tap, so the browser does not block it as a pop-up.
    const tab = window.open('', '_blank');
    try {
      const { data } = await ordersApi.whatsappCheckout({
        ...form,
        items: items.map(({ product_id, variant_id, quantity, affiliate_code }) => (
          { product_id, variant_id, quantity, affiliate_code }
        )),
      });
      localStorage.setItem(CUSTOMER_KEY, JSON.stringify({ ...form, notes: '' }));
      track('whatsapp_order', { ...gaValue(items), transaction_id: data.reference, items: items.map((i) => gaItem(i)) });
      setSent(data);
      clear();
      if (isAuthenticated) {
        const known = me?.details || {};
        const fill = {
          ...(!known.phone && { phone: form.customer_phone }),
          ...(!known.delivery_area && form.delivery_area && { delivery_area: form.delivery_area }),
        };
        (Object.keys(fill).length ? meApi.saveDetails(fill) : Promise.resolve()).then(refresh).catch(() => {});
      } else {
        rememberOrder(data.reference, form.customer_phone);
      }
      if (tab && data.stores.length === 1) {
        tab.opener = null;
        tab.location.href = data.stores[0].whatsapp_url;
      } else {
        tab?.close();
      }
    } catch (err) {
      tab?.close();
      setError(errorText(err));
    } finally {
      setSending(false);
    }
  };

  const field = 'w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-transparent focus:ring-2 focus:ring-green-500';

  return (
    <div className="fixed inset-0 z-[80]" role="dialog" aria-modal="true" aria-label="Your order">
      <div className="absolute inset-0 bg-black/50" onClick={close} />
      <div className="absolute inset-y-0 right-0 flex w-full max-w-md flex-col bg-white shadow-2xl">
        <div className="flex items-center justify-between border-b px-5 py-4">
          <h2 className="text-lg font-bold text-gray-900">{sent ? 'Order saved' : 'Your order'}</h2>
          <button onClick={close} aria-label="Close" className="rounded-lg p-2 text-gray-500 hover:bg-gray-100">
            <X className="h-5 w-5" />
          </button>
        </div>

        {sent ? (
          <div className="flex-1 space-y-4 overflow-y-auto p-5 text-center">
            <CheckCircle className="mx-auto h-12 w-12 text-green-500" />
            <p className="text-gray-700">
              Reference <strong className="font-mono">{sent.reference}</strong>
            </p>
            <p className="text-sm text-gray-500">
              One last step: send the message in WhatsApp so the store can confirm your order.
            </p>
            {sent.stores.map((store) => (
              <a
                key={store.brand_profile_id}
                href={store.whatsapp_url}
                data-wa="send_order"
                target="_blank"
                rel="noopener noreferrer"
                className="flex w-full items-center justify-center gap-2 rounded-lg bg-[#25D366] px-4 py-3 font-semibold text-white hover:bg-[#20bd5a]"
              >
                <MessageCircle className="h-5 w-5" />
                Send to {store.brand_name} on WhatsApp
              </a>
            ))}
            {isAuthenticated ? (
              <Link to="/account/orders" onClick={close} className="block text-sm font-semibold text-blue-700 underline">See it in My orders</Link>
            ) : (
              <p className="text-sm text-gray-600">
                <Link to="/signup?next=/account/orders" onClick={close} className="font-semibold text-blue-700 underline">Create an account</Link> or{' '}
                <Link to="/login?next=/account/orders" onClick={close} className="font-semibold text-blue-700 underline">sign in</Link> to keep track of this order.
              </p>
            )}
          </div>
        ) : items.length === 0 ? (
          <div className="flex flex-1 flex-col items-center justify-center gap-3 p-8 text-center text-gray-500">
            <Package className="h-12 w-12 text-gray-300" />
            <p>Your cart is empty.</p>
            <Link to="/shop" onClick={close} className="font-semibold text-blue-600 hover:underline">
              Browse products
            </Link>
          </div>
        ) : (
          <form onSubmit={submit} className="flex min-h-0 flex-1 flex-col">
            <div className="flex-1 space-y-5 overflow-y-auto p-5">
              <ul className="space-y-4">
                {items.map((item) => (
                  <li key={`${item.product_id}:${item.variant_id || ''}`} className="flex gap-3">
                    <div className="flex h-16 w-16 shrink-0 items-center justify-center overflow-hidden rounded-lg bg-gray-100">
                      {item.thumbnail
                        ? <img src={item.thumbnail} alt="" className="h-full w-full object-cover" />
                        : <Package className="h-6 w-6 text-gray-300" />}
                    </div>
                    <div className="min-w-0 flex-1">
                      <Link to={`/shop/p/${item.slug}`} onClick={close} className="line-clamp-2 text-sm font-medium text-gray-900">
                        {item.name}
                      </Link>
                      <p className="text-sm text-gray-500">
                        {item.price == null ? 'Price to be confirmed' : kes(item.price)}
                        {item.brand_name ? ` · ${item.brand_name}` : ''}
                      </p>
                      <div className="mt-1 flex items-center gap-2">
                        <button type="button" onClick={() => setQuantity(item, item.quantity - 1)} aria-label={`One fewer ${item.name}`} className="rounded border p-1 hover:bg-gray-50">
                          <Minus className="h-3 w-3" />
                        </button>
                        <span className="w-6 text-center text-sm">{item.quantity}</span>
                        <button type="button" onClick={() => setQuantity(item, item.quantity + 1)} aria-label={`One more ${item.name}`} className="rounded border p-1 hover:bg-gray-50">
                          <Plus className="h-3 w-3" />
                        </button>
                        <button type="button" onClick={() => remove(item)} aria-label={`Remove ${item.name}`} className="ml-auto rounded p-1 text-gray-400 hover:text-red-600">
                          <Trash2 className="h-4 w-4" />
                        </button>
                      </div>
                    </div>
                  </li>
                ))}
              </ul>

              <div className="space-y-3 border-t pt-4">
                <input className={field} name="customer_name" value={form.customer_name} onChange={change} placeholder="Your name" aria-label="Your name" required minLength={2} autoComplete="name" />
                <input className={field} name="customer_phone" value={form.customer_phone} onChange={change} placeholder="Phone, e.g. 0712 345 678" aria-label="Phone number" required type="tel" autoComplete="tel" />
                <input className={field} name="delivery_area" value={form.delivery_area} onChange={change} placeholder="Delivery area (optional)" aria-label="Delivery area" />
                <textarea className={field} name="notes" value={form.notes} onChange={change} placeholder="Anything else? (optional)" aria-label="Notes" rows={2} />
              </div>
            </div>

            <div className="space-y-3 border-t p-5">
              <div className="flex justify-between text-sm">
                <span className="text-gray-500">
                  Total{unpriced ? ` (${unpriced} item${unpriced > 1 ? 's' : ''} to be priced)` : ''}
                </span>
                <span className="text-lg font-bold text-gray-900">
                  {unpriced === items.length ? 'To be confirmed' : kes(total)}
                </span>
              </div>
              {error && <p className="rounded-lg bg-red-50 p-2 text-sm text-red-700" role="alert">{error}</p>}
              <button
                type="submit"
                disabled={sending}
                className="flex w-full items-center justify-center gap-2 rounded-lg bg-[#25D366] px-4 py-3 font-semibold text-white hover:bg-[#20bd5a] disabled:opacity-60"
              >
                {sending ? <Loader className="h-5 w-5 animate-spin" /> : <MessageCircle className="h-5 w-5" />}
                Send order on WhatsApp
              </button>
              <p className="text-center text-xs text-gray-400">No payment now. The store confirms price and delivery in the chat.</p>
            </div>
          </form>
        )}
      </div>
    </div>
  );
}
