import { useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Package, Search, Store, Tag, X } from 'lucide-react';
import { searchApi } from '../../services/affiliateApi';
import { record } from '../../utils/shopEvents';
import { storePath } from '../../config/store';

const price = (product) => (product.call_to_order ? 'Price on request' : `KES ${product.price.toLocaleString()}`);
const count = (n) => `${n} product${n === 1 ? '' : 's'}`;

/**
 * The shop's search box with suggestions: categories, stores and products.
 * Inside one store (`storeId`) it suggests only that store's categories and products.
 */
export default function SearchBox({ id, value, onChange, onCategory, onSeeAll, storeId, placeholder = 'Search products…', className = '' }) {
  const navigate = useNavigate();
  const [open, setOpen] = useState(false);
  const [found, setFound] = useState(null);
  const [active, setActive] = useState(-1);
  const typed = value.trim();

  useEffect(() => {
    setActive(-1);
    if (!open || typed.length < 2) return undefined;
    const request = new AbortController();
    const timer = setTimeout(() => {
      searchApi.suggest({ q: typed, brand_profile_id: storeId }, { signal: request.signal })
        .then(r => setFound({ ...r.data, q: typed }))
        .catch(() => {});
    }, 150);
    return () => { clearTimeout(timer); request.abort(); };
  }, [typed, storeId, open]);

  // A search counts once someone settles on it: they pause, or act on it.
  const counted = useRef('');
  const noteSearch = () => {
    if (found?.q !== typed || counted.current === typed) return;
    counted.current = typed;
    record('search', {
      detail: typed,
      brand_profile_id: storeId,
      results: found.total_products + found.stores.length + found.categories.length,
    });
  };
  useEffect(() => {
    if (!open || found?.q !== typed) return undefined;
    const timer = setTimeout(noteSearch, 2000);
    return () => clearTimeout(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [found, typed, open]);

  const shown = open && typed.length >= 2;
  // The last answer stays up while the next one is on its way.
  const results = typed.length >= 2 ? found : null;
  const current = results?.q === typed;

  const groups = !results ? [] : [
    ['Categories', results.categories.map(c => ({
      key: `c-${c.name}`, icon: Tag, title: c.name, note: count(c.count), pick: () => onCategory(c.name),
    }))],
    ['Stores', results.stores.map(s => ({
      key: `s-${s.id}`, icon: Store, title: s.brand_name, note: count(s.product_count), to: storePath(s),
    }))],
    ['Products', results.products.map(p => ({
      key: `p-${p.id}`, icon: Package, image: p.thumbnail, title: p.name,
      note: [price(p), storeId ? null : p.brand_name].filter(Boolean).join(' · '), to: `/shop/p/${p.slug}`,
    }))],
  ].filter(([, items]) => items.length);

  const items = groups.flatMap(([, list]) => list);
  if (results && results.total_products > results.products.length) {
    items.push({ key: 'all', title: `See all ${count(results.total_products)}`, pick: onSeeAll });
  }

  const choose = (item) => {
    noteSearch();
    setOpen(false);
    document.getElementById(id)?.blur();
    item?.pick?.();
    // The box is still on screen when scrolled down, so start the chosen page at its top.
    window.scrollTo(0, 0);
    if (item?.to) navigate(item.to);
  };

  const onKeyDown = (event) => {
    if (event.key === 'Escape') {
      setOpen(false);
    } else if ((event.key === 'ArrowDown' || event.key === 'ArrowUp') && items.length) {
      event.preventDefault();
      setOpen(true);
      const step = event.key === 'ArrowDown' ? 1 : -1;
      // Up and down go round the suggestions and back to the typed text (-1).
      setActive(n => ((n + 1 + step + items.length + 1) % (items.length + 1)) - 1);
    }
  };

  const option = (item) => {
    const index = items.indexOf(item);
    const Icon = item.icon || Search;
    return (
      <li
        key={item.key}
        id={`${id}-option-${index}`}
        role="option"
        aria-selected={index === active}
        onMouseEnter={() => setActive(index)}
        onClick={() => choose(item)}
        className={`flex cursor-pointer items-center gap-3 px-3 py-2 ${index === active ? 'bg-blue-50' : ''}`}
      >
        {item.image ? (
          <img src={item.image} alt="" loading="lazy" className="h-11 w-11 shrink-0 rounded-md bg-gray-100 object-cover" />
        ) : (
          <span className={`flex shrink-0 items-center justify-center rounded-md bg-gray-100 text-gray-400 ${item.note ? 'h-11 w-11' : 'h-7 w-11'}`}>
            <Icon className="h-4 w-4" />
          </span>
        )}
        <span className="min-w-0 flex-1">
          <span className={`block truncate text-sm ${item.note ? 'font-medium text-gray-900' : 'font-semibold text-blue-700'}`}>{item.title}</span>
          {item.note && <span className="block truncate text-xs text-gray-500">{item.note}</span>}
        </span>
      </li>
    );
  };

  return (
    <form
      role="search"
      className={`relative ${className}`}
      onSubmit={event => { event.preventDefault(); choose(items[active]); }}
    >
      <label htmlFor={id} className="sr-only">{placeholder}</label>
      <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
      <input
        id={id}
        name="q"
        type="search"
        autoComplete="off"
        role="combobox"
        aria-autocomplete="list"
        aria-expanded={shown}
        aria-controls={`${id}-list`}
        aria-activedescendant={shown && active >= 0 ? `${id}-option-${active}` : undefined}
        value={value}
        onChange={e => { onChange(e.target.value); setOpen(true); }}
        onFocus={() => setOpen(true)}
        onBlur={() => setOpen(false)}
        onKeyDown={onKeyDown}
        placeholder={placeholder}
        className="w-full pl-9 pr-9 py-2 border border-gray-300 rounded-lg bg-white text-gray-900 text-sm focus:ring-2 focus:ring-blue-500 focus:border-transparent [&::-webkit-search-cancel-button]:appearance-none"
      />
      {value && (
        <button
          type="button"
          onClick={() => onChange('')}
          className="absolute right-3 top-1/2 -translate-y-1/2 text-gray-400 hover:text-gray-600"
          aria-label="Clear search"
        >
          <X className="w-4 h-4" />
        </button>
      )}

      {shown && (
        <div
          // Keep the focus in the box, so a click inside the list does not close it first.
          onMouseDown={e => e.preventDefault()}
          className="absolute left-0 top-full z-50 mt-1 max-h-[70vh] w-[calc(100vw-2rem)] overflow-y-auto rounded-xl border border-gray-200 bg-white text-left shadow-xl sm:w-full sm:min-w-[24rem]"
        >
          <ul id={`${id}-list`} role="listbox" aria-label="Suggestions" className="py-1">
            {groups.map(([heading, list]) => (
              <li key={heading} role="presentation">
                <p className="px-3 pb-1 pt-2 text-[11px] font-semibold uppercase tracking-wide text-gray-400">{heading}</p>
                <ul role="group" aria-label={heading}>{list.map(option)}</ul>
              </li>
            ))}
            {items[items.length - 1]?.key === 'all' && option(items[items.length - 1])}
          </ul>
          {!items.length && (
            <p className="px-3 py-3 text-sm text-gray-500" role="status">
              {current ? `Nothing matches “${typed}”.` : 'Searching…'}
            </p>
          )}
        </div>
      )}
    </form>
  );
}
