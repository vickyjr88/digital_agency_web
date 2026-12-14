import { Link } from 'react-router-dom';
import { MessageCircle, Package } from 'lucide-react';

const STATES = {
  pending: ['Sent to the store', 'bg-amber-100 text-amber-800'],
  contacted: ['Store is in touch', 'bg-sky-100 text-sky-800'],
  in_progress: ['Being prepared', 'bg-sky-100 text-sky-800'],
  fulfilled: ['Completed', 'bg-green-100 text-green-800'],
  cancelled: ['Cancelled', 'bg-gray-200 text-gray-600'],
};

const money = (currency, value) => `${currency} ${value.toLocaleString()}`;

/** A shopper's orders: one card per cart and store. */
export default function OrderList({ orders }) {
  return (
    <ul className="space-y-4">
      {orders.map(order => {
        const [label, tone] = STATES[order.status] || [order.status, 'bg-gray-100 text-gray-700'];
        const ask = order.store.whatsapp && `https://wa.me/${order.store.whatsapp}?text=${encodeURIComponent(`Hi ${order.store.name}, I'm asking about my order ${order.reference}.`)}`;
        return (
          <li key={`${order.reference}-${order.store.id}`} className="rounded-xl border border-gray-200 bg-white p-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <p className="text-sm text-gray-500">
                <span className="font-mono font-semibold text-gray-900">{order.reference}</span> · {order.store.name} · {new Date(order.created_at).toLocaleDateString('en-KE', { day: 'numeric', month: 'short', year: 'numeric' })}
              </p>
              <span className={`rounded-full px-2.5 py-1 text-xs font-semibold ${tone}`}>{label}</span>
            </div>
            <ul className="mt-3 space-y-3">
              {order.items.map(item => (
                <li key={item.id} className="flex items-center gap-3">
                  <span className="flex h-14 w-14 shrink-0 items-center justify-center overflow-hidden rounded-lg bg-gray-100">
                    {item.thumbnail ? <img src={item.thumbnail} alt="" className="h-full w-full object-cover" /> : <Package className="h-5 w-5 text-gray-300" />}
                  </span>
                  <span className="min-w-0 flex-1">
                    {item.slug
                      ? <Link to={`/shop/p/${item.slug}`} className="line-clamp-2 text-sm font-medium text-gray-900 hover:text-blue-700">{item.name}</Link>
                      : <span className="text-sm font-medium text-gray-900">{item.name}</span>}
                    <span className="block text-xs text-gray-500">Quantity {item.quantity}</span>
                  </span>
                  <span className="shrink-0 text-sm font-semibold text-gray-900">{item.total ? money(order.currency, item.total) : 'To be confirmed'}</span>
                </li>
              ))}
            </ul>
            <div className="mt-3 flex flex-wrap items-center justify-between gap-2 border-t border-gray-100 pt-3">
              <p className="text-sm font-bold text-gray-900">
                {order.total ? `Total ${money(order.currency, order.total)}` : 'Price to be confirmed'}
                {order.total > 0 && order.to_be_confirmed && <span className="font-normal text-gray-500"> plus items to be confirmed</span>}
              </p>
              <div className="flex flex-wrap gap-2">
                {order.items.some(i => i.digital) && <Link to="/shop/digital-library" className="rounded-lg border border-gray-300 px-3 py-2 text-sm font-semibold text-gray-700">Downloads</Link>}
                {ask && (
                  <a href={ask} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-2 rounded-lg bg-[#25D366] px-3 py-2 text-sm font-semibold text-white hover:bg-[#20bd5a]">
                    <MessageCircle className="h-4 w-4" /> Ask the store
                  </a>
                )}
              </div>
            </div>
          </li>
        );
      })}
    </ul>
  );
}
