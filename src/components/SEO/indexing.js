import { isShopHost } from '../../config/store';

const PRIVATE = /^\/(admin|dashboard|login|signup|forgot-password|api|affiliate|wallet|campaigns|billing|profile|trends|my-brands|marketplace|home|account|sell|start|welcome|payment-methods)(\/|$)/;
const PRIVATE_INFLUENCER = /^\/influencer\/(dashboard|onboarding|packages|profile)(\/|$)/;
const PRIVATE_SHOP = /^\/shop\/(payment|digital-library|wishlist)(\/|$)/;

const SNIPPET = 'index, follow, max-image-preview:large, max-snippet:-1, max-video-preview:-1';

// What search and answer engines should do with this address.
export function robotsFor(pathname, search = '') {
  if (PRIVATE.test(pathname) || PRIVATE_INFLUENCER.test(pathname) || PRIVATE_SHOP.test(pathname)) {
    return 'noindex, nofollow';
  }
  const params = new URLSearchParams(String(search).replace(/^\?/, ''));
  const narrowed = params.has('q') || params.has('sort') || params.has('type');
  // The travel pages index only unfiltered: each filter or page is a copy of the same list.
  if (pathname === '/car-hire' || pathname === '/stays') {
    return [...params.keys()].some((key) => !key.startsWith('utm_') && key !== 'ref') ? 'noindex, follow' : SNIPPET;
  }
  const catalogue = pathname === '/'
    || pathname === '/shop'
    || /^\/shop\/(p|store|i)\//.test(pathname)
    || pathname === '/privacy'
    || pathname === '/delete-data'
    || pathname === '/terms';

  if (isShopHost && !catalogue) return 'noindex, follow';
  if ((pathname === '/shop' || pathname === '/') && narrowed) return 'noindex, follow';
  if (isShopHost && catalogue) return SNIPPET;
  return 'index, follow';
}
