import { useState } from 'react';
import { Car, Search, ShieldCheck } from 'lucide-react';
import SEO from '../../components/SEO';
import { previewImage, SHOP_ORIGIN, STORE_NAME } from '../../config/store';
import { travelApi } from '../../services/travelApi';
import { Loading, Pager, PartnerCard, Unavailable } from './TravelParts';
import { field } from './travelStyles';
import { usePartnerList } from './usePartnerList';

const KEYS = ['q', 'county', 'category', 'driver', 'sort', 'page'];
const load = (query) => travelApi.carHire(query);

/** Cars for hire from gari_me, our sister company. Each car is booked with its operator on gari_me. */
export default function CarHire() {
  const { data, failed, loading, query, setFilters, retry } = usePartnerList(load, KEYS, 'car-hire');
  const [words, setWords] = useState(query.q || '');
  const options = data?.options || {};
  const cars = data?.items || [];
  const narrowed = KEYS.some((key) => key !== 'page' && query[key]);

  return (
    <div className="min-h-screen bg-gray-50">
      <SEO
        title={`Car hire in Kenya — ${STORE_NAME}`}
        description="Hire a car in Kenya: saloons, SUVs, vans and 4x4s from operators on gari_me. Book with the operator. Daily rates in KES."
        type="website"
        image={previewImage('car-hire.png')}
        url={`${SHOP_ORIGIN}/car-hire`}
      />

      <section className="bg-[#0B0D12] text-white">
        <div className="mx-auto max-w-7xl px-4 py-10 sm:px-6 lg:px-8">
          <p className="text-sm font-semibold uppercase tracking-wide text-[#e6ff2b]">With our sister company gari_me</p>
          <h1 className="mt-2 text-3xl font-bold text-white sm:text-4xl">Car hire in Kenya</h1>
          <p className="mt-3 max-w-2xl text-gray-300">
            Saloons, SUVs, vans and 4x4s from fleet operators on gari_me. Pick a car here and finish the booking
            with the operator on gari_me: the quote, the agreement and the deposit are theirs.
          </p>
        </div>
      </section>

      <main className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
        <form
          className="grid grid-cols-1 gap-3 rounded-xl border border-gray-100 bg-white p-4 shadow-sm sm:grid-cols-2 lg:grid-cols-6"
          onSubmit={(e) => { e.preventDefault(); setFilters({ q: words.trim() }); }}
        >
          <label className="relative lg:col-span-2">
            <span className="sr-only">Search cars</span>
            <Search className="pointer-events-none absolute left-3 top-2.5 h-4 w-4 text-gray-400" />
            <input value={words} onChange={(e) => setWords(e.target.value)} maxLength={60} placeholder="Search, e.g. Prado or Noah" className={`${field} pl-9`} />
          </label>
          <select aria-label="County" value={query.county || ''} onChange={(e) => setFilters({ county: e.target.value })} className={field}>
            <option value="">Any county</option>
            {(options.counties || []).map((c) => <option key={c} value={c}>{c}</option>)}
          </select>
          <select aria-label="Kind of car" value={query.category || ''} onChange={(e) => setFilters({ category: e.target.value })} className={field}>
            <option value="">Any kind</option>
            {(options.categories || []).map((c) => <option key={c.value} value={c.value}>{c.label}</option>)}
          </select>
          <select aria-label="Driver" value={query.driver || ''} onChange={(e) => setFilters({ driver: e.target.value })} className={field}>
            <option value="">Self-drive or driver</option>
            {(options.drivers || []).map((c) => <option key={c.value} value={c.value}>{c.label}</option>)}
          </select>
          <select aria-label="Sort" value={query.sort || ''} onChange={(e) => setFilters({ sort: e.target.value })} className={field}>
            {(options.sorts || [{ value: '', label: 'Recommended' }]).map((c) => (
              <option key={c.value} value={c.value === 'relevance' ? '' : c.value}>{c.label}</option>
            ))}
          </select>
        </form>

        <div className="mt-6 mb-4 flex flex-wrap items-center justify-between gap-2 text-sm text-gray-600">
          <span>{data?.ok ? `${data.total} car${data.total === 1 ? '' : 's'} for hire` : ''}</span>
          {narrowed && (
            <button onClick={() => { setWords(''); setFilters({ q: '', county: '', category: '', driver: '', sort: '' }); }} className="font-medium text-blue-700 hover:underline">
              Clear filters
            </button>
          )}
        </div>

        {(failed || (data && !data.ok)) && (
          <Unavailable what="cars" partner="gari_me" section="car-hire" url={data?.browse_url} onRetry={retry} />
        )}
        {!failed && !data && loading && <Loading />}

        {data?.ok && cars.length === 0 && (
          <div className="py-20 text-center">
            <Car className="mx-auto mb-4 h-16 w-16 text-gray-300" />
            <p className="text-gray-600">No cars match these filters.</p>
          </div>
        )}

        {cars.length > 0 && (
          <div className={`grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 ${loading ? 'opacity-60' : ''}`}>
            {cars.map((car) => (
              <PartnerCard
                key={car.slug}
                href={car.book_url}
                partner="garime"
                itemId={car.slug}
                title={car.title}
                photo={car.photo}
                alt={`${car.title}${car.place ? ` in ${car.place}` : ''}`}
                badge={car.driver}
                cta="Request on gari_me"
              >
                <h2 className="text-base font-semibold text-gray-900">{car.title}{car.year ? ` ${car.year}` : ''}</h2>
                <p className="mt-1 text-sm text-gray-500">
                  {[car.category, car.transmission, car.seats && `${car.seats} seats`].filter(Boolean).join(' · ')}
                </p>
                {car.place && <p className="mt-1 text-sm text-gray-500">{car.place}</p>}
                {car.operator && (
                  <p className="mt-1 flex items-center gap-1 text-xs text-gray-500">
                    {car.operator_verified && <ShieldCheck className="h-3.5 w-3.5 text-green-600" />} {car.operator}
                  </p>
                )}
                <p className="mt-3 text-lg font-bold text-gray-900">{car.daily_rate} <span className="text-sm font-normal text-gray-500">a day</span></p>
                {car.out_of_town_rate && (
                  <p className="mt-0.5 text-sm text-gray-600">
                    {car.out_of_town_rate} a day if it leaves {car.hire_city || 'the hire town'}
                  </p>
                )}
              </PartnerCard>
            ))}
          </div>
        )}

        {data?.ok && <Pager page={data.page} pages={data.pages} onPage={(p) => setFilters({ page: p > 1 ? p : '' })} label="Car pages" />}

        <p className="mt-10 text-center text-xs text-gray-500">
          Cars are listed and let by independent fleet operators on gari_me, a sister company of {STORE_NAME}.
          The price shown is the operator&apos;s daily rate, confirmed in their quote. Some cars cost more a day when they leave the town they are hired in.
        </p>
      </main>
    </div>
  );
}
