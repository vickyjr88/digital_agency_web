// The public shop is branded Store254. The rest of the platform stays Dexter.
export const STORE_NAME = 'Store254';
export const STORE_WHATSAPP = import.meta.env.VITE_STORE_WHATSAPP || '+254727206415';

// shop.vitaldigitalmedia.net opens on the shop; other hosts keep the landing page.
export const isShopHost = window.location.hostname.startsWith('shop.');

export const isShopPage = (pathname) =>
  isShopHost || pathname === '/shop' || pathname.startsWith('/shop/');
