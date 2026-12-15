import { useEffect, useState } from 'react';
import { Link, Navigate } from 'react-router-dom';
import { CheckCircle, Circle, ClipboardCheck, ExternalLink, Loader, Package, PlusCircle, Settings } from 'lucide-react';
import { useMe } from '../../context/MeContext';
import { ordersApi } from '../../services/affiliateApi';
import ShopLink from '../../components/account/ShopLink';
import { storePath, storeKey } from '../../config/store';

const card = 'rounded-xl border border-gray-200 bg-white p-5';
const action = 'flex items-center gap-3 rounded-xl border border-gray-200 bg-white p-4 text-sm font-semibold text-gray-900 hover:border-blue-500';

/** The seller's front page: what is waiting, what is left to set up, and the way to share the shop. */
export default function SellHome() {
  const { me } = useMe();
  const [orders, setOrders] = useState([]);
  useEffect(() => { ordersApi.getBrandOrders(null).then(r => setOrders(r.data)).catch(() => {}); }, []);

  if (!me) return <Loader className="h-8 w-8 animate-spin text-blue-600" />;
  if (!me.shops.length) return <Navigate to="/start/sell" replace />;

  const products = me.shops.reduce((n, s) => n + s.products, 0);
  const waiting = me.shops.reduce((n, s) => n + s.open_orders, 0);
  const steps = [
    [true, 'Open your shop', '/affiliate/brand-profile'],
    [products > 0, 'Add your first product', '/affiliate/products/create'],
    [products >= 5, 'Have at least five products', '/affiliate/products/create'],
  ];

  return (
    <div className="mx-auto max-w-5xl space-y-6">
      <h1 className="text-2xl font-bold text-gray-900">My shop</h1>

      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        <Link to="/affiliate/orders" className={action}><ClipboardCheck className="h-5 w-5 text-blue-600" /> {waiting} order{waiting === 1 ? '' : 's'} waiting</Link>
        <Link to="/affiliate/products" className={action}><Package className="h-5 w-5 text-blue-600" /> {products} product{products === 1 ? '' : 's'}</Link>
        <Link to="/affiliate/products/create" className={action}><PlusCircle className="h-5 w-5 text-blue-600" /> Add a product</Link>
        <Link to="/affiliate/brand-profile" className={action}><Settings className="h-5 w-5 text-blue-600" /> Shop details</Link>
      </div>

      {products < 5 && (
        <section className={card}>
          <h2 className="mb-3 text-lg font-bold text-gray-900">Get your shop ready</h2>
          <ul className="space-y-2">
            {steps.map(([done, label, to]) => (
              <li key={label}>
                <Link to={to} className="flex items-center gap-2 text-sm text-gray-800 hover:text-blue-700">
                  {done ? <CheckCircle className="h-5 w-5 text-green-600" /> : <Circle className="h-5 w-5 text-gray-300" />}
                  <span className={done ? 'text-gray-500 line-through' : 'font-medium'}>{label}</span>
                </Link>
              </li>
            ))}
          </ul>
        </section>
      )}

      {me.shops.map(shop => (
        <section key={shop.id} className={card}>
          <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
            <h2 className="text-lg font-bold text-gray-900">{shop.name}</h2>
            <Link to={storePath(shop)} className="inline-flex items-center gap-1 text-sm font-semibold text-blue-600">View shop <ExternalLink className="h-4 w-4" /></Link>
          </div>
          <ShopLink shopId={storeKey(shop)} name={shop.name} />
        </section>
      ))}

      {orders.length > 0 && (
        <section className={card}>
          <div className="mb-3 flex items-baseline justify-between">
            <h2 className="text-lg font-bold text-gray-900">Latest orders</h2>
            <Link to="/affiliate/orders" className="text-sm font-semibold text-blue-600">Manage orders</Link>
          </div>
          <ul className="divide-y divide-gray-100">
            {orders.slice(0, 5).map(o => (
              <li key={o.id} className="flex items-center justify-between gap-3 py-2 text-sm">
                <span className="min-w-0 truncate"><span className="font-mono text-gray-500">{o.order_number}</span> · {o.customer_name}</span>
                <span className="shrink-0 capitalize text-gray-600">{String(o.status).replace('_', ' ')}</span>
              </li>
            ))}
          </ul>
        </section>
      )}
    </div>
  );
}
