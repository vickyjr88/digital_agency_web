// The public shop is branded Volt254. The rest of the platform stays Dexter.
export const STORE_NAME = 'Volt254';
export const STORE_HANDLE = '@volt254';
export const STORE_WHATSAPP = import.meta.env.VITE_STORE_WHATSAPP || '+254727206415';

// volt254.co.ke (and the old shop. address) opens on the shop; other hosts keep the landing page.
export const isShopHost = /^(www\.)?volt254\.co\.ke$|^shop\./.test(window.location.hostname);

export const isShopPage = (pathname) =>
  isShopHost || pathname === '/shop' || pathname.startsWith('/shop/');
