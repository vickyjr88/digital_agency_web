import { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';

/** Loads a partner list for the filters in the address, and keeps the filters there so a page can be shared. */
export function usePartnerList(load, keys) {
  const [searchParams, setSearchParams] = useSearchParams();
  const [tick, setTick] = useState(0);
  const [result, setResult] = useState({ key: null, data: null, failed: false });
  const query = keys.reduce((acc, key) => {
    const value = searchParams.get(key);
    if (value) acc[key] = value;
    return acc;
  }, {});
  const signature = JSON.stringify(query);
  const key = `${signature}#${tick}`;

  useEffect(() => {
    let live = true;
    load(JSON.parse(signature))
      .then((r) => live && setResult({ key, data: r.data, failed: false }))
      .catch(() => live && setResult({ key, data: null, failed: true }));
    return () => { live = false; };
  }, [signature, key, load]);

  const setFilters = (changes) => {
    const next = new URLSearchParams(searchParams);
    Object.entries(changes).forEach(([name, value]) => {
      if (value === '' || value == null) next.delete(name);
      else next.set(name, String(value));
    });
    if (!('page' in changes)) next.delete('page');
    setSearchParams(next);
    if ('page' in changes) window.scrollTo(0, 0);
  };

  // The last answer stays on screen, faded, while the next one loads.
  const loading = result.key !== key;
  return { data: result.data, failed: !loading && result.failed, loading, query, setFilters, retry: () => setTick((t) => t + 1) };
}
