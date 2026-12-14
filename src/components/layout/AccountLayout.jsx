import { useEffect, useState } from 'react';
import { Link, Outlet, useLocation, useNavigate } from 'react-router-dom';
import { Helmet } from 'react-helmet-async';
import { ChevronDown, Heart, Home, LogOut, Menu, Package, ShoppingBag, Store, X } from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { useMe } from '../../context/MeContext';
import { useWishlist } from '../../context/WishlistContext';
import { activePath, menuFor } from '../../config/appNav';
import { isStaff } from '../../lib/access';
import { STORE_NAME } from '../../config/store';
import { robotsFor } from '../SEO/indexing';
import CartButton from '../shop/CartButton';
import SearchBox from '../shop/SearchBox';
import VoltLogo from './VoltLogo';

// The shop search, from any signed-in page.
function HeaderSearch() {
  const navigate = useNavigate();
  const { pathname } = useLocation();
  const [query, setQuery] = useState('');
  useEffect(() => setQuery(''), [pathname]);
  const go = params => { setQuery(''); navigate(`/shop?${new URLSearchParams(params)}`); };
  return (
    <SearchBox id="account-search" placeholder="Search the shop…" className="min-w-0 flex-1 max-w-xl"
      value={query} onChange={setQuery}
      onCategory={name => go({ cat: name })} onSeeAll={() => go({ q: query.trim() })} />
  );
}

function Entry({ page, active }) {
  return (
    <Link to={page.path} aria-current={active ? 'page' : undefined}
      className={`flex items-center gap-3 rounded-lg px-3 py-2 text-sm font-medium ${active ? 'bg-blue-50 text-blue-700' : 'text-gray-600 hover:bg-gray-50'}`}>
      <page.icon size={18} className="shrink-0" /> {page.label}
    </Link>
  );
}

function SideMenu({ menu, current }) {
  return (
    <nav aria-label="Account" className="flex-1 overflow-y-auto px-3 py-3">
      {menu.map(section => {
        const list = section.pages.map(page => <Entry key={page.path} page={page} active={current === page.path} />);
        if (section.start) return <div key={section.id} className="mt-3 rounded-lg border border-dashed border-gray-300">{list}</div>;
        if (section.folded) {
          return (
            <details key={section.id} className="group mt-3" open={section.pages.some(p => p.path === current) || undefined}>
              <summary className="flex cursor-pointer list-none items-center justify-between px-3 py-1 text-[11px] font-bold uppercase tracking-wider text-gray-400">
                {section.label} <ChevronDown size={14} className="transition-transform group-open:rotate-180" />
              </summary>
              {list}
            </details>
          );
        }
        return (
          <div key={section.id} className="mt-3">
            <p className="px-3 py-1 text-[11px] font-bold uppercase tracking-wider text-gray-400">{section.label}</p>
            {list}
          </div>
        );
      })}
    </nav>
  );
}

function Who() {
  const { user, logout } = useAuth();
  return (
    <div className="border-t border-gray-100 p-3">
      <p className="truncate px-3 text-sm font-semibold text-gray-900">{user?.name || user?.email}</p>
      <p className="truncate px-3 pb-1 text-xs text-gray-500">{user?.email}</p>
      <button type="button" onClick={() => { logout(); window.location.assign('/shop'); }}
        className="flex w-full items-center gap-3 rounded-lg px-3 py-2 text-sm font-medium text-red-600 hover:bg-red-50">
        <LogOut size={16} /> Sign out
      </button>
    </div>
  );
}

