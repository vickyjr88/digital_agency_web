import { ExternalLink, Loader } from 'lucide-react';
import { track } from '../../utils/analytics';
import { recordTravel } from '../../utils/shopEvents';
import { pageButton } from './travelStyles';

export function Loading() {
  return (
    <div className="flex items-center justify-center py-24">
      <Loader className="w-10 h-10 text-blue-600 animate-spin" />
    </div>
  );
}

const SECTIONS = { garime: 'car-hire', mahali: 'stays' };

/** When the partner cannot be reached, send the visitor to the partner's own site. */
export function Unavailable({ what, partner, url, onRetry, section }) {
  return (
    <div className="text-center py-20">
      <p className="text-gray-600 mb-4">The {what} could not be loaded just now.</p>
      <div className="flex flex-wrap justify-center gap-3">
        {onRetry && <button onClick={onRetry} className={pageButton}>Try again</button>}
        {url && (
          <a href={url} target="_blank" rel="noopener" onClick={() => recordTravel(section, 'browse')} className={pageButton}>See them on {partner}</a>
        )}
      </div>
    </div>
  );
}

export function Pager({ page, pages, onPage, label }) {
  if (pages <= 1) return null;
  return (
    <nav className="flex items-center justify-center gap-4 mt-10" aria-label={label}>
      <button onClick={() => onPage(page - 1)} disabled={page <= 1} className={pageButton}>Previous</button>
      <span className="text-sm text-gray-500">Page {page} of {pages}</span>
      <button onClick={() => onPage(page + 1)} disabled={page >= pages} className={pageButton}>Next</button>
    </nav>
  );
}

/** Counted for Google Analytics and for the admin Analytics page; a middle click opens a tab too. */
function opened(partner, itemId, title) {
  track('select_partner_listing', { partner, item_id: itemId });
  recordTravel(SECTIONS[partner], 'open', { item: itemId, label: title?.slice(0, 120) });
}

/** A card that opens the listing on the partner's site, where it is booked. */
export function PartnerCard({ href, partner, itemId, title, photo, alt, badge, children, cta }) {
  return (
    <a
      href={href}
      target="_blank"
      rel="noopener"
      onClick={() => opened(partner, itemId, title)}
      onAuxClick={(e) => e.button === 1 && opened(partner, itemId, title)}
      className="group flex flex-col overflow-hidden rounded-xl border border-gray-100 bg-white shadow-sm transition-all duration-300 hover:shadow-lg"
    >
      <div className="relative h-52 overflow-hidden bg-gradient-to-br from-gray-50 to-gray-100">
        {photo ? (
          <img src={photo} alt={alt} loading="lazy" className="h-full w-full object-cover transition-transform duration-500 group-hover:scale-105" />
        ) : (
          <div className="flex h-full w-full items-center justify-center text-sm text-gray-400">No photo yet</div>
        )}
        {badge && (
          <span className="absolute left-2 top-2 rounded-full bg-white/90 px-2 py-0.5 text-xs font-semibold text-gray-800">{badge}</span>
        )}
      </div>
      <div className="flex flex-1 flex-col p-4">
        {children}
        <span className="mt-4 inline-flex items-center justify-center gap-1.5 rounded-lg bg-blue-600 px-4 py-2 text-sm font-semibold text-white group-hover:bg-blue-700">
          {cta} <ExternalLink className="h-4 w-4" />
        </span>
      </div>
    </a>
  );
}
