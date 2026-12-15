import { useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { ArrowLeft, Loader, Store } from 'lucide-react';
import { brandProfileApi } from '../../../services/affiliateApi';
import SEO from '../../../components/SEO';
import StorefrontCard from '../../../components/shop/StorefrontCard';
import { PAGE_SIZE, previewImage, SHOP_ORIGIN, STORE_NAME } from '../../../config/store';

/** Every store with something on sale, the biggest first. */
export default function ShopStores() {
  const [searchParams, setSearchParams] = useSearchParams();
  const [stores, setStores] = useState(null);
  const [failed, setFailed] = useState(false);

  const load = () => {
    setFailed(false);
    brandProfileApi.listStorefronts()
      .then(r => setStores([...(r.data || [])].sort((a, b) =>
        b.product_count - a.product_count || (a.brand_name || '').localeCompare(b.brand_name || ''))))
      .catch(() => setFailed(true));
  };
  useEffect(load, []);

  const pages = Math.max(1, Math.ceil((stores?.length || 0) / PAGE_SIZE));
  const page = Math.min(pages, Math.max(1, parseInt(searchParams.get('page'), 10) || 1));
  const shown = (stores || []).slice((page - 1) * PAGE_SIZE, page * PAGE_SIZE);

  const go = (next) => {
    setSearchParams(next > 1 ? { page: String(next) } : {});
    window.scrollTo(0, 0);
  };

  const pageButton = 'px-4 py-2 border border-blue-300 text-blue-700 rounded-lg hover:bg-blue-50 font-medium text-sm disabled:opacity-40';

  return (
    <div className="min-h-screen bg-gray-50">
      <SEO
        title={`All stores — ${STORE_NAME}`}
        description={`Every store on ${STORE_NAME}. Browse their products and order on WhatsApp.`}
        type="website"
        image={previewImage('stores.png')}
        url={`${SHOP_ORIGIN}/shop/stores`}
      />
      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        <Link to="/shop" className="inline-flex items-center gap-1.5 text-sm text-blue-600 hover:text-blue-700 font-medium mb-4">
          <ArrowLeft className="w-4 h-4" /> Back to Shop
        </Link>
        <h1 className="text-2xl font-bold text-gray-900">Stores on {STORE_NAME}</h1>
        <p className="mt-1 mb-6 text-sm text-gray-600">
          {stores ? `${stores.length} store${stores.length === 1 ? '' : 's'}. ` : ''}Each store takes its own orders on WhatsApp.
        </p>

        {failed && (
          <div className="text-center py-24">
            <p className="text-gray-600 mb-4">The stores could not be loaded.</p>
            <button onClick={load} className={pageButton}>Try again</button>
          </div>
        )}

        {!failed && !stores && (
          <div className="flex items-center justify-center py-24">
            <Loader className="w-10 h-10 text-blue-600 animate-spin" />
          </div>
        )}

        {stores && stores.length === 0 && (
          <div className="text-center py-24">
            <Store className="w-16 h-16 text-gray-300 mx-auto mb-4" />
            <p className="text-gray-600">No stores have products on sale yet.</p>
          </div>
        )}

        {shown.length > 0 && (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-5 gap-4">
            {shown.map(store => <StorefrontCard key={store.id} store={store} />)}
          </div>
        )}

        {pages > 1 && (
          <nav className="flex items-center justify-center gap-4 mt-10" aria-label="Store pages">
            <button onClick={() => go(page - 1)} disabled={page === 1} className={pageButton}>Previous</button>
            <span className="text-sm text-gray-500">Page {page} of {pages}</span>
            <button onClick={() => go(page + 1)} disabled={page === pages} className={pageButton}>Next</button>
          </nav>
        )}
      </main>
    </div>
  );
}
