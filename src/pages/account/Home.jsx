import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowRight, Download, Heart, Megaphone, Rocket, ShoppingBag, Store } from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { useMe } from '../../context/MeContext';
import { useWishlist } from '../../context/WishlistContext';
import { meApi, productsApi } from '../../services/affiliateApi';
import OrderList from '../../components/account/OrderList';
import { ConfirmEmailBanner } from '../../components/account/ConfirmEmail';
import ProductCard from '../../components/shop/ProductCard';

const card = 'rounded-xl border border-gray-200 bg-white p-5';
const button = 'inline-flex items-center gap-2 rounded-lg bg-blue-600 px-4 py-2 text-sm font-semibold text-white hover:bg-blue-700';
const quiet = 'inline-flex items-center gap-2 rounded-lg border border-gray-300 px-4 py-2 text-sm font-semibold text-gray-700 hover:border-blue-500';

/** Where everyone lands after signing in: shopping first, then whatever they sell or promote. */
export default function Home() {
  const { user } = useAuth();
  const { me, refresh } = useMe();
  const { count } = useWishlist();
  const [orders, setOrders] = useState([]);
  const [fresh, setFresh] = useState([]);

  useEffect(() => {
    meApi.myOrders().then(r => setOrders(r.data)).catch(() => {});
    productsApi.list({ page_size: 10 }).then(r => setFresh(r.data)).catch(() => {});
  }, []);

  const first = (user?.name || '').split(' ')[0];
  const dismiss = () => meApi.saveDetails({ onboarded: true }).then(refresh).catch(() => {});

  return (
    <div className="mx-auto max-w-6xl space-y-8">
      <header>
        <h1 className="text-2xl font-bold text-gray-900">{first ? `Hello, ${first}` : 'Hello'}</h1>
        <nav aria-label="Shortcuts" className="mt-3 flex flex-wrap gap-2">
          <Link to="/shop" className={button}><ShoppingBag className="h-4 w-4" /> Browse the shop</Link>
          <Link to="/shop/stores" className={quiet}><Store className="h-4 w-4" /> Stores</Link>
          <Link to="/shop/wishlist" className={quiet}><Heart className="h-4 w-4" /> Wishlist ({count})</Link>
          <Link to="/shop/digital-library" className={quiet}><Download className="h-4 w-4" /> Downloads</Link>
        </nav>
      </header>

      {me && !me.details.onboarded && (
        <div className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-blue-200 bg-blue-50 p-4">
          <p className="text-sm font-medium text-gray-900">Take a minute to set up your account: delivery details, and selling if you want it.</p>
          <span className="flex gap-2">
            <Link to="/welcome" className={button}>Set up</Link>
            <button type="button" onClick={dismiss} className="text-sm font-semibold text-gray-600">Not now</button>
          </span>
        </div>
      )}

      <ConfirmEmailBanner />

      {orders.length > 0 && (
        <section aria-label="Your recent orders">
          <div className="mb-3 flex items-baseline justify-between">
            <h2 className="text-lg font-bold text-gray-900">Your recent orders</h2>
            <Link to="/account/orders" className="text-sm font-semibold text-blue-600">All orders</Link>
          </div>
          <OrderList orders={orders.slice(0, 2)} />
        </section>
      )}

      {me && (
        <section className="grid gap-4 md:grid-cols-2" aria-label="Selling and earning">
          {me.shops.length === 0 ? (
            <div className={card}>
              <Rocket className="h-6 w-6 text-blue-600" />
              <h2 className="mt-2 text-lg font-bold text-gray-900">Sell on Volt254</h2>
              <p className="mt-1 mb-4 text-sm text-gray-600">Open your own shop. Buyers order straight to your WhatsApp.</p>
              <Link to="/start/sell" className={button}>Set up my shop <ArrowRight className="h-4 w-4" /></Link>
            </div>
          ) : me.shops.map(shop => (
            <div key={shop.id} className={card}>
              <Store className="h-6 w-6 text-blue-600" />
              <h2 className="mt-2 text-lg font-bold text-gray-900">{shop.name}</h2>
              <p className="mt-1 mb-4 text-sm text-gray-600">
                {shop.products} product{shop.products === 1 ? '' : 's'} · {shop.open_orders} order{shop.open_orders === 1 ? '' : 's'} waiting
              </p>
              <span className="flex flex-wrap gap-2">
                <Link to="/sell" className={button}>Manage my shop</Link>
                <Link to="/affiliate/products/create" className={quiet}>Add a product</Link>
              </span>
            </div>
          ))}
          <div className={card}>
            <Megaphone className="h-6 w-6 text-blue-600" />
            <h2 className="mt-2 text-lg font-bold text-gray-900">{me.creator ? 'Promote & earn' : 'Earn by sharing products'}</h2>
            <p className="mt-1 mb-4 text-sm text-gray-600">
              {me.creator ? 'Your links, earnings and campaigns.' : 'Get your own link to products and earn when someone buys through it.'}
            </p>
            {me.creator
              ? <span className="flex flex-wrap gap-2"><Link to="/affiliate/my-dashboard" className={button}>My performance</Link><Link to="/affiliate/marketplace" className={quiet}>Find products</Link></span>
              : <Link to="/start/earn" className={quiet}>Become a creator <ArrowRight className="h-4 w-4" /></Link>}
          </div>
        </section>
      )}

      {fresh.length > 0 && (
        <section aria-label="New in the shop">
          <div className="mb-3 flex items-baseline justify-between">
            <h2 className="text-lg font-bold text-gray-900">New in the shop</h2>
            <Link to="/shop" className="text-sm font-semibold text-blue-600">See everything</Link>
          </div>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 2xl:grid-cols-5">
            {fresh.map(product => <ProductCard key={product.id} product={product} />)}
          </div>
        </section>
      )}
    </div>
  );
}
