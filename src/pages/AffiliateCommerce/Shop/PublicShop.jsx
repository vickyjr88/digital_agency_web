import { useState, useEffect, useRef } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import {
  Filter,
  Package,
  Tag,
  Loader,
  SlidersHorizontal,
  X,
  Store,
} from 'lucide-react';
import { productsApi, brandProfileApi, systemCategoriesApi } from '../../../services/affiliateApi';
import SEO from '../../../components/SEO';
import ProductCard from '../../../components/shop/ProductCard';
import ShopAnswers from '../../../components/shop/ShopAnswers';
import StorefrontCard from '../../../components/shop/StorefrontCard';
import SearchBox from '../../../components/shop/SearchBox';
import { SHOP_INTRO, shopGraph } from '../../../components/shop/shopFacts';
import { canonicalUrl, PAGE_SIZE, previewImage, SHOP_ORIGIN } from '../../../config/store';

// ── Main Component ────────────────────────────────────────────────────────────

export default function PublicShop() {
  const [searchParams, setSearchParams] = useSearchParams();

  const [products, setProducts] = useState([]);
  const [categories, setCategories] = useState([]);
  const [storefronts, setStorefronts] = useState([]);
  const [loading, setLoading] = useState(true);
  const [totalCount, setTotalCount] = useState(0);
  const [showFilters, setShowFilters] = useState(false);
  const [showStorefronts, setShowStorefronts] = useState(false);

  // Filter state — initialised from URL params so links are shareable
  const [search, setSearch] = useState(searchParams.get('q') || '');
  const [category, setCategory] = useState(searchParams.get('cat') || 'all');
  const [productType, setProductType] = useState(searchParams.get('type') || 'all'); // all | digital | physical
  const [sortBy, setSortBy] = useState(searchParams.get('sort') || 'newest');
  const [page, setPage] = useState(1);
  const firstLoad = loading && page === 1; // a new search, not "Load more"

  // Debounced search value
  const [debouncedSearch, setDebouncedSearch] = useState(search);
  useEffect(() => {
    const t = setTimeout(() => setDebouncedSearch(search), 350);
    return () => clearTimeout(t);
  }, [search]);

  // Load categories & storefronts once
  useEffect(() => {
    systemCategoriesApi.list('product').then(r => setCategories(r.data.map(c => c.name))).catch(() => {});
    brandProfileApi.listStorefronts().then(r => setStorefronts(r.data || [])).catch(() => {});
  }, []);

  // Load products whenever the filters or the page change. Page 1 replaces the
  // list; later pages are added to it ("Load more").
  const latestRequest = useRef(0);
  useEffect(() => {
    loadProducts();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [debouncedSearch, category, productType, sortBy, page]);

  // Keep the URL in step with the filters so links are shareable
  useEffect(() => {
    const params = {};
    if (debouncedSearch) params.q = debouncedSearch;
    if (category !== 'all') params.cat = category;
    if (productType !== 'all') params.type = productType;
    if (sortBy !== 'newest') params.sort = sortBy;
    setSearchParams(params, { replace: true });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [debouncedSearch, category, productType, sortBy]);

  const loadProducts = async () => {
    const request = ++latestRequest.current;
    try {
      setLoading(true);
      const params = {
        status: 'active',
        page,
        page_size: PAGE_SIZE,
        // While searching, the default order is the closest match first.
        sort: debouncedSearch && sortBy === 'newest' ? 'relevance' : sortBy,
      };
      if (debouncedSearch) params.search = debouncedSearch;
      if (category !== 'all') params.category = category;
      if (productType !== 'all') params.is_digital = productType === 'digital';

      const res = await productsApi.list(params);
      if (request !== latestRequest.current) return; // a newer search replaced this one
      const data = res.data || [];
      const total = parseInt(res.headers?.['x-total-count'], 10);

      setProducts(prev => {
        if (page === 1) return data;
        const seen = new Set(prev.map(p => p.id));
        return [...prev, ...data.filter(p => !seen.has(p.id))];
      });
      setTotalCount(Number.isNaN(total) ? data.length : total);
    } catch (err) {
      console.error('Failed to load products:', err);
    } finally {
      if (request === latestRequest.current) setLoading(false);
    }
  };

  const clearFilters = () => {
    setSearch('');
    setCategory('all');
    setProductType('all');
    setSortBy('newest');
    setPage(1);
  };

  const hasActiveFilters =
    debouncedSearch || category !== 'all' || productType !== 'all' || sortBy !== 'newest';

  return (
    <div className="min-h-screen bg-gray-50">
      <SEO
        title={category !== 'all' ? `${category} in Kenya | Volt254` : 'Volt254 — computers, phones and more in Kenya'}
        description={category !== 'all'
          ? `Browse ${category.toLowerCase()} on Volt254 in Kenya. Order on WhatsApp. Prices in KES. Delivery is confirmed in the chat.`
          : 'Order computers, phones, gadgets and e-books from Volt254 in Kenya. Prices in KES. Order on WhatsApp and the shop confirms delivery.'}
        keywords="Volt254, online shop Kenya, computers Kenya, laptops Kenya, smartphones Kenya, gadgets Kenya, order on WhatsApp, KES"
        type="website"
        image={category !== 'all' ? previewImage(`category/${encodeURIComponent(category)}.png`) : '/volt254-og.png'}
        url={canonicalUrl('/shop', searchParams.toString())}
        jsonLd={shopGraph(SHOP_ORIGIN, products)}
      />
      {/* ── Topbar ──────────────────────────────────────────────────────────── */}
      {/* The search row stays put under the top bar; categories and sorting scroll away. */}
      <header className="sticky top-16 z-40 bg-white border-b border-gray-200 shadow-sm">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between gap-4">
          <SearchBox
            id="shop-search"
            placeholder="Search the shop…"
            className="flex-1 max-w-xl"
            value={search}
            onChange={text => { setSearch(text); setPage(1); }}
            onCategory={name => { setSearch(''); setCategory(name); setPage(1); }}
            onSeeAll={() => { setCategory('all'); setProductType('all'); setPage(1); }}
          />

          {/* Storefronts & Filter toggles */}
          <div className="flex items-center gap-2">
            {storefronts.length > 0 && (
              <button
                onClick={() => setShowStorefronts(v => !v)}
                className={`hidden sm:flex items-center gap-1.5 text-sm border rounded-lg px-3 py-2 font-medium transition-colors ${
                  showStorefronts
                    ? 'bg-blue-50 border-blue-300 text-blue-700'
                    : 'border-gray-300 text-gray-600 hover:bg-gray-50'
                }`}
              >
                <Store className="w-4 h-4" />
                Brands
              </button>
            )}
            <button
              onClick={() => setShowFilters(v => !v)}
              className="md:hidden flex items-center gap-1 text-sm text-gray-600 border border-gray-300 rounded-lg px-3 py-2 hover:bg-gray-50"
            >
              <SlidersHorizontal className="w-4 h-4" />
              Filters
            </button>
          </div>
        </div>
      </header>

      {/* Category chips + filter row */}
      <div className={`${showFilters ? 'block max-md:sticky max-md:top-32 max-md:z-30' : 'hidden md:block'} border-b border-gray-200 bg-white`}>
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-2.5">
          {/* Category chips row */}
          <div className="flex items-center gap-2 overflow-x-auto pb-2 mb-2 scrollbar-hide">
            <Tag className="w-4 h-4 text-gray-400 shrink-0" />
            <Link
              to="/shop"
              onClick={() => { setCategory('all'); setPage(1); }}
              className={`whitespace-nowrap px-3.5 py-1.5 rounded-full text-sm font-medium transition-all ${
                category === 'all'
                  ? 'bg-blue-600 text-white shadow-md shadow-blue-200'
                  : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
              }`}
            >
              All Categories
            </Link>
            {categories.map(cat => (
              <Link
                key={cat}
                to={`/shop?cat=${encodeURIComponent(cat)}`}
                onClick={() => { setCategory(cat); setPage(1); }}
                className={`whitespace-nowrap px-3.5 py-1.5 rounded-full text-sm font-medium transition-all ${
                  category === cat
                    ? 'bg-blue-600 text-white shadow-md shadow-blue-200'
                    : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
                }`}
              >
                {cat}
              </Link>
            ))}
          </div>

          {/* Additional filters */}
          <div className="flex flex-wrap items-center gap-3">
            {/* Type */}
            <div className="flex items-center gap-2">
              <Filter className="w-4 h-4 text-gray-400" />
              <select
                value={productType}
                onChange={e => { setProductType(e.target.value); setPage(1); }}
                className="text-sm border border-gray-300 rounded-lg px-3 py-1.5 focus:ring-2 focus:ring-blue-500 focus:border-transparent"
              >
                <option value="all">All Types</option>
                <option value="digital">Digital only</option>
                <option value="physical">Physical only</option>
              </select>
            </div>

            {/* Sort */}
            <div className="flex items-center gap-2 ml-auto">
              <span className="text-sm text-gray-500">Sort:</span>
              <select
                value={sortBy}
                onChange={e => { setSortBy(e.target.value); setPage(1); }}
                className="text-sm border border-gray-300 rounded-lg px-3 py-1.5 focus:ring-2 focus:ring-blue-500 focus:border-transparent"
              >
                <option value="newest">{debouncedSearch ? 'Best match' : 'Newest'}</option>
                <option value="price_asc">Price: Low to High</option>
                <option value="price_desc">Price: High to Low</option>
              </select>
            </div>

            {/* Clear filters */}
            {hasActiveFilters && (
              <button
                onClick={clearFilters}
                className="flex items-center gap-1 text-sm text-red-600 hover:text-red-700 font-medium"
              >
                <X className="w-3 h-3" /> Clear
              </button>
            )}
          </div>
        </div>
      </div>

      {/* ── Body ────────────────────────────────────────────────────────────── */}
      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {/* Storefronts Section (collapsible) */}
        {showStorefronts && storefronts.length > 0 && (
          <div className="mb-8">
            <div className="flex items-center justify-between mb-4">
              <h2 className="text-lg font-bold text-gray-900 flex items-center gap-2">
                <Store className="w-5 h-5 text-blue-600" />
                Brand Storefronts
              </h2>
              <button
                onClick={() => setShowStorefronts(false)}
                className="text-sm text-gray-500 hover:text-gray-700"
              >
                Hide
              </button>
            </div>
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {storefronts.map(store => (
                <StorefrontCard key={store.id} store={store} />
              ))}
            </div>
          </div>
        )}

        {/* Page title row */}
        <div className="flex items-center justify-between mb-6">
          <div>
            <h1 className="text-2xl font-bold text-gray-900">
              {category === 'all' ? 'Shop computers, phones and more in Kenya' : `${category} in Kenya`}
            </h1>
            <p className="answer-lead mt-1 max-w-3xl text-sm leading-6 text-gray-600">{SHOP_INTRO}</p>
            {!firstLoad && (
              <p className="text-sm text-gray-500 mt-0.5">
                {totalCount} product{totalCount !== 1 ? 's' : ''} available
              </p>
            )}
          </div>
          {storefronts.length > 0 && (
            <Link to="/shop/stores" className="flex shrink-0 items-center gap-1.5 text-sm text-blue-600 hover:text-blue-700 font-medium">
              <Store className="w-4 h-4" />
              All stores ({storefronts.length})
            </Link>
          )}
        </div>

        {/* Loading */}
        {firstLoad && (
          <div className="flex items-center justify-center py-24">
            <Loader className="w-10 h-10 text-blue-600 animate-spin" />
          </div>
        )}

        {/* Empty state */}
        {!loading && products.length === 0 && (
          <div className="text-center py-24">
            <Package className="w-16 h-16 text-gray-300 mx-auto mb-4" />
            <h3 className="text-xl font-semibold text-gray-900 mb-2">No products found</h3>
            <p className="text-gray-500 mb-6">
              {hasActiveFilters
                ? 'Try adjusting your filters.'
                : 'Check back soon — new products are being added.'}
            </p>
            {hasActiveFilters && (
              <button
                onClick={clearFilters}
                className="px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 text-sm font-medium"
              >
                Clear Filters
              </button>
            )}
          </div>
        )}

        {/* Product grid */}
        {!firstLoad && products.length > 0 && (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-5 gap-5">
            {products.map(product => (
              <ProductCard key={product.id} product={product} />
            ))}
          </div>
        )}

        {/* Simple load-more (pagination) */}
        {!firstLoad && products.length > 0 && products.length < totalCount && (
          <div className="flex flex-col items-center gap-2 mt-10">
            <p className="text-sm text-gray-500">Showing {products.length} of {totalCount}</p>
            <button
              onClick={() => setPage(p => p + 1)}
              disabled={loading}
              className="px-6 py-2 border border-blue-300 text-blue-700 rounded-lg hover:bg-blue-50 font-medium text-sm disabled:opacity-60"
            >
              {loading ? 'Loading…' : 'Load more'}
            </button>
          </div>
        )}

        <ShopAnswers />
      </main>

    </div>
  );
}
