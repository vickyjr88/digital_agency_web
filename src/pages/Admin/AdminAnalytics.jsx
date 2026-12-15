import { useCallback, useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { AlertTriangle, ArrowDownRight, ArrowUpRight, CheckCircle2, ChevronRight, RefreshCw } from 'lucide-react';
import { Bar, BarChart, CartesianGrid, Legend, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import api from '../../services/api';

const RANGES = [[7, '7 days'], [30, '30 days'], [90, '90 days'], [365, '12 months']];
const SOURCES = {
    betech: 'Betech', kype: 'Kype Computers', dripemporium: 'Drip Emporium',
    dripwatches: 'Drip Emporium Watches', nairobigents: 'Nairobi Gents',
};
const BUTTONS = {
    order: 'Order button', inquire: 'Price enquiry', ask: 'E-book enquiry',
    store: 'Message a store', send_order: 'Sent the cart order', chat: 'General chat',
};
const CHANNELS = { whatsapp: 'WhatsApp', online: 'Paid online', form: 'Website form' };
const STATUSES = {
    pending: 'Waiting', contacted: 'Contacted', in_progress: 'In progress', fulfilled: 'Completed',
    shipped: 'Shipped', delivered: 'Delivered', cancelled: 'Cancelled',
};

const num = value => (value ?? 0).toLocaleString('en-KE');
const kes = value => `KES ${Math.round(value || 0).toLocaleString('en-KE')}`;
const plural = (n, one, many = `${one}s`) => `${num(n)} ${n === 1 ? one : many}`;
// Dates from the server have no zone; they are UTC.
const asDate = value => new Date(value.length === 10 ? `${value}T00:00:00` : `${value.replace(/Z$/, '')}Z`);
const shortDate = value => asDate(value).toLocaleDateString('en-KE', { day: 'numeric', month: 'short' });

const VIEWS = [['shop', 'Shop'], ['travel', 'Car hire and stays']];

export default function AdminAnalytics() {
    const [searchParams, setSearchParams] = useSearchParams();
    const view = searchParams.get('view') === 'travel' ? 'travel' : 'shop';
    const [days, setDays] = useState(30);
    const [data, setData] = useState(null);
    const [error, setError] = useState('');
    const [loading, setLoading] = useState(true);

    const load = useCallback(async () => {
        setLoading(true);
        setError('');
        try {
            // The view travels with its numbers, so a switch never shows one view's numbers in the other's layout.
            setData({ view, body: await (view === 'travel' ? api.getTravelAnalytics(days) : api.getShopAnalytics(days)) });
        } catch (err) {
            setError(err.message || 'The numbers could not be loaded.');
        } finally {
            setLoading(false);
        }
    }, [days, view]);
    useEffect(() => { load(); }, [load]);

    return (
        <div className="space-y-6">
            <div className="flex flex-wrap items-center justify-between gap-3">
                <div className="flex flex-wrap items-center gap-3">
                    <h1 className="text-2xl font-bold text-gray-900">Analytics</h1>
                    <div className="flex rounded-lg border border-gray-200 bg-white p-0.5" role="group" aria-label="What to show">
                        {VIEWS.map(([value, label]) => (
                            <button key={value} type="button" aria-pressed={view === value}
                                onClick={() => setSearchParams(value === 'shop' ? {} : { view: value })}
                                className={`rounded-md px-2.5 py-1.5 text-xs font-semibold sm:px-3 sm:text-sm ${view === value ? 'bg-gray-900 text-white' : 'text-gray-600 hover:bg-gray-100'}`}>
                                {label}
                            </button>
                        ))}
                    </div>
                </div>
                <div className="flex items-center gap-2">
                    <div className="flex rounded-lg border border-gray-200 bg-white p-0.5" role="group" aria-label="Period">
                        {RANGES.map(([value, label]) => (
                            <button key={value} type="button" onClick={() => setDays(value)} aria-pressed={days === value}
                                className={`rounded-md px-2.5 py-1.5 text-xs font-semibold sm:px-3 sm:text-sm ${days === value ? 'bg-indigo-600 text-white' : 'text-gray-600 hover:bg-gray-100'}`}>
                                {label}
                            </button>
                        ))}
                    </div>
                    <button type="button" onClick={load} className="rounded-lg p-2 text-gray-500 hover:bg-gray-200" aria-label="Reload">
                        <RefreshCw size={18} className={loading ? 'animate-spin' : ''} />
                    </button>
                </div>
            </div>

            {error && <p className="rounded-xl border border-red-200 bg-red-50 p-4 text-sm text-red-700">{error}</p>}
            {data?.view !== view && loading && <p className="py-20 text-center text-gray-500">Loading data…</p>}
            {data?.view === 'shop' && view === 'shop' && <Report data={data.body} dim={loading} />}
            {data?.view === 'travel' && view === 'travel' && <TravelReport data={data.body} dim={loading} />}
        </div>
    );
}

function Report({ data, dim }) {
    const { shoppers, orders, money, range } = data;
    const before = `previous ${range.days} days`;
    return (
        <div className={`space-y-6 ${dim ? 'opacity-60' : ''}`}>
            <p className="text-sm text-gray-500">
                {data.counting_since
                    ? `Views, taps and searches are counted from ${shortDate(data.counting_since)}. The team's own devices are left out.`
                    : 'Views, taps and searches have only just started being counted. They appear as shoppers use the shop.'}
            </p>

            <Attention data={data} />

            <div className={`grid grid-cols-2 gap-3 md:grid-cols-3 lg:grid-cols-4`}>
                <Stat label="Product views" value={num(shoppers.totals.view)} now={shoppers.totals.view} then={shoppers.comparable ? shoppers.previous.view : null} before={before} />
                <Stat label="WhatsApp taps" value={num(shoppers.totals.whatsapp)} now={shoppers.totals.whatsapp} then={shoppers.comparable ? shoppers.previous.whatsapp : null} before={before} />
                <Stat label="Added to cart" value={num(shoppers.totals.cart)} now={shoppers.totals.cart} then={shoppers.comparable ? shoppers.previous.cart : null} before={before} />
                <Stat label="Saved to wishlist" value={num(shoppers.totals.wishlist)} now={shoppers.totals.wishlist} then={shoppers.comparable ? shoppers.previous.wishlist : null} before={before} />
                <Stat label="Shares" value={num(shoppers.totals.share)} now={shoppers.totals.share} then={shoppers.comparable ? shoppers.previous.share : null} before={before} />
                <Stat label="Searches" value={num(shoppers.totals.search)} now={shoppers.totals.search} then={shoppers.comparable ? shoppers.previous.search : null} before={before} />
                <Stat label="Orders" value={num(orders.total)} now={orders.total} then={orders.previous} before={before} />
                {money && <Stat label="Completed sales" value={kes(orders.completed_value)} now={orders.completed_value} then={orders.previous_completed_value} before={before} />}
            </div>

            <Trends daily={data.daily} days={range.days} />

            <div className="grid gap-6 lg:grid-cols-2">
                <Card title="Most wanted products" note="Ranked by WhatsApp taps, then views">
                    <Table empty="No product has been viewed in this period."
                        columns={['Product', 'Views', 'WhatsApp', 'Cart', 'Saved', 'Shared']}
                        rows={data.top_products.map(p => [<ProductName key={p.id} product={p} />, num(p.views), num(p.whatsapp), num(p.cart), num(p.saved), num(p.shared)])} />
                    {data.viewed_not_asked.length > 0 && (
                        <div className="mt-5 border-t border-gray-100 pt-4">
                            <h3 className="mb-2 text-sm font-semibold text-gray-900">Looked at, but nobody asked</h3>
                            <p className="mb-2 text-xs text-gray-500">Worth checking the price, photos and description.</p>
                            <ul className="space-y-1.5 text-sm">
                                {data.viewed_not_asked.map(p => (
                                    <li key={p.id} className="flex justify-between gap-3"><ProductName product={p} /><span className="shrink-0 text-gray-500">{plural(p.views, 'view')}</span></li>
                                ))}
                            </ul>
                        </div>
                    )}
                </Card>

                <Card title="What people search for">
                    <Table empty="No searches in this period." columns={['Search', 'Times', 'Matches']}
                        rows={data.searches.top.map(t => [t.term, num(t.count), num(t.results)])} />
                    {data.searches.empty.length > 0 && (
                        <div className="mt-5 border-t border-gray-100 pt-4">
                            <h3 className="mb-2 text-sm font-semibold text-gray-900">Found nothing</h3>
                            <p className="mb-2 text-xs text-gray-500">Things people want that the shop does not list, or lists under another name.</p>
                            <div className="flex flex-wrap gap-2">
                                {data.searches.empty.map(t => (
                                    <span key={t.term} className="rounded-full bg-amber-50 px-3 py-1 text-sm text-amber-900">{t.term} · {t.count}</span>
                                ))}
                            </div>
                        </div>
                    )}
                </Card>
            </div>

            <div className="grid gap-6 lg:grid-cols-3">
                <Card title="Where orders come from">
                    <Shares empty="No orders in this period." items={Object.entries(CHANNELS).map(([key, label]) => [label, orders.by_channel[key]])} />
                </Card>
                <Card title="Where those orders stand">
                    <Shares empty="No orders in this period." items={Object.entries(orders.by_status).map(([key, n]) => [STATUSES[key] || key, n])} />
                </Card>
                <Card title="WhatsApp taps by button">
                    <Shares empty="No taps yet." items={Object.entries(shoppers.whatsapp_by_button).map(([key, n]) => [BUTTONS[key] || key, n]).sort((a, b) => b[1] - a[1])} />
                </Card>
            </div>

            {orders.top.length > 0 && (
                <Card title="Best sellers" note="Items ordered in this period, cancelled orders left out">
                    <Shares items={orders.top.map(p => [p.name, p.quantity])} />
                </Card>
            )}

            <Card title="Stores" note="Catalogue today; activity in this period">
                <Table empty="No stores yet."
                    columns={['Store', 'Products', 'Views', 'WhatsApp', 'Orders', ...(money ? ['Sales'] : []), 'No price', 'Out of stock', 'No photo', 'Last change']}
                    rows={data.stores.map(s => [
                        <Link key={s.id} to={`/shop/store/${s.id}`} className="font-medium text-indigo-700 hover:underline">{s.name}</Link>,
                        num(s.products), num(s.views), num(s.whatsapp), num(s.orders), ...(money ? [kes(s.sales)] : []),
                        num(s.price_on_request), num(s.out_of_stock), num(s.no_photo), s.last_change ? shortDate(s.last_change) : '–',
                    ])} />
            </Card>

            <div className="grid gap-6 lg:grid-cols-2">
                <Card title="Categories">
                    <Table empty="No products yet." columns={['Category', 'Products', 'Views', 'WhatsApp']}
                        rows={data.categories.map(c => [c.name, num(c.products), num(c.views), num(c.whatsapp)])} />
                </Card>
                <Card title="Supplier catalogues" note="Products copied from other shops, and when one last changed here">
                    <Table empty="No imported products." columns={['Supplier', 'Products', 'Last change']}
                        rows={data.sources.map(s => [SOURCES[s.source] || s.source, num(s.products), s.last_change ? shortDate(s.last_change) : '–'])} />
                </Card>
            </div>

            <Platform platform={data.platform} days={range.days} />
        </div>
    );
}

const TRAVEL = {
    'car-hire': { title: 'Car hire', page: '/car-hire', partner: 'gari_me', thing: 'Car', taps: 'Taps to gari_me', color: '#4F46E5' },
    stays: { title: 'Short stays', page: '/stays', partner: 'Mahali Stays', thing: 'Place', taps: 'Taps to Mahali Stays', color: '#0D9488' },
};
// The daily keys from the server: car_hire_visit, car_hire_open, car_hire_browse, and the same for stays.
const dayKey = key => key.replace('-', '_');
const tapsOn = (d, key) => d[`${dayKey(key)}_open`] + d[`${dayKey(key)}_browse`];
const percent = (part, whole) => (whole ? `${Math.round((part / whole) * 100)}%` : '–');

/** The car hire (gari_me) and short stays (Mahali Stays) pages: visits, taps through to book, filters and searches. */
function TravelReport({ data, dim }) {
    const { range, sections } = data;
    const before = `previous ${range.days} days`;
    const rows = travelRows(data.daily, range.days);
    const unit = range.days <= 30 ? 'day' : range.days <= 90 ? 'week' : 'month';
    return (
        <div className={`space-y-6 ${dim ? 'opacity-60' : ''}`}>
            <p className="text-sm text-gray-500">
                {data.counting_since
                    ? `Counted from ${shortDate(data.counting_since)}. Booking happens on gari_me and Mahali Stays, so a tap through to them is the last step counted here. The team's own devices are left out.`
                    : 'Visits and taps on the car hire and short stays pages have only just started being counted. They appear as people use the pages.'}
            </p>

            {sections.map(section => {
                const about = TRAVEL[section.key];
                const { totals, previous } = section;
                const taps = totals.open + totals.browse;
                const then = key => (data.comparable ? previous[key] : null);
                return (
                    <div key={section.key} className="grid grid-cols-2 gap-3 md:grid-cols-3 lg:grid-cols-5">
                        <h2 className="col-span-full text-lg font-bold text-gray-900">
                            {about.title} <span className="text-sm font-normal text-gray-500">volt254.co.ke{about.page} · booked on {about.partner}</span>
                        </h2>
                        <Stat label="Page visits" value={num(totals.visit)} now={totals.visit} then={then('visit')} before={before} />
                        <Stat label={about.taps} value={num(taps)} now={taps} then={data.comparable ? previous.open + previous.browse : null} before={before} />
                        <Stat label="Taps per visit" value={percent(taps, totals.visit)} />
                        <Stat label="Searches" value={num(totals.search)} now={totals.search} then={then('search')} before={before} />
                        <Stat label="Filters picked" value={num(totals.filter)} now={totals.filter} then={then('filter')} before={before} />
                    </div>
                );
            })}

            <div className="grid gap-4 lg:grid-cols-2">
                {sections.map(section => {
                    const about = TRAVEL[section.key];
                    const series = [[`${dayKey(section.key)}_visits`, 'Page visits', '#CBD5E1'], [`${dayKey(section.key)}_taps`, about.taps, about.color]];
                    return (
                        <Card key={section.key} title={`${about.title} by ${unit}`}>
                            {rows.every(r => !r[series[0][0]] && !r[series[1][0]]) ? (
                                <p className="flex h-52 items-center justify-center text-sm text-gray-500">None in this period.</p>
                            ) : (
                                <div className="h-52">
                                    <ResponsiveContainer width="100%" height="100%">
                                        <BarChart data={rows} margin={{ top: 4, right: 4, bottom: 0, left: -18 }} barCategoryGap={2}>
                                            <CartesianGrid vertical={false} stroke="#f3f4f6" />
                                            <XAxis dataKey="label" tickLine={false} stroke="#9CA3AF" fontSize={11} minTickGap={24}
                                                tickFormatter={label => label.replace('Week of ', '')} />
                                            <YAxis allowDecimals={false} tickLine={false} axisLine={false} stroke="#9CA3AF" fontSize={11} />
                                            <Tooltip cursor={{ fill: '#f3f4f6' }} formatter={(value, name) => [num(value), name]} />
                                            <Legend wrapperStyle={{ fontSize: 12 }} />
                                            {series.map(([key, name, fill]) => (
                                                <Bar key={key} dataKey={key} name={name} fill={fill} radius={[4, 4, 0, 0]} maxBarSize={20} isAnimationActive={false} />
                                            ))}
                                        </BarChart>
                                    </ResponsiveContainer>
                                </div>
                            )}
                        </Card>
                    );
                })}
            </div>

            <Card title={`By ${unit}`} note="Taps count each car or place opened on the partner's site, and taps through to the partner's own list.">
                <div className="max-h-80 overflow-y-auto">
                    <Table columns={[unit[0].toUpperCase() + unit.slice(1), 'Car hire visits', 'Taps to gari_me', 'Stays visits', 'Taps to Mahali Stays']}
                        rows={[...rows].reverse().map(r => [r.label, num(r.car_hire_visits), num(r.car_hire_taps), num(r.stays_visits), num(r.stays_taps)])} />
                </div>
            </Card>

            {sections.map(section => {
                const about = TRAVEL[section.key];
                return (
                    <div key={section.key} className="grid gap-6 lg:grid-cols-3">
                        <Card title={`${about.title}: most tapped`} note={`${about.thing}s opened on ${about.partner} to book`}>
                            <Table empty={`No ${about.thing.toLowerCase()} has been tapped in this period.`} columns={[about.thing, 'Taps']}
                                rows={section.top_listings.map(l => [l.name, num(l.opens)])} />
                        </Card>
                        <Card title={`${about.title}: filters picked`}>
                            <Shares empty="No filters picked in this period." items={section.filters.map(f => [f.filter, f.count])} />
                        </Card>
                        <Card title={`${about.title}: searches`}>
                            <Table empty="No searches in this period." columns={['Search', 'Times', 'Matches']}
                                rows={section.searches.map(t => [t.term, num(t.count), num(t.results)])} />
                        </Card>
                    </div>
                );
            })}
        </div>
    );
}

/** Daily figures, grouped by week or month for long periods as the shop's charts are. */
function travelRows(daily, days) {
    const rows = daily.map(d => ({
        date: d.date,
        car_hire_visits: d.car_hire_visit, car_hire_taps: tapsOn(d, 'car-hire'),
        stays_visits: d.stays_visit, stays_taps: tapsOn(d, 'stays'),
    }));
    if (days <= 30) return rows.map(r => ({ ...r, label: shortDate(r.date) }));
    const groups = new Map();
    rows.forEach((r, i) => {
        const key = days <= 90 ? Math.floor((rows.length - 1 - i) / 7) : r.date.slice(0, 7);
        const label = days <= 90 ? `Week of ${shortDate(r.date)}` : asDate(r.date).toLocaleDateString('en-KE', { month: 'short', year: '2-digit' });
        const group = groups.get(key) || { label, car_hire_visits: 0, car_hire_taps: 0, stays_visits: 0, stays_taps: 0 };
        ['car_hire_visits', 'car_hire_taps', 'stays_visits', 'stays_taps'].forEach(k => { group[k] += r[k]; });
        groups.set(key, group);
    });
    return [...groups.values()];
}

/** Things someone can act on today, most pressing first. */
function Attention({ data }) {
    const { orders, stores, searches, sources, platform } = data;
    const total = key => stores.reduce((sum, s) => sum + s[key], 0);
    const weekAgo = Date.now() - 7 * 24 * 3600 * 1000;
    const stale = sources.filter(s => s.last_change && asDate(s.last_change).getTime() < weekAgo);
    const items = [
        orders.waiting && [`${plural(orders.waiting, 'order has', 'orders have')} been waiting more than a day`, '/admin/commerce'],
        orders.awaiting_price && [`${plural(orders.awaiting_price, 'WhatsApp order needs', 'WhatsApp orders need')} a price`, '/admin/commerce'],
        searches.empty.length && [`Searches that found nothing: ${searches.empty.slice(0, 4).map(t => `“${t.term}”`).join(', ')}`],
        total('out_of_stock') && [`${plural(total('out_of_stock'), 'listed product is', 'listed products are')} out of stock`, '/admin/products'],
        total('price_on_request') && [`${plural(total('price_on_request'), 'product has', 'products have')} no price, so shoppers must ask`, '/admin/products'],
        total('no_photo') && [`${plural(total('no_photo'), 'product has', 'products have')} no photo`, '/admin/products'],
        stale.length && [`No change in over a week from: ${stale.map(s => SOURCES[s.source] || s.source).join(', ')}`],
        platform.social_posts.ready && [`${plural(platform.social_posts.ready, 'social post is', 'social posts are')} ready but not posted`, '/admin/social'],
        platform.subscriptions?.not_completed.count && [`${plural(platform.subscriptions.not_completed.count, 'subscription payment was', 'subscription payments were')} started and not completed`],
    ].filter(Boolean);

    return (
        <Card title="Needs attention">
            {items.length === 0 ? (
                <p className="flex items-center gap-2 text-sm text-gray-600"><CheckCircle2 size={16} className="text-green-600" /> Nothing needs attention.</p>
            ) : (
                <ul className="divide-y divide-gray-100">
                    {items.map(([text, to]) => (
                        <li key={text} className="flex items-center gap-3 py-2.5 text-sm text-gray-800">
                            <AlertTriangle size={16} className="shrink-0 text-amber-500" />
                            <span className="min-w-0 flex-1">{text}</span>
                            {to && <Link to={to} className="flex shrink-0 items-center text-indigo-700 hover:underline">Open <ChevronRight size={14} /></Link>}
                        </li>
                    ))}
                </ul>
            )}
        </Card>
    );
}

function Stat({ label, value, now, then, before }) {
    let change = null;
    if (then != null && then > 0) {
        const percent = Math.round(((now - then) / then) * 100);
        const Arrow = percent >= 0 ? ArrowUpRight : ArrowDownRight;
        change = percent === 0 ? `Same as ${before}` : (
            <span className={`inline-flex items-center gap-0.5 ${percent > 0 ? 'text-green-700' : 'text-red-700'}`}>
                <Arrow size={13} />{Math.abs(percent)}% <span className="text-gray-500">vs {before}</span>
            </span>
        );
    } else if (then === 0) {
        change = `None in the ${before}`;
    }
    return (
        <div className="rounded-xl border border-gray-100 bg-white p-4 shadow-sm">
            <p className="text-sm font-medium text-gray-500">{label}</p>
            <p className="mt-1 text-2xl font-bold text-gray-900">{value}</p>
            {change && <p className="mt-1 text-xs text-gray-500">{change}</p>}
        </div>
    );
}

/** Long periods are shown by week or month, so each bar stays readable. */
function grouped(daily, days) {
    if (days <= 30) return daily.map(d => ({ ...d, label: shortDate(d.date) }));
    const groups = new Map();
    daily.forEach((d, i) => {
        const key = days <= 90 ? Math.floor((daily.length - 1 - i) / 7) : d.date.slice(0, 7);
        const label = days <= 90
            ? shortDate(d.date)
            : asDate(d.date).toLocaleDateString('en-KE', { month: 'short', year: '2-digit' });
        const group = groups.get(key) || { label: days <= 90 ? `Week of ${label}` : label, views: 0, whatsapp: 0, orders: 0 };
        group.views += d.views;
        group.whatsapp += d.whatsapp;
        group.orders += d.orders;
        groups.set(key, group);
    });
    return [...groups.values()];
}

function Trends({ daily, days }) {
    const rows = grouped(daily, days);
    const unit = days <= 30 ? 'day' : days <= 90 ? 'week' : 'month';
    const series = [['views', 'Product views'], ['whatsapp', 'WhatsApp taps'], ['orders', 'Orders']];
    return (
        <div>
            <div className="grid gap-4 lg:grid-cols-3">
                {series.map(([key, title]) => (
                    <Card key={key} title={`${title} by ${unit}`}>
                        {rows.every(r => !r[key]) ? (
                            <p className="flex h-44 items-center justify-center text-sm text-gray-500">None in this period.</p>
                        ) : (
                            <div className="h-44">
                                <ResponsiveContainer width="100%" height="100%">
                                    <BarChart data={rows} margin={{ top: 4, right: 4, bottom: 0, left: -18 }} barCategoryGap={2}>
                                        <CartesianGrid vertical={false} stroke="#f3f4f6" />
                                        <XAxis dataKey="label" tickLine={false} stroke="#9CA3AF" fontSize={11} minTickGap={24}
                                            tickFormatter={label => label.replace('Week of ', '')} />
                                        <YAxis allowDecimals={false} tickLine={false} axisLine={false} stroke="#9CA3AF" fontSize={11} />
                                        <Tooltip cursor={{ fill: '#f3f4f6' }} formatter={value => [num(value), title]} />
                                        <Bar dataKey={key} fill="#4F46E5" radius={[4, 4, 0, 0]} maxBarSize={28} isAnimationActive={false} />
                                    </BarChart>
                                </ResponsiveContainer>
                            </div>
                        )}
                    </Card>
                ))}
            </div>
            <details className="mt-2">
                <summary className="cursor-pointer text-sm text-indigo-700">Show these as a table</summary>
                <div className="mt-2 max-h-72 overflow-y-auto rounded-xl border border-gray-100 bg-white p-4">
                    <Table columns={[unit[0].toUpperCase() + unit.slice(1), 'Views', 'WhatsApp', 'Orders']}
                        rows={rows.map(r => [r.label, num(r.views), num(r.whatsapp), num(r.orders)])} />
                </div>
            </details>
        </div>
    );
}

function Card({ title, note, children }) {
    return (
        <section className="min-w-0 rounded-xl border border-gray-100 bg-white p-4 shadow-sm sm:p-5">
            <h2 className="font-bold text-gray-900">{title}</h2>
            {note && <p className="mt-0.5 text-xs text-gray-500">{note}</p>}
            <div className="mt-3">{children}</div>
        </section>
    );
}

/** The first column names the row; the rest are figures. */
function Table({ columns, rows, empty }) {
    if (!rows.length) return <p className="py-2 text-sm text-gray-500">{empty}</p>;
    return (
        <div className="overflow-x-auto">
            <table className="w-full text-sm">
                <thead>
                    <tr className="border-b border-gray-100 text-xs text-gray-500">
                        {columns.map((c, i) => <th key={c} scope="col" className={`whitespace-nowrap pb-2 font-medium ${i ? 'pl-3 text-right' : 'text-left'}`}>{c}</th>)}
                    </tr>
                </thead>
                <tbody className="divide-y divide-gray-50">
                    {rows.map((row, r) => (
                        <tr key={r}>
                            {row.map((cell, i) => (
                                <td key={columns[i]} className={`py-2 align-top ${i ? 'whitespace-nowrap pl-3 text-right tabular-nums text-gray-700' : 'min-w-[8rem] break-words text-gray-900'}`}>{cell}</td>
                            ))}
                        </tr>
                    ))}
                </tbody>
            </table>
        </div>
    );
}

/** Labelled bars, longest first as given, each with its number. */
function Shares({ items, empty }) {
    const shown = items.filter(([, n]) => n > 0);
    if (!shown.length) return <p className="py-2 text-sm text-gray-500">{empty}</p>;
    const most = Math.max(...shown.map(([, n]) => n));
    return (
        <ul className="space-y-3">
            {shown.map(([label, n]) => (
                <li key={label} className="text-sm">
                    <div className="flex justify-between gap-3"><span className="min-w-0 truncate text-gray-700">{label}</span><span className="font-semibold text-gray-900">{num(n)}</span></div>
                    <div className="mt-1 h-2 rounded-full bg-gray-100"><div className="h-2 rounded-full bg-indigo-600" style={{ width: `${(n / most) * 100}%` }} /></div>
                </li>
            ))}
        </ul>
    );
}

function ProductName({ product }) {
    return (
        <span className="min-w-0">
            <Link to={`/shop/p/${product.slug}`} className="line-clamp-2 text-indigo-700 hover:underline">{product.name}</Link>
            {product.store && <span className="block text-xs text-gray-500">{product.store}</span>}
        </span>
    );
}

function Platform({ platform, days }) {
    const kinds = Object.entries(platform.users_by_type).map(([kind, n]) => `${num(n)} ${kind}`).join(', ');
    const facts = [
        ['Accounts', num(platform.users), kinds],
        ['New accounts', num(platform.new_users), `last ${days} days`],
        ['Affiliate links', num(platform.affiliate_links), `${plural(platform.affiliate_clicks, 'click')} in ${days} days`],
        ['Campaigns', num(platform.campaigns), plural(platform.bids, 'bid')],
        ['Content generated', num(platform.content_generated), `last ${days} days`],
        ['Social posts', num(Object.values(platform.social_posts).reduce((a, b) => a + b, 0)), `${num(platform.social_posts.posted || 0)} posted`],
        ...(platform.subscriptions ? [['Subscriptions paid', kes(platform.subscriptions.paid.value), `${plural(platform.subscriptions.paid.count, 'payment')} in ${days} days`]] : []),
    ];
    return (
        <Card title="Accounts and the rest of the platform">
            <dl className="grid grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-4">
                {facts.map(([label, value, note]) => (
                    <div key={label}>
                        <dt className="text-xs text-gray-500">{label}</dt>
                        <dd className="text-xl font-bold text-gray-900">{value}</dd>
                        <dd className="text-xs text-gray-500">{note}</dd>
                    </div>
                ))}
            </dl>
        </Card>
    );
}
