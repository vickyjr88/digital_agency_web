import { useEffect, useRef, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { recordTravel } from '../../utils/shopEvents';

/**
 * Loads a partner list for the filters in the address, and keeps the filters there so a page can be shared.
 * section (car-hire or stays) is what the visit, the filters picked and the searches are counted under.
 */
export function usePartnerList(load, keys, section) {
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
  const counted = useRef(false);
  const searched = useRef(null); // a search typed here, counted once its answer is in

  useEffect(() => {
    if (counted.current) return;
    counted.current = true;
    recordTravel(section, 'visit');
  }, [section]);

  useEffect(() => {
    let live = true;
    load(JSON.parse(signature))
      .then((r) => {
        if (!live) return;
        setResult({ key, data: r.data, failed: false });
        const term = JSON.parse(signature).q;
        if (term && searched.current === term && r.data?.ok) {
          searched.current = null;
          recordTravel(section, 'search', { detail: term, results: r.data.total });
        }
      })
      .catch(() => live && setResult({ key, data: null, failed: true }));
    return () => { live = false; };
  }, [signature, key, load, section]);

  const setFilters = (changes) => {
    const next = new URLSearchParams(searchParams);
    Object.entries(changes).forEach(([name, value]) => {
      if (value === '' || value == null) next.delete(name);
      else next.set(name, String(value));
      const now = next.get(name);
      if (!now || now === searchParams.get(name) || name === 'page') return;
      if (name === 'q') searched.current = now;
      else recordTravel(section, 'filter', { detail: `${name}=${now}` });
    });
    if (!('page' in changes)) next.delete('page');
    setSearchParams(next);
    if ('page' in changes) window.scrollTo(0, 0);
  };

  // The last answer stays on screen, faded, while the next one loads.
  const loading = result.key !== key;
  return { data: result.data, failed: !loading && result.failed, loading, query, setFilters, retry: () => setTick((t) => t + 1) };
}