/** The frame around every signed-in page. Search, cart and the shop stay one tap away. */
export default function AccountLayout() {
  const { user } = useAuth();
  const { me } = useMe();
  const { count } = useWishlist();
  const { pathname, search } = useLocation();
  const [open, setOpen] = useState(false);
  const menu = menuFor(me, isStaff(user));
  const current = activePath(menu, pathname);
  const label = menu.flatMap(s => s.pages).find(p => p.path === current)?.label;

  useEffect(() => { setOpen(false); window.scrollTo(0, 0); }, [pathname]);
  useEffect(() => {
    document.body.style.overflow = open ? 'hidden' : '';
    return () => { document.body.style.overflow = ''; };
  }, [open]);

  const sells = !!me?.shops.length;
  const tabs = [
    { path: '/home', label: 'Home', icon: Home },
    { path: '/shop', label: 'Shop', icon: ShoppingBag },
    { path: '/account/orders', label: 'Orders', icon: Package },
    { path: sells ? '/sell' : '/start/sell', label: sells ? 'My shop' : 'Sell', icon: Store },
  ];

  return (
    <div className="min-h-screen bg-gray-50 text-left">
      <Helmet>
        <title>{`${label || 'My account'} — ${STORE_NAME}`}</title>
        <meta name="robots" content={robotsFor(pathname, search)} />
      </Helmet>

      <header className="fixed inset-x-0 top-0 z-40 flex h-16 items-center gap-2 bg-[#0B0D12] px-3 sm:gap-4 sm:px-6">
        <Link to="/home" aria-label={`${STORE_NAME} home`} className="shrink-0 lg:w-56"><VoltLogo compact /></Link>
        <HeaderSearch />
        <div className="ml-auto flex shrink-0 items-center gap-1 sm:gap-2">
          <Link to="/shop" className="hidden px-2 font-medium text-gray-300 hover:text-white md:block">Shop</Link>
          <Link to="/shop/wishlist" aria-label={`Wishlist, ${count} item${count === 1 ? '' : 's'}`} title="Wishlist" className="relative rounded-lg p-2 text-white hover:bg-white/10">
            <Heart className="h-6 w-6" />
            {count > 0 && <span className="absolute -right-1 -top-1 flex h-5 min-w-[1.25rem] items-center justify-center rounded-full bg-red-500 px-1 text-xs font-bold text-white">{count}</span>}
          </Link>
          <CartButton />
        </div>
      </header>

      <aside className="fixed bottom-0 left-0 top-16 z-30 hidden w-64 flex-col border-r border-gray-200 bg-white lg:flex">
        <SideMenu menu={menu} current={current} />
        <Who />
      </aside>

      <main className="px-4 pb-24 pt-20 sm:px-6 lg:ml-64 lg:px-8 lg:pb-10 lg:pt-24">
        <Outlet />
      </main>

      <nav aria-label="Shortcuts" className="fixed inset-x-0 bottom-0 z-30 flex border-t border-gray-200 bg-white lg:hidden" style={{ paddingBottom: 'env(safe-area-inset-bottom)' }}>
        {tabs.map(tab => (
          <Link key={tab.label} to={tab.path} className={`flex flex-1 flex-col items-center gap-0.5 py-2 text-[11px] font-medium ${pathname === tab.path ? 'text-blue-600' : 'text-gray-500'}`}>
            <tab.icon size={20} /> {tab.label}
          </Link>
        ))}
        <button type="button" onClick={() => setOpen(true)} className="flex flex-1 flex-col items-center gap-0.5 py-2 text-[11px] font-medium text-gray-500">
          <Menu size={20} /> Menu
        </button>
      </nav>

      {open && (
        <div className="fixed inset-0 z-50 lg:hidden" role="dialog" aria-modal="true" aria-label="Menu">
          <button type="button" aria-label="Close menu" className="absolute inset-0 bg-black/40" onClick={() => setOpen(false)} />
          <div className="absolute inset-y-0 right-0 flex w-[85%] max-w-xs flex-col bg-white shadow-xl">
            <div className="flex items-center justify-between border-b border-gray-100 px-4 py-3">
              <p className="font-bold text-gray-900">Menu</p>
              <button type="button" aria-label="Close menu" onClick={() => setOpen(false)} className="rounded-lg p-2 text-gray-600 hover:bg-gray-100"><X size={20} /></button>
            </div>
            <SideMenu menu={menu} current={current} />
            <Who />
          </div>
        </div>
      )}
    </div>
  );
}
