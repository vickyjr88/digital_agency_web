// The public shop is branded Volt254. The rest of the platform stays Dexter.
export const STORE_NAME = 'Volt254';
export const STORE_HANDLE = '@volt254';
export const STORE_WHATSAPP = import.meta.env.VITE_STORE_WHATSAPP || '+254727206415';
export const SHOP_ORIGIN = 'https://volt254.co.ke';

// volt254.co.ke (and the old shop. address) opens on the shop; other hosts keep the landing page.
export const isShopHost = /^(www\.)?volt254\.co\.ke$|^shop\./.test(window.location.hostname);

// A store's address. The slug reads well (/shop/store/drip-emporium); stores without one,
// and old links, use the id, which still opens the store and is redirected to the slug.
export const storeKey = (store) => store?.slug || store?.id || '';
export const storePath = (store) => `/shop/store/${encodeURIComponent(storeKey(store))}`;

// Link preview pictures (1200 x 630) drawn by the API and served at volt254.co.ke/og/.
export const previewImage = (path) => `${SHOP_ORIGIN}/og/${path}`;

// How many products or stores a shop page shows at a time.
export const PAGE_SIZE = 25;

// Car hire and short stays are Volt254 pages too, on any host.
export const TRAVEL_PATHS = ['/car-hire', '/stays'];

export const isShopPage = (pathname) =>
  isShopHost || pathname === '/shop' || pathname.startsWith('/shop/') || TRAVEL_PATHS.includes(pathname);

// One address for a page. Drops affiliate and ad parameters so shared links
// do not create extra copies in search.
export function canonicalUrl(pathname, search = '') {
  // The catalogue also shows on the Dexter host; its address for search is Volt254's.
  const catalogue = /^\/shop(\/?$|\/(p|store|i)\/)/.test(pathname) || TRAVEL_PATHS.includes(pathname);
  const origin = isShopHost || catalogue ? SHOP_ORIGIN : window.location.origin;
  const url = new URL(pathname || '/', origin);
  const params = new URLSearchParams(String(search).replace(/^\?/, ''));
  const category = params.get('cat');
  if (url.pathname === '/shop' && category && category !== 'all') {
    url.searchParams.set('cat', category);
  }
  return url.toString();
}
