import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowRight, CheckCircle, X } from 'lucide-react';
import { api } from '../../services/api';
import { useAuth } from '../../context/AuthContext';
import { can } from '../../lib/access';

const GUIDE_KEY = 'volt254_admin_guide_done';

// First steps for someone new to the team, limited to what their role can open.
const GUIDE = [
  ['orders', '/admin/commerce?status=pending', 'Work through new orders', 'Set any missing price, mark the buyer contacted, then fulfilled.'],
  ['catalogue', '/admin/products', 'Keep products tidy', 'Clear photos, correct prices and the right category.'],
  ['users', '/admin/brands', 'Look after the shops', 'See who is selling and which shops are still empty.'],
  ['catalogue', '/admin/status-kit', 'Bring shoppers in', 'Share the daily status kit; set up social posting and ad feeds.'],
  ['money', '/admin/withdrawals', 'Pay people', 'Check withdrawal requests and payments.'],
  ['team', '/admin/team', 'Add your team', 'Give each person only the role they need.'],
];

const card = 'rounded-xl border border-gray-200 bg-white p-4';
const money = value => (value ? `KES ${value.toLocaleString()}` : 'To be priced');

function Guide({ user }) {
  const [hidden, setHidden] = useState(() => localStorage.getItem(GUIDE_KEY) === '1');
  const steps = GUIDE.filter(([area]) => can(user, area));
  const set = done => { localStorage.setItem(GUIDE_KEY, done ? '1' : '0'); setHidden(done); };

  if (hidden) return <button type="button" onClick={() => set(false)} className="text-sm font-semibold text-indigo-600">Show the getting started guide</button>;
  return (
    <section className={card} aria-label="Getting started">
      <div className="flex items-start justify-between gap-3">
        <h2 className="text-lg font-bold text-gray-900">Getting started</h2>
        <button type="button" onClick={() => set(true)} aria-label="Hide the guide" className="rounded p-1 text-gray-400 hover:bg-gray-100"><X size={18} /></button>
      </div>
      <ol className="mt-2 grid gap-2 md:grid-cols-2">
        {steps.map(([, to, title, text], i) => (
          <li key={title}>
            <Link to={to} className="flex h-full gap-3 rounded-lg border border-gray-100 p-3 hover:border-indigo-400">
              <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-indigo-50 text-xs font-bold text-indigo-700">{i + 1}</span>
              <span><span className="block text-sm font-semibold text-gray-900">{title}</span><span className="block text-sm text-gray-500">{text}</span></span>
            </Link>
          </li>
        ))}
      </ol>
    </section>
  );
}

/** Orders, products and shops: what to look at first. */
export default function ShopOverview() {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [failed, setFailed] = useState(false);
  useEffect(() => { api.request('/admin/shop-overview').then(setData).catch(() => setFailed(true)); }, []);

  const tiles = data ? [
    ['Orders to handle', data.orders_waiting, '/admin/commerce?status=pending', 'orders'],
    ['Items with no price', data.items_without_price, '/admin/commerce?status=pending', 'orders'],
    ['Orders in 7 days', data.orders_this_week, '/admin/commerce', 'orders'],
    ['Live products', data.products_live, '/admin/products', 'catalogue'],
    ['Shops', data.shops, '/admin/brands', 'users'],
    ['New accounts in 7 days', data.new_accounts_this_week, '/admin/users', 'users'],
  ] : [];

  const todo = data ? [
    data.orders_waiting && can(user, 'orders') && [`${data.orders_waiting} order${data.orders_waiting === 1 ? ' is' : 's are'} waiting`, '/admin/commerce?status=pending'],
    data.products_without_price && can(user, 'catalogue') && [`${data.products_without_price} live product${data.products_without_price === 1 ? ' has' : 's have'} no price, so shoppers must ask`, '/admin/products'],
    data.empty_shops.length && can(user, 'users') && [`${data.empty_shops.length} shop${data.empty_shops.length === 1 ? ' has' : 's have'} nothing for sale: ${data.empty_shops.slice(0, 3).map(s => s.name).join(', ')}${data.empty_shops.length > 3 ? '…' : ''}`, '/admin/brands'],
  ].filter(Boolean) : [];

  return (
    <div className="space-y-4">
      <Guide user={user} />
      {failed && <p className="text-sm text-gray-600">The shop summary could not be loaded.</p>}
      {data && (
        <>
          <div className="grid grid-cols-2 gap-3 lg:grid-cols-3">
            {tiles.map(([label, value, to, area]) => {
              const body = <><span className="block text-2xl font-bold text-gray-900">{value.toLocaleString()}</span><span className="block text-sm text-gray-500">{label}</span></>;
              return can(user, area)
                ? <Link key={label} to={to} className={`${card} hover:border-indigo-400`}>{body}</Link>
                : <div key={label} className={card}>{body}</div>;
            })}
          </div>

          <section className={card} aria-label="Needs attention">
            <h2 className="mb-2 text-lg font-bold text-gray-900">Needs attention</h2>
            {todo.length === 0 ? (
              <p className="flex items-center gap-2 text-sm text-gray-600"><CheckCircle size={18} className="text-green-600" /> Nothing is waiting.</p>
            ) : (
              <ul className="divide-y divide-gray-100">
                {todo.map(([text, to]) => (
                  <li key={text}><Link to={to} className="flex items-center justify-between gap-3 py-2 text-sm font-medium text-gray-800 hover:text-indigo-700">{text} <ArrowRight size={16} className="shrink-0" /></Link></li>
                ))}
              </ul>
            )}
          </section>

          {data.latest_orders.length > 0 && (
            <section className={card} aria-label="Latest orders">
              <div className="mb-2 flex items-baseline justify-between">
                <h2 className="text-lg font-bold text-gray-900">Latest orders</h2>
                <Link to="/admin/commerce" className="text-sm font-semibold text-indigo-600">All orders</Link>
              </div>
              <ul className="divide-y divide-gray-100">
                {data.latest_orders.map(order => (
                  <li key={`${order.reference}-${order.store}`} className="flex flex-wrap items-center justify-between gap-2 py-2 text-sm">
                    <span className="min-w-0">
                      <span className="font-mono text-gray-500">{order.reference}</span> · <span className="font-medium text-gray-900">{order.customer}</span>
                      <span className="block text-xs text-gray-500">{order.store} · {order.items} item{order.items === 1 ? '' : 's'} · {new Date(order.created_at).toLocaleDateString('en-KE', { day: 'numeric', month: 'short' })}</span>
                    </span>
                    <span className="text-right">
                      <span className="block font-semibold text-gray-900">{money(order.total)}</span>
                      <span className="block text-xs capitalize text-gray-500">{order.status.replace('_', ' ')}</span>
                    </span>
                  </li>
                ))}
              </ul>
            </section>
          )}
        </>
      )}
    </div>
  );
}
