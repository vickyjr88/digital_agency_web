import { Link } from 'react-router-dom';
import { Package, Zap } from 'lucide-react';
import ListingActions from './ListingActions';
import ProductTools from './ProductTools';
import { storePath } from '../../config/store';

function formatPrice(value) {
  return `KES ${parseFloat(value).toLocaleString()}`;
}

export default function ProductCard({ product, whatsappNumber = product.brand_whatsapp_number, showStore = true }) {
  const callToOrder = !!product.call_to_order || product.price == null;
  // A creator's referral code stays with the product, so a sale from the wishlist still credits them.
  const path = `/shop/p/${product.slug}${product.affiliate_code ? `?ref=${product.affiliate_code}` : ''}`;
  const hasDiscount =
    !callToOrder &&
    product.compare_at_price &&
    parseFloat(product.compare_at_price) > parseFloat(product.price);

  const discountPct = hasDiscount
    ? Math.round(
        ((parseFloat(product.compare_at_price) - parseFloat(product.price)) /
          parseFloat(product.compare_at_price)) *
          100
      )
    : null;

  return (
    <div className="group relative bg-white rounded-xl shadow-sm hover:shadow-lg transition-all duration-300 overflow-hidden border border-gray-100 flex flex-col">
      <Link to={path} className="absolute inset-0 z-10" aria-label={product.name} />

      <ProductTools product={product} whatsappNumber={whatsappNumber} className="absolute right-2 top-2 z-30" />

      {/* Image */}
      <div className="relative h-52 bg-gradient-to-br from-gray-50 to-gray-100 overflow-hidden">
        {product.thumbnail ? (
          <img
            src={product.thumbnail}
            alt={product.name}
            className="w-full h-full object-cover group-hover:scale-105 transition-transform duration-500"
          />
        ) : (
          <div className="w-full h-full flex flex-col items-center justify-center gap-2 text-gray-300">
            {product.is_digital ? (
              <>
                <Zap className="w-12 h-12" />
                <span className="text-sm">Digital product</span>
              </>
            ) : (
              <Package className="w-12 h-12" />
            )}
          </div>
        )}

        {/* Badges */}
        <div className="absolute top-2 left-2 flex flex-col gap-1">
          {hasDiscount && (
            <span className="bg-red-500 text-white text-xs font-bold px-2 py-0.5 rounded-full">
              -{discountPct}%
            </span>
          )}
          {product.is_digital && (
            <span className="bg-blue-600 text-white text-xs font-semibold px-2 py-0.5 rounded-full flex items-center gap-1">
              <Zap className="w-3 h-3" /> Digital
            </span>
          )}
        </div>
      </div>

      {/* Info */}
      <div className="flex flex-col flex-1 p-4 gap-2">
        <div className="flex items-center gap-2">
          {product.category && (
            <span className="text-xs text-blue-600 font-medium uppercase tracking-wide">
              {product.category}
            </span>
          )}
          {showStore && product.brand_name && (
            <>
              <span className="text-xs text-gray-300">•</span>
              <Link
                to={storePath({ slug: product.brand_profile_slug, id: product.brand_profile_id })}
                className="relative z-20 text-xs text-gray-500 hover:text-blue-600 font-medium truncate transition-colors"
              >
                {product.brand_name}
              </Link>
            </>
          )}
        </div>

        <h3 className="font-semibold text-gray-900 line-clamp-2 leading-snug group-hover:text-blue-700 transition-colors">
          {product.name}
        </h3>

        {product.description && (
          <p className="text-sm text-gray-500 line-clamp-2">
            {product.description}
          </p>
        )}

        <div className="mt-auto space-y-3 border-t border-gray-100 pt-3">
          {callToOrder ? (
            <p className="flex h-7 items-center text-sm font-medium text-gray-600">Price on request</p>
          ) : (
            <div className="flex items-baseline gap-2">
              <p className="text-xl font-bold text-gray-900">{formatPrice(product.price)}</p>
              {hasDiscount && (
                <p className="text-sm text-gray-400 line-through">{formatPrice(product.compare_at_price)}</p>
              )}
            </div>
          )}
          <ListingActions product={product} whatsappNumber={whatsappNumber} path={path} />
        </div>
      </div>
    </div>
  );
}
