import { BedDouble, Star } from 'lucide-react';
import SEO from '../../components/SEO';
import { previewImage, SHOP_ORIGIN, STORE_NAME } from '../../config/store';
import { travelApi } from '../../services/travelApi';
import { Loading, Pager, PartnerCard, Unavailable } from './TravelParts';
import { field } from './travelStyles';
import { usePartnerList } from './usePartnerList';

const KEYS = ['city', 'guests', 'type', 'sort', 'check_in', 'check_out', 'page'];
const load = (query) => travelApi.stays(query);
const today = () => new Date().toISOString().slice(0, 10);

/** Short stays from Mahali Stays, our sister company. Each place is booked on Mahali Stays. */
export default function ShortStays() {
  const { data, failed, loading, query, setFilters, retry } = usePartnerList(load, KEYS, 'stays');
  const options = data?.options || {};
  const stays = data?.items || [];
  const narrowed = KEYS.some((key) => key !== 'page' && query[key]);

  const setDate = (key, value) => {
    const next = { [key]: value };
    // A check-out on or before check-in would be dropped, so move it along.
    if (key === 'check_in' && value && query.check_out && query.check_out <= value) next.check_out = '';
    setFilters(next);
  };

  return (
    <div className="min-h-screen bg-gray-50">
      <SEO
        title={`Short stays in Kenya — ${STORE_NAME}`}
        description="Short-stay apartments, studios and villas in Kenya from Mahali Stays. Book on Mahali Stays. Nightly prices in KES."
        type="website"
        image={previewImage('stays.png')}
        url={`${SHOP_ORIGIN}/stays`}
      />

      <section className="bg-[#0B0D12] text-white">
        <div className="mx-auto max-w-7xl px-4 py-10 sm:px-6 lg:px-8">
          <p className="text-sm font-semibold uppercase tracking-wide text-[#e6ff2b]">With our sister company Mahali Stays</p>
          <h1 className="mt-2 text-3xl font-bold text-white sm:text-4xl">Short stays in Kenya</h1>
          <p className="mt-3 max-w-2xl text-gray-300">
            Apartments, studios, villas and cottages in Nairobi, Mombasa, Diani and more. Pick a place here and
            book it on Mahali Stays, where the host confirms your dates.
          </p>
          {options.destinations?.length > 0 && (
            <div className="mt-5 flex flex-wrap gap-2">
              {options.destinations.slice(0, 8).map((d) => (
                <button
                  key={d.name}
                  onClick={() => setFilters({ city: query.city === d.name ? '' : d.name })}
                  className={`rounded-full border px-3 py-1 text-sm ${query.city === d.name ? 'border-[#e6ff2b] bg-[#e6ff2b] text-[#0B0D12]' : 'border-white/20 text-gray-200 hover:border-white/50'}`}
                >
                  {d.name} <span className="opacity-70">({d.count})</span>
                </button>
              ))}
            </div>
          )}
        </div>
      </section>

      <main className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
        <div className="grid grid-cols-2 gap-3 rounded-xl border border-gray-100 bg-white p-4 shadow-sm lg:grid-cols-6">
          <select aria-label="Where" value={query.city || ''} onChange={(e) => setFilters({ city: e.target.value })} className={`${field} col-span-2 lg:col-span-1`}>
            <option value="">Anywhere</option>
            {(options.destinations || []).map((d) => <option key={d.name} value={d.name}>{d.name}</option>)}
          </select>
          <label className="text-xs text-gray-500">
            Check-in
            <input type="date" min={today()} value={query.check_in || ''} onChange={(e) => setDate('check_in', e.target.value)} className={field} />
          </label>
          <label className="text-xs text-gray-500">
            Check-out
            <input type="date" min={query.check_in || today()} value={query.check_out || ''} onChange={(e) => setDate('check_out', e.target.value)} className={field} />
          </label>
          <select aria-label="Guests" value={query.guests || ''} onChange={(e) => setFilters({ guests: e.target.value })} className={field}>
            <option value="">Any number of guests</option>
            {[1, 2, 3, 4, 5, 6, 8, 10, 12].map((n) => <option key={n} value={n}>{n} guest{n === 1 ? '' : 's'}</option>)}
          </select>
          <select aria-label="Kind of place" value={query.type || ''} onChange={(e) => setFilters({ type: e.target.value })} className={field}>
            <option value="">Any kind of place</option>
            {(options.types || []).map((t) => <option key={t.value} value={t.value}>{t.label}</option>)}
          </select>
          <select aria-label="Sort" value={query.sort || ''} onChange={(e) => setFilters({ sort: e.target.value })} className={`${field} col-span-2 lg:col-span-1`}>
            {(options.sorts || [{ value: '', label: 'Recommended' }]).map((s) => (
              <option key={s.value} value={s.value === 'recommended' ? '' : s.value}>{s.label}</option>
            ))}
          </select>
        </div>

        <div className="mt-6 mb-4 flex flex-wrap items-center justify-between gap-2 text-sm text-gray-600">
          <span>{data?.ok ? `${data.total} place${data.total === 1 ? '' : 's'} to stay` : ''}</span>
          {narrowed && (
            <button onClick={() => setFilters({ city: '', guests: '', type: '', sort: '', check_in: '', check_out: '' })} className="font-medium text-blue-700 hover:underline">
              Clear filters
            </button>
          )}
        </div>

        {(failed || (data && !data.ok)) && (
          <Unavailable what="places to stay" partner="Mahali Stays" section="stays" url={data?.browse_url} onRetry={retry} />
        )}
        {!failed && !data && loading && <Loading />}

        {data?.ok && stays.length === 0 && (
          <div className="py-20 text-center">
            <BedDouble className="mx-auto mb-4 h-16 w-16 text-gray-300" />
            <p className="text-gray-600">No places match these filters.</p>
          </div>
        )}

        {stays.length > 0 && (
          <div className={`grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 ${loading ? 'opacity-60' : ''}`}>
            {stays.map((stay) => (
              <PartnerCard
                key={stay.slug}
                href={stay.book_url}
                partner="mahali"
                itemId={stay.slug}
                title={stay.title}
                photo={stay.photo}
                alt={`${stay.title}${stay.city ? ` in ${stay.city}` : ''}`}
                badge={stay.type}
                cta="Book on Mahali Stays"
              >
                <h2 className="text-base font-semibold text-gray-900">{stay.title}</h2>
                <p className="mt-1 text-sm text-gray-500">{[stay.area, stay.city].filter(Boolean).join(', ')}</p>
                <p className="mt-1 text-sm text-gray-500">
                  {[stay.guests && `${stay.guests} guest${stay.guests === 1 ? '' : 's'}`, stay.bedrooms && `${stay.bedrooms} bedroom${stay.bedrooms === 1 ? '' : 's'}`, stay.bathrooms && `${stay.bathrooms} bath${stay.bathrooms === 1 ? '' : 's'}`].filter(Boolean).join(' · ')}
                </p>
                {stay.rating && (
                  <p className="mt-1 flex items-center gap-1 text-sm text-gray-600">
                    <Star className="h-4 w-4 fill-yellow-400 text-yellow-400" /> {stay.rating.average} ({stay.rating.count})
                  </p>
                )}
                <p className="mt-3 text-lg font-bold text-gray-900">{stay.nightly} <span className="text-sm font-normal text-gray-500">a night</span></p>
              </PartnerCard>
            ))}
          </div>
        )}

        {data?.ok && <Pager page={data.page} pages={data.pages} onPage={(p) => setFilters({ page: p > 1 ? p : '' })} label="Pages of places" />}

        <p className="mt-10 text-center text-xs text-gray-500">
          Places are listed and booked on Mahali Stays, a sister company of {STORE_NAME}. The nightly price is the
          host&apos;s; the total for your dates is shown on Mahali Stays.
        </p>
      </main>
    </div>
  );
}
