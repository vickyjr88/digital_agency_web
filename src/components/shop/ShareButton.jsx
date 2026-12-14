import { useEffect, useRef, useState } from 'react';
import { Facebook, Link2, MessageCircle, Send, Share2, Twitter } from 'lucide-react';
import { toast } from 'sonner';
import { SHOP_ORIGIN } from '../../config/store';
import { record } from '../../utils/shopEvents';

const enc = encodeURIComponent;
const PLACES = [
  ['whatsapp', 'WhatsApp', MessageCircle, (url, text) => `https://wa.me/?text=${enc(`${text} ${url}`)}`],
  ['facebook', 'Facebook', Facebook, url => `https://www.facebook.com/sharer/sharer.php?u=${enc(url)}`],
  ['x', 'X', Twitter, (url, text) => `https://twitter.com/intent/tweet?text=${enc(text)}&url=${enc(url)}`],
  ['telegram', 'Telegram', Send, (url, text) => `https://t.me/share/url?url=${enc(url)}&text=${enc(text)}`],
];

/** The address to hand out. A creator's referral code travels with it. */
function shareUrl(product, referral) {
  const code = referral || new URLSearchParams(window.location.search).get('ref');
  return `${SHOP_ORIGIN}/shop/p/${product.slug}${code ? `?ref=${enc(code)}` : ''}`;
}

/**
 * Shares a product. Phones open their own share sheet; elsewhere a short menu opens.
 * `label` shows the word next to the icon.
 */
export default function ShareButton({ product, referral, label = false, className = '' }) {
  const [open, setOpen] = useState(false);
  const root = useRef(null);
  const id = product.id || product.product_id;
  const price = product.call_to_order || product.price == null ? '' : ` for KES ${parseFloat(product.price).toLocaleString()}`;
  const text = `${product.name}${price} on Volt254`;

  useEffect(() => {
    if (!open) return undefined;
    const outside = event => { if (!root.current?.contains(event.target)) setOpen(false); };
    const escape = event => { if (event.key === 'Escape') setOpen(false); };
    document.addEventListener('pointerdown', outside);
    document.addEventListener('keydown', escape);
    return () => {
      document.removeEventListener('pointerdown', outside);
      document.removeEventListener('keydown', escape);
    };
  }, [open]);

  const share = async () => {
    if (navigator.share && window.matchMedia('(pointer: coarse)').matches) {
      try {
        await navigator.share({ title: product.name, text, url: shareUrl(product, referral) });
        record('share', { product_id: id, detail: 'device' });
        return;
      } catch (error) {
        if (error?.name === 'AbortError') return; // the shopper closed the sheet
      }
    }
    setOpen(value => !value);
  };

  const sendTo = (place, href) => {
    setOpen(false);
    record('share', { product_id: id, detail: place });
    window.open(href, '_blank', 'noopener,noreferrer');
  };

  const copy = async () => {
    setOpen(false);
    try {
      await navigator.clipboard.writeText(shareUrl(product, referral));
      toast.success('Link copied');
      record('share', { product_id: id, detail: 'copy' });
    } catch {
      toast.error('Could not copy the link', { description: shareUrl(product, referral) });
    }
  };

  const item = 'flex w-full items-center gap-2.5 px-3 py-2 text-left text-sm font-medium text-gray-700 hover:bg-gray-100';

  return (
    <div ref={root} className="relative">
      <button type="button" onClick={share} aria-label={`Share ${product.name}`} aria-expanded={open} title="Share" className={className}>
        <Share2 className="h-4 w-4 shrink-0" />
        {label && <span>Share</span>}
      </button>
      {open && (
        <div role="menu" className="absolute right-0 top-full z-50 mt-1 w-44 overflow-hidden rounded-lg border border-gray-200 bg-white py-1 shadow-xl">
          {PLACES.map(([place, name, Icon, href]) => (
            <button key={place} type="button" role="menuitem" className={item} onClick={() => sendTo(place, href(shareUrl(product, referral), text))}>
              <Icon className="h-4 w-4 text-gray-500" /> {name}
            </button>
          ))}
          <button type="button" role="menuitem" className={item} onClick={copy}>
            <Link2 className="h-4 w-4 text-gray-500" /> Copy link
          </button>
        </div>
      )}
    </div>
  );
}
