// Refresh the static sitemap and llms.txt used when the shop API is down.
// Failure leaves the committed fallbacks in place so the image still builds.
const api = (process.env.VITE_API_URL || 'https://dexter-api.vitaldigitalmedia.net/api').replace(/\/$/, '');
const origin = 'https://volt254.co.ke';

async function products() {
  const rows = [];
  for (let page = 1; page < 30; page += 1) {
    const response = await fetch(`${api}/products/?status=active&page=${page}&page_size=100`);
    if (!response.ok) throw new Error(`products ${response.status}`);
    const batch = await response.json();
    rows.push(...batch);
    if (batch.length < 100) break;
  }
  return rows;
}

function escapeXml(value) {
  return String(value).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

function plain(text, limit) {
  const clean = String(text || '').replace(/\s+/g, ' ').trim();
  if (clean.length <= limit) return clean;
  const cut = clean.slice(0, limit);
  const space = cut.lastIndexOf(' ');
  return `${(space > limit * 0.6 ? cut.slice(0, space) : cut).replace(/[.,;:–—-]+$/, '')}…`;
}

function priceLine(product) {
  if (product.call_to_order || product.price == null) return 'Price on request';
  const amount = Number(product.price);
  return `KES ${Number.isInteger(amount) ? amount.toLocaleString('en-KE') : amount.toLocaleString('en-KE', { minimumFractionDigits: 2 })}`;
}

const list = await products();
const categories = [...new Set(list.map((product) => product.category).filter(Boolean))].sort();
const urls = [
  `${origin}/shop`,
  ...categories.map((category) => `${origin}/shop?cat=${encodeURIComponent(category)}`),
  ...list.map((product) => `${origin}/shop/p/${encodeURIComponent(product.slug)}`),
  `${origin}/privacy`,
  `${origin}/terms`,
];
const sitemap = [
  '<?xml version="1.0" encoding="UTF-8"?>',
  '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
  ...urls.map((loc) => `<url><loc>${escapeXml(loc)}</loc><changefreq>weekly</changefreq></url>`),
  '</urlset>',
  '',
].join('\n');

const lines = [
  '# Volt254',
  '',
  '> Volt254 is an online shop for Kenya. You browse products at volt254.co.ke and order on WhatsApp. The shop confirms the price and delivery in the chat. Prices are in Kenyan shillings (KES).',
  '',
  `Categories: ${categories.join(', ')}.`,
  '',
  '## Products',
  ...list.map((product) => `- [${product.name}](${origin}/shop/p/${encodeURIComponent(product.slug)}): ${product.category}. ${priceLine(product)}. ${plain(product.description, 160)}`),
  '',
];

const { writeFile } = await import('node:fs/promises');
await writeFile(new URL('../public/sitemap-fallback.xml', import.meta.url), sitemap);
await writeFile(new URL('../public/llms-full-fallback.txt', import.meta.url), `${lines.join('\n')}\n`);
console.log(`Wrote SEO fallbacks for ${list.length} products`);
