// Shop events for Google Analytics. window.dataLayer only exists where a Google tag
// was loaded (see index.html: Volt254's Tag Manager on the shop hosts, Dexter's own
// GA4 tag on dexter.vitaldigitalmedia.net), so this does nothing elsewhere. Each host's
// events go to its own property. No names or phone numbers are ever sent.
import { record } from './shopEvents';

const DEXTER_HOST = 'dexter.vitaldigitalmedia.net';
const GA_ID = typeof window !== 'undefined' && window.location.hostname === DEXTER_HOST
  ? 'G-FN1GXF8DNW'
  : 'G-4DPGTJQK2Q';

function gtag() {
  // Tag Manager's Google tag reads these commands only as an arguments object.
  window.dataLayer.push(arguments); // eslint-disable-line prefer-rest-params
}

export function track(name, params = {}) {
  if (!window.dataLayer) return;
  gtag('event', name, { ...params, send_to: GA_ID });
  if (params.items) pushCatalogEvent(name, params);
}

// For ad pixels set up in Tag Manager: catalog_view_item, catalog_add_to_cart and
// catalog_whatsapp_order carry the same product ids as the feeds, so dynamic ads can match them.
function pushCatalogEvent(name, { items, value }) {
  window.dataLayer.push({
    event: `catalog_${name}`,
    content_type: 'product',
    content_ids: items.map((i) => i.item_id),
    contents: items.map((i) => ({ id: i.item_id, quantity: i.quantity, item_price: i.price })),
    value,
    currency: 'KES',
  });
}

export const gaItem = (item, quantity = item.quantity || 1) => ({
  item_id: item.product_id,
  item_name: item.name,
  item_brand: item.brand_name || undefined,
  price: item.price ?? undefined,
  quantity,
});

export const gaValue = (items) => ({
  currency: 'KES',
  value: items.reduce((sum, i) => sum + (i.price ?? 0) * (i.quantity || 1), 0),
});

// Every WhatsApp link on a shop page. Buttons that are not links call track() themselves.
document.addEventListener('click', (event) => {
  const link = event.target.closest?.('a[href^="https://wa.me/"]');
  if (!link || !window.location.pathname.startsWith('/shop')) return;
  track('whatsapp_click', {
    button: link.dataset.wa || 'chat',
    item_name: link.dataset.item,
    page_path: window.location.pathname,
  });
  record('whatsapp', {
    detail: link.dataset.wa || 'chat',
    product_id: link.dataset.product,
    brand_profile_id: link.dataset.store,
  });
}, true);
