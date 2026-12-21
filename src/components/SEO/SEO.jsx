import { Helmet } from 'react-helmet-async';
import PropTypes from 'prop-types';
import { canonicalUrl, isShopPage, STORE_HANDLE, STORE_NAME } from '../../config/store';
import { jsonLdScript } from '../shop/shopFacts';

function clip(text, max) {
  const clean = String(text || '').replace(/\s+/g, ' ').trim();
  if (clean.length <= max) return clean;
  const cut = clean.slice(0, max);
  const space = cut.lastIndexOf(' ');
  return (space > max * 0.6 ? cut.slice(0, space) : cut).replace(/[.,;:–—-]+$/, '');
}

/**
 * SEO Component for managing meta tags for social media sharing
 * Supports Open Graph (Facebook, LinkedIn, WhatsApp) and Twitter Cards
 */
// Dexter's default description: complete and under 155 characters, so search results do not cut it off, and it says what
// the landing page leads with (trends and posts), not only the marketplace. The same text is in nginx.conf's server-rendered head.
export const DEXTER_DESCRIPTION = 'Dexter spots trending topics, writes on-brand posts for X, Facebook, Instagram and TikTok, and connects brands with influencers in Kenya.';

export default function SEO({
  title = 'Dexter - Influencer Marketing Platform',
  description = DEXTER_DESCRIPTION,
  image = null,
  url = null,
  type = 'website',
  imageAlt = null,
  siteName = null,
  twitterCard = 'summary_large_image',
  twitterHandle = '@infinitydigy',
  keywords = 'influencer marketing, brand collaboration, content marketing, AI marketing, social media marketing',
  author = null,
  publishedTime = null,
  modifiedTime = null,
  article = null,
  product = null,
  jsonLd = null,
}) {
  const onShop = typeof window !== 'undefined' && isShopPage(window.location.pathname);
  const brand = onShop ? STORE_NAME : 'Dexter';
  siteName = siteName || brand;
  author = author || brand;
  imageAlt = imageAlt || brand;
  if (onShop && title === 'Dexter - Influencer Marketing Platform') {
    title = 'Volt254 — computers, phones and more in Kenya';
  }
  if (onShop && description === DEXTER_DESCRIPTION) {
    description = 'Order computers, phones, gadgets and e-books from Volt254 in Kenya. Prices in KES. Order on WhatsApp and the shop confirms delivery.';
  }
  if (onShop) twitterHandle = twitterHandle === '@infinitydigy' ? STORE_HANDLE : twitterHandle;

  const currentUrl = url || (typeof window !== 'undefined'
    ? canonicalUrl(window.location.pathname, window.location.search)
    : '');

  // Default OG image if none provided
  const defaultImage = typeof window !== 'undefined'
    ? `${window.location.origin}${onShop ? '/volt254-og.png' : '/og-image.png'}`
    : '/og-image.png';

  const ogImage = image || defaultImage;

  // Ensure absolute URL for images
  const absoluteImageUrl = ogImage?.startsWith('http')
    ? ogImage
    : (typeof window !== 'undefined' ? `${window.location.origin}${ogImage}` : ogImage);

  const cleanTitle = clip(title, 60);
  const socialTitle = clip(title, 90);
  const cleanDescription = clip(description, 155);

  return (
    <Helmet>
      {/* Basic Meta Tags */}
      <title>{cleanTitle}</title>
      <meta name="description" content={cleanDescription} />
      <meta name="keywords" content={keywords} />
      <meta name="author" content={author} />

      {/* Open Graph Meta Tags (Facebook, LinkedIn, WhatsApp, etc.) */}
      <meta property="og:site_name" content={siteName} />
      <meta property="og:title" content={socialTitle} />
      <meta property="og:description" content={cleanDescription} />
      <meta property="og:type" content={type} />
      <meta property="og:url" content={currentUrl} />
      {absoluteImageUrl && <meta property="og:image" content={absoluteImageUrl} />}
      {absoluteImageUrl && <meta property="og:image:secure_url" content={absoluteImageUrl} />}
      {absoluteImageUrl && <meta property="og:image:alt" content={imageAlt} />}
      {absoluteImageUrl && <meta property="og:image:width" content="1200" />}
      {absoluteImageUrl && <meta property="og:image:height" content="630" />}
      <meta property="og:locale" content={onShop ? 'en_KE' : 'en_US'} />
      {onShop && <link rel="alternate" hrefLang="en-ke" href={currentUrl} />}

      {/* Twitter Card Meta Tags */}
      <meta name="twitter:card" content={twitterCard} />
      <meta name="twitter:site" content={twitterHandle} />
      <meta name="twitter:creator" content={twitterHandle} />
      <meta name="twitter:title" content={socialTitle} />
      <meta name="twitter:description" content={cleanDescription} />
      {absoluteImageUrl && <meta name="twitter:image" content={absoluteImageUrl} />}
      {absoluteImageUrl && <meta name="twitter:image:alt" content={imageAlt} />}

      {/* WhatsApp uses Open Graph tags */}
      {/* Telegram uses Open Graph tags */}

      {/* Article specific meta tags (for blog posts, news) */}
      {type === 'article' && publishedTime && (
        <meta property="article:published_time" content={publishedTime} />
      )}
      {type === 'article' && modifiedTime && (
        <meta property="article:modified_time" content={modifiedTime} />
      )}
      {type === 'article' && article?.author && (
        <meta property="article:author" content={article.author} />
      )}
      {type === 'article' && article?.section && (
        <meta property="article:section" content={article.section} />
      )}
      {type === 'article' && article?.tags && article.tags.map((tag, index) => (
        <meta key={index} property="article:tag" content={tag} />
      ))}

      {/* Product specific meta tags (for e-commerce) */}
      {type === 'product' && product?.price && (
        <>
          <meta property="og:price:amount" content={product.price} />
          <meta property="og:price:currency" content={product.currency || 'KES'} />
        </>
      )}
      {type === 'product' && product?.availability && (
        <meta property="og:availability" content={product.availability} />
      )}
      {type === 'product' && product?.brand && (
        <meta property="product:brand" content={product.brand} />
      )}
      {type === 'product' && product?.condition && (
        <meta property="product:condition" content={product.condition} />
      )}

      {/* Canonical URL */}
      <link rel="canonical" href={currentUrl} />

      {jsonLd && (
        <script type="application/ld+json">{jsonLdScript(jsonLd)}</script>
      )}

      {/* Mobile Web App Capable */}
      <meta name="apple-mobile-web-app-capable" content="yes" />
      <meta name="apple-mobile-web-app-status-bar-style" content="default" />

      <meta name="theme-color" content={onShop ? '#0B0D12' : '#4F46E5'} />
    </Helmet>
  );
}

SEO.propTypes = {
  title: PropTypes.string,
  description: PropTypes.string,
  image: PropTypes.string,
  url: PropTypes.string,
  type: PropTypes.oneOf(['website', 'article', 'product', 'profile']),
  imageAlt: PropTypes.string,
  siteName: PropTypes.string,
  twitterCard: PropTypes.oneOf(['summary', 'summary_large_image', 'app', 'player']),
  twitterHandle: PropTypes.string,
  keywords: PropTypes.string,
  author: PropTypes.string,
  publishedTime: PropTypes.string,
  modifiedTime: PropTypes.string,
  article: PropTypes.shape({
    author: PropTypes.string,
    section: PropTypes.string,
    tags: PropTypes.arrayOf(PropTypes.string),
  }),
  product: PropTypes.shape({
    price: PropTypes.string,
    currency: PropTypes.string,
    availability: PropTypes.string,
    brand: PropTypes.string,
    condition: PropTypes.string,
  }),
  jsonLd: PropTypes.object,
};
