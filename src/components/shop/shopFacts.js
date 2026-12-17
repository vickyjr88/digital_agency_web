// Facts answer engines can quote. Keep the wording in sync with
// backend_dexter/routers/seo.py (SHOP_INTRO and FAQS).

export const SHOP_INTRO =
  'Volt254 is an online shop for Kenya. You browse products at volt254.co.ke and order on WhatsApp. The shop confirms the price and delivery in the chat. Prices are in Kenyan shillings (KES).';

export const SHOP_FAQS = [
  {
    question: 'What is Volt254?',
    answer: SHOP_INTRO,
  },
  {
    question: 'What can I buy on Volt254?',
    answer:
      'Volt254 lists computers and laptops, smartphones and gadgets, clothing and accessories, and e-books and guides. Some items show a price in KES. Others say price on request, and the shop confirms the latest price on a call or on WhatsApp before you order.',
  },
  {
    question: 'How do I order on Volt254?',
    answer:
      'Open the product and tap Order on WhatsApp, or add it to the cart and send the order on WhatsApp. For an item with no public price, tap Inquire on WhatsApp. Digital products are bought on the product page. WhatsApp is there if you have a question.',
  },
  {
    question: 'How much does Volt254 delivery cost?',
    answer: 'Delivery cost is confirmed in the WhatsApp chat. It depends on the item and your town in Kenya.',
  },
  {
    question: 'What currency does Volt254 use?',
    answer: 'Volt254 prices are in Kenyan shillings, written as KES.',
  },
];

export const INDEX_ROBOTS = 'index, follow, max-image-preview:large, max-snippet:-1, max-video-preview:-1';

export function jsonLdScript(data) {
  return JSON.stringify(data).replace(/</g, '\\u003c').replace(/&/g, '\\u0026');
}

export function schemaPrice(value) {
  const amount = Number(value);
  if (!Number.isFinite(amount)) return null;
  return amount.toFixed(2);
}

export function shopGraph(origin, products) {
  return {
    '@context': 'https://schema.org',
    '@graph': [
      {
        '@type': 'OnlineStore',
        '@id': `${origin}/shop#store`,
        name: 'Volt254',
        url: `${origin}/shop`,
        description: SHOP_INTRO,
        telephone: '+254727206415',
        currenciesAccepted: 'KES',
        areaServed: { '@type': 'Country', name: 'Kenya' },
        logo: `${origin}/volt254.svg`,
        image: `${origin}/volt254-og.png`,
        address: { '@type': 'PostalAddress', addressCountry: 'KE' },
      },
      {
        '@type': 'WebSite',
        '@id': `${origin}/shop#website`,
        name: 'Volt254',
        url: `${origin}/shop`,
        inLanguage: 'en-KE',
        publisher: { '@id': `${origin}/shop#store` },
        potentialAction: {
          '@type': 'SearchAction',
          target: `${origin}/shop?q={search_term_string}`,
          'query-input': 'required name=search_term_string',
        },
      },
      {
        '@type': 'FAQPage',
        mainEntity: SHOP_FAQS.map(({ question, answer }) => ({
          '@type': 'Question',
          name: question,
          acceptedAnswer: { '@type': 'Answer', text: answer },
        })),
        speakable: { '@type': 'SpeakableSpecification', cssSelector: ['.answer-lead', '.faq-answer'] },
      },
      {
        '@type': 'ItemList',
        name: 'Volt254 products',
        itemListElement: products.slice(0, 18).map((product, index) => ({
          '@type': 'ListItem',
          position: index + 1,
          url: `${origin}/shop/p/${product.slug}`,
          name: product.name,
        })),
      },
    ],
  };
}

export function productGraph(origin, product) {
  const url = `${origin}/shop/p/${product.slug}`;
  const images = [product.thumbnail, ...(product.images || [])].filter((image) => typeof image === 'string' && image.startsWith('http'));
  const node = {
    '@type': 'Product',
    '@id': url,
    name: product.name,
    description: (product.description || product.name).replace(/\s+/g, ' ').trim().slice(0, 5000),
    url,
    sku: product.id,
    category: product.category,
    brand: { '@type': 'Brand', name: product.brand_name || 'Volt254' },
    image: images.length ? images : [`${origin}/volt254-og.png`],
  };
  // No price means price on request: Number(null) is 0, so test for a missing price first rather than claim KES 0.
  const price = product.price == null || product.price === '' ? null : schemaPrice(product.price);
  if (price && !product.call_to_order) {
    node.offers = {
      '@type': 'Offer',
      url,
      // The shop sells in Kenyan shillings only.
      priceCurrency: 'KES',
      price,
      availability: product.in_stock === false ? 'https://schema.org/OutOfStock' : 'https://schema.org/InStock',
      seller: { '@id': `${origin}/shop#store` },
      areaServed: 'KE',
    };
  }
  const breadcrumbs = {
    '@type': 'BreadcrumbList',
    itemListElement: [
      { '@type': 'ListItem', position: 1, name: 'Shop', item: `${origin}/shop` },
      { '@type': 'ListItem', position: 2, name: product.category, item: `${origin}/shop?cat=${encodeURIComponent(product.category)}` },
      { '@type': 'ListItem', position: 3, name: product.name, item: url },
    ],
  };
  // Google treats a Product with no offers, review or aggregateRating as a critical error (Search Console,
  // volt254.co.ke, 14 Dec 2026). The shop has no product reviews, so a price-on-request product gets the
  // breadcrumb only. Matches the crawler HTML the API serves (routers/seo.py product_graph).
  return {
    '@context': 'https://schema.org',
    '@graph': node.offers ? [node, breadcrumbs] : [breadcrumbs],
  };
}
