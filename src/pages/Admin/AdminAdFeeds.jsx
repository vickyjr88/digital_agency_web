import { useEffect, useState } from 'react';
import { api } from '../../services/api';
import { toast } from 'sonner';

export default function AdminAdFeeds() {
  const [data, setData] = useState(null);
  const [failed, setFailed] = useState('');

  useEffect(() => {
    let cancelled = false;
    api.getAdFeeds()
      .then(result => { if (!cancelled) setData(result); })
      .catch(error => { if (!cancelled) setFailed(error.message || 'Could not load the feeds'); });
    return () => { cancelled = true; };
  }, []);

  const copy = async (url) => {
    try {
      await navigator.clipboard.writeText(url);
      toast.success('Feed address copied');
    } catch {
      toast.error('Could not copy');
    }
  };

  if (failed) return <p className="text-sm text-red-600">{failed}</p>;
  if (!data) return <p className="text-sm text-gray-500">Counting products…</p>;

  return (
    <div className="space-y-4 max-w-3xl">
      <div>
        <h2 className="text-2xl font-bold text-gray-900">Ad feeds</h2>
        <p className="text-sm text-gray-500 mt-1">
          Product lists for catalog ads. Add an address as a scheduled feed in each ad account, updating daily.
        </p>
      </div>

      <section className="bg-white border border-gray-200 rounded-2xl p-4 space-y-3">
        <p className="text-sm text-gray-900">
          <strong>{data.listed}</strong> of {data.total} live products are in the shop-wide feeds.
          {data.refurbished > 0 && ` Marked refurbished: ${data.refurbished}.`}
        </p>
        {data.feeds.map(feed => (
          <div key={feed.platform} className="space-y-1">
            <p className="text-sm font-semibold text-gray-700">{feed.label}</p>
            <div className="flex flex-wrap items-center gap-2">
              <code className="w-full sm:w-auto sm:flex-1 min-w-0 break-all text-sm bg-gray-50 rounded-lg px-3 py-2">{feed.url}</code>
              <button type="button" onClick={() => copy(feed.url)} className="px-3 py-2 rounded-lg border border-gray-300 text-sm font-semibold">
                Copy
              </button>
              <a href={feed.url} className="px-3 py-2 rounded-lg border border-gray-300 text-sm font-semibold" download>
                Download
              </a>
            </div>
          </div>
        ))}
      </section>

      {data.stores?.length > 0 && (
        <section className="bg-white border border-gray-200 rounded-2xl p-4 space-y-3">
          <div>
            <h3 className="font-semibold text-gray-900">Feeds for one store</h3>
            <p className="text-sm text-gray-500 mt-1">
              Use these to advertise a single store, for example one store on Meta and another on X.
              Each holds that store’s products only, with the same rules on what is left out.
            </p>
          </div>
          {data.stores.map(store => (
            <details key={store.key} className="text-sm border-t border-gray-100 pt-2">
              <summary className="cursor-pointer py-1 text-gray-900">
                <strong>{store.name}</strong>: {store.listed} of {store.total} products
                {store.held_brand > 0 && <span className="text-gray-500"> ({store.held_brand} held back for designer names)</span>}
              </summary>
              <div className="space-y-2 pt-2">
                {store.feeds.map(feed => (
                  <div key={feed.platform} className="space-y-1">
                    <p className="text-xs font-semibold text-gray-600">{feed.label}</p>
                    <div className="flex flex-wrap items-center gap-2">
                      <code className="w-full sm:w-auto sm:flex-1 min-w-0 break-all text-xs bg-gray-50 rounded-lg px-3 py-2">{feed.url}</code>
                      <button type="button" onClick={() => copy(feed.url)} className="px-3 py-1.5 rounded-lg border border-gray-300 text-xs font-semibold">
                        Copy
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            </details>
          ))}
        </section>
      )}

      <section className="bg-white border border-gray-200 rounded-2xl p-4 space-y-2">
        <h3 className="font-semibold text-gray-900">Left out</h3>
        {data.left_out.length === 0 && <p className="text-sm text-gray-500">Nothing is left out.</p>}
        {data.left_out.map(group => (
          <details key={group.reason} className="text-sm">
            <summary className="cursor-pointer py-1 text-gray-900">
              {group.label}: <strong>{group.count}</strong>
            </summary>
            <ul className="list-disc pl-5 text-gray-600 space-y-0.5">
              {group.names.map((name, index) => <li key={index} className="break-words">{name}</li>)}
            </ul>
            {group.count > group.names.length && <p className="pl-5 text-gray-500">and {group.count - group.names.length} more</p>}
          </details>
        ))}
      </section>

      <section className="bg-white border border-gray-200 rounded-2xl p-4 text-sm text-gray-600 space-y-1">
        <h3 className="font-semibold text-gray-900">For dynamic ads</h3>
        <p>
          Add each platform’s pixel in Google Tag Manager and trigger it on the events
          <code> catalog_view_item</code>, <code>catalog_add_to_cart</code> and <code>catalog_whatsapp_order</code>.
          Their product ids match the feeds.
        </p>
      </section>
    </div>
  );
}
