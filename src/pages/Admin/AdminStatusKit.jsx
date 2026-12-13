import { useEffect, useState } from 'react';
import { api } from '../../services/api';
import { toast } from 'sonner';

const API_BASE = import.meta.env.VITE_API_URL || 'http://localhost:4001/api';

async function pictureUrl(productId) {
  const token = localStorage.getItem('token');
  const response = await fetch(`${API_BASE}/admin/status-kit/image/${productId}`, {
    headers: token ? { Authorization: `Bearer ${token}` } : {},
  });
  if (!response.ok) throw new Error('Could not build the picture');
  return URL.createObjectURL(await response.blob());
}

export default function AdminStatusKit() {
  const [kit, setKit] = useState(null);
  const [images, setImages] = useState({});

  const load = async () => {
    try {
      setKit(await api.getStatusKit());
    } catch (error) {
      toast.error(error.message || 'Could not load the status kit');
    }
  };

  useEffect(() => {
    let cancelled = false;
    api.getStatusKit()
      .then(result => { if (!cancelled) setKit(result); })
      .catch(error => { if (!cancelled) toast.error(error.message || 'Could not load the status kit'); });
    return () => { cancelled = true; };
  }, []);

  useEffect(() => {
    const created = [];
    let cancelled = false;
    const cards = kit?.cards || [];
    (async () => {
      const next = {};
      for (const card of cards) {
        if (card.unavailable || !card.product_id) continue;
        try {
          const url = await pictureUrl(card.product_id);
          if (cancelled) {
            URL.revokeObjectURL(url);
            return;
          }
          created.push(url);
          next[card.id] = url;
        } catch {
          next[card.id] = '';
        }
      }
      if (!cancelled) setImages(next);
    })();
    return () => {
      cancelled = true;
      created.forEach(url => URL.revokeObjectURL(url));
    };
  }, [kit]);

  const refresh = async (action, id) => {
    try {
      await action(id);
      load();
    } catch (error) {
      toast.error(error.message || 'Could not update the card');
    }
  };

  const share = async (card) => {
    const url = images[card.id];
    if (!url) {
      toast.error('The picture is not ready');
      return;
    }
    const blob = await fetch(url).then(result => result.blob());
    const file = new File([blob], 'volt254-status.jpg', { type: 'image/jpeg' });
    if (navigator.canShare && navigator.canShare({ files: [file] })) {
      try {
        await navigator.share({ files: [file], text: card.caption, title: card.name });
        return;
      } catch (error) {
        if (error?.name === 'AbortError') return;
      }
    }
    const link = document.createElement('a');
    link.href = url;
    link.download = 'volt254-status.jpg';
    link.click();
    toast.success('Picture downloaded. Add it to your Status and paste the caption.');
  };

  const copy = async (text) => {
    try {
      await navigator.clipboard.writeText(text);
      toast.success('Caption copied');
    } catch {
      toast.error('Could not copy');
    }
  };

  if (!kit) return <p className="text-sm text-gray-500">Loading today’s cards…</p>;

  return (
    <div className="space-y-4 max-w-3xl">
      <div>
        <h2 className="text-2xl font-bold text-gray-900">Status kit</h2>
        <p className="text-sm text-gray-500 mt-1">{kit.notice}</p>
      </div>
      {kit.cards.length === 0 && <p className="text-sm text-gray-500">No live products to share today.</p>}
      {kit.cards.map(card => (
        <article key={card.id} className="bg-white border border-gray-200 rounded-2xl p-4 space-y-3">
          <h3 className="font-semibold text-gray-900">{card.name || 'Product'}</h3>
          {card.unavailable && <p className="text-sm text-red-600">This product is no longer on sale. The picture is not made.</p>}
          {images[card.id] && (
            <img src={images[card.id]} alt="" className="w-full max-w-xs h-auto rounded-xl bg-neutral-900" />
          )}
          <pre className="text-sm whitespace-pre-wrap break-words bg-gray-50 rounded-lg p-3">{card.caption}</pre>
          <div className="flex flex-wrap gap-2">
            {!card.unavailable && (
              <button type="button" onClick={() => share(card)} className="px-3 py-2 rounded-lg bg-indigo-600 text-white text-sm font-semibold">
                Share to WhatsApp
              </button>
            )}
            <button type="button" onClick={() => copy(card.caption)} className="px-3 py-2 rounded-lg border border-gray-300 text-sm font-semibold">
              Copy text
            </button>
            {card.status !== 'posted' && (
              <>
                <button type="button" onClick={() => refresh(id => api.markStatusPosted(id), card.id)} className="px-3 py-2 rounded-lg border border-gray-300 text-sm font-semibold">
                  Mark as posted
                </button>
                <button type="button" onClick={() => refresh(id => api.swapStatusCard(id), card.id)} className="px-3 py-2 rounded-lg border border-gray-300 text-sm font-semibold">
                  Swap product
                </button>
              </>
            )}
            {card.status === 'posted' && <span className="text-xs font-semibold uppercase text-gray-500 self-center">Marked as posted</span>}
          </div>
          <div className="flex flex-wrap gap-3 text-sm">
            {(card.shares || []).map(shareTarget => (
              <a key={shareTarget.channel} className="text-indigo-600" href={shareTarget.intent || shareTarget.url} target="_blank" rel="noreferrer">
                {shareTarget.label}
              </a>
            ))}
          </div>
        </article>
      ))}
    </div>
  );
}
