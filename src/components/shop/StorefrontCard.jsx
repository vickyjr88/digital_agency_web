import { Link } from 'react-router-dom';
import { ArrowRight, MapPin, MessageCircle, Package } from 'lucide-react';
import { whatsappMessageUrl } from '../../utils/whatsapp';
import { storePath } from '../../config/store';

export default function StorefrontCard({ store }) {
  const whatsappHref = whatsappMessageUrl(store.whatsapp_number, `Hi ${store.brand_name}, I'm browsing your store. ${window.location.origin}${storePath(store)}`);
  return (
    <div className="group relative bg-white rounded-xl border border-gray-100 shadow-sm hover:shadow-lg transition-all duration-300 p-5 flex flex-col gap-3">
      <Link to={storePath(store)} className="absolute inset-0 z-10" aria-label={store.brand_name} />
      <div className="flex items-start gap-3">
        {/* Avatar */}
        <div className="w-12 h-12 rounded-xl bg-gradient-to-br from-blue-600 to-indigo-600 flex items-center justify-center text-white text-lg font-bold shrink-0 group-hover:scale-105 transition-transform">
          {(store.brand_name || '?').charAt(0).toUpperCase()}
        </div>
        <div className="min-w-0 flex-1">
          <h3 className="font-semibold text-gray-900 group-hover:text-blue-700 transition-colors line-clamp-3 break-words">
            {store.brand_name}
          </h3>
          {store.business_category && (
            <span className="text-xs text-blue-600 font-medium">{store.business_category}</span>
          )}
        </div>
        <ArrowRight className="w-4 h-4 text-gray-300 group-hover:text-blue-500 group-hover:translate-x-1 transition-all shrink-0 mt-1" />
      </div>

      {store.business_description && (
        <p className="text-sm text-gray-500 line-clamp-2">{store.business_description}</p>
      )}

      <div className="flex flex-wrap items-center gap-x-3 gap-y-1 text-xs text-gray-400 mt-auto">
        {store.business_location && (
          <span className="flex items-center gap-1 truncate">
            <MapPin className="w-3 h-3 shrink-0" />
            {store.business_location}
          </span>
        )}
        <span className="flex items-center gap-1 ml-auto shrink-0 font-semibold text-blue-600 bg-blue-50 px-2 py-0.5 rounded-full">
          <Package className="w-3 h-3" />
          {store.product_count} product{store.product_count !== 1 ? 's' : ''}
        </span>
      </div>

      {whatsappHref && (
        <a href={whatsappHref} data-wa="store" data-item={store.brand_name} data-store={store.id} target="_blank" rel="noopener noreferrer" className="relative z-20 flex items-center justify-center gap-2 rounded-lg bg-[#25D366] px-3 py-2 text-sm font-semibold text-white hover:bg-[#20bd5a]">
          <MessageCircle className="w-4 h-4" /> WhatsApp store
        </a>
      )}
    </div>
  );
}
