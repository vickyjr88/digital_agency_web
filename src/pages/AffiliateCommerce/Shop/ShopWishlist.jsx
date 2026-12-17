import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Heart, Loader } from 'lucide-react';
import { productsApi } from '../../../services/affiliateApi';
import SEO from '../../../components/SEO';
import ProductCard from '../../../components/shop/ProductCard';
import { useWishlist } from '../../../context/WishlistContext';
import { PAGE_SIZE, STORE_NAME } from '../../../config/store';

/** What this shopper saved, with today's price for each. */
export default function ShopWishlist() {
  const { items, remove, onAccount } = useWishlist();
  const [found, setFound] = useState({}); // product id -> current listing, or null if no longer sold
  const [failed, setFailed] = useState(false);
  const [shown, setShown] = useState(PAGE_SIZE);

  const missing = items.slice(0, shown).map(i => i.product_id).filter(id => !(id in found)).join(',');
  const load = () => {
    if (!missing) return;
    setFailed(false);
    const ids = missing.split(',');
    productsApi.list({ ids: missing, page_size: ids.length })
      .then(r => {
        const byId = Object.fromEntries((r.data || []).map(p => [p.id, p]));
        setFound(current => ({ ...current, ...Object.fromEntries(ids.map(id => [id, byId[id] || null])) }));
      })
      .catch(() => setFailed(true));
  };
  useEffect(load, [missing]); // eslint-disable-line react-hooks/exhaustive-deps

  const visible = items.slice(0, shown);

  return (
    <div className="min-h-screen bg-gray-50">
      <SEO title={`Your wishlist — ${STORE_NAME}`} description={`The products you saved on ${STORE_NAME}.`} type="website" />
      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        <Link to="/shop" className="inline-flex items-center gap-1.5 text-sm text-blue-600 hover:text-blue-700 font-medium mb-4">
          <ArrowLeft className="w-4 h-4" /> Back to Shop
        </Link>
        <h1 className="text-2xl font-bold text-gray-900">Your wishlist</h1>
        <p className="mt-1 mb-6 text-sm text-gray-600">
          {items.length ? `${items.length} saved. ` : ''}
          {onAccount ? (
            'Kept on your account, so it is there on every device you sign in on.'
          ) : (
            <>
              Saved on this device, so no account is needed.{' '}
              <Link to="/login" state={{ from: '/shop/wishlist' }} className="font-semibold text-blue-600 hover:text-blue-700">
                Sign in
              </Link>{' '}
              to keep it on every device.
            </>
          )}
        </p>

        {items.length === 0 && (
          <div className="text-center py-20">
            <Heart className="w-16 h-16 text-gray-300 mx-auto mb-4" />
            <p className="text-gray-600 mb-6">Tap the heart on a product to keep it here.</p>
            <Link to="/shop" className="px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 text-sm font-medium">Browse the shop</Link>
          </div>
        )}

        {failed && (
          <p className="mb-6 text-sm text-gray-600">
            Some products could not be loaded. <button onClick={load} className="font-semibold text-blue-600 underline">Try again</button>
          </p>
        )}

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-5 gap-5">
          {visible.map(item => {
            const product = found[item.product_id];
            if (product) return <ProductCard key={item.product_id} product={{ ...product, affiliate_code: item.affiliate_code }} />;
            return (
              <div key={item.product_id} className="flex flex-col items-center justify-center gap-3 rounded-xl border border-gray-100 bg-white p-6 text-center min-h-[16rem]">
                {product === null ? (
                  <>
                    <p className="font-semibold text-gray-900">{item.name}</p>
                    <p className="text-sm text-gray-500">No longer listed.</p>
                    <button onClick={() => remove(item.product_id)} className="text-sm font-semibold text-red-600">Remove</button>
                  </>
                ) : (
                  <Loader className="w-8 h-8 text-blue-600 animate-spin" />
                )}
              </div>
            );
          })}
        </div>

        {items.length > shown && (
          <div className="mt-10 text-center">
            <button onClick={() => setShown(n => n + PAGE_SIZE)} className="px-6 py-2 border border-blue-300 text-blue-700 rounded-lg hover:bg-blue-50 font-medium text-sm">
              Load more
            </button>
          </div>
        )}
      </main>
    </div>
  );
}
