import { useState } from 'react';
import { Check, Copy, MessageCircle } from 'lucide-react';
import { SHOP_ORIGIN } from '../../config/store';

/** A shop's public address, ready to copy or send. */
export default function ShopLink({ shopId, name }) {
  const [copied, setCopied] = useState(false);
  const url = `${SHOP_ORIGIN}/shop/store/${encodeURIComponent(shopId)}`;
  const copy = async () => {
    try {
      await navigator.clipboard.writeText(url);
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    } catch { /* the address is on screen to copy by hand */ }
  };
  return (
    <div className="space-y-2">
      <p className="break-all rounded-lg bg-gray-100 px-3 py-2 text-sm text-gray-700">{url}</p>
      <div className="flex flex-wrap gap-2">
        <button type="button" onClick={copy} className="inline-flex items-center gap-2 rounded-lg border border-gray-300 px-3 py-2 text-sm font-semibold text-gray-700 hover:border-blue-500">
          {copied ? <Check className="h-4 w-4" /> : <Copy className="h-4 w-4" />} {copied ? 'Copied' : 'Copy link'}
        </button>
        <a href={`https://wa.me/?text=${encodeURIComponent(`Shop with ${name} on Volt254: ${url}`)}`} target="_blank" rel="noopener noreferrer"
          className="inline-flex items-center gap-2 rounded-lg bg-[#25D366] px-3 py-2 text-sm font-semibold text-white hover:bg-[#20bd5a]">
          <MessageCircle className="h-4 w-4" /> Share on WhatsApp
        </a>
      </div>
    </div>
  );
}
