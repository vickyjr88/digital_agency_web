import { useEffect, useMemo, useState } from 'react';
import { Link, Navigate, Outlet, useLocation, useNavigate } from 'react-router-dom';
import { ArrowLeft, LogOut, Menu, Search, ShoppingBag, X, Zap } from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { ADMIN_SECTIONS, PHONE_TABS, ROLE_LABELS, adminPages, pageFor } from '../../config/adminNav';
import { can, isStaff } from '../../lib/access';

// Guards one admin page. The server refuses the data anyway; this stops an empty or broken screen appearing.
export function RequireArea({ area, children }) {
  const { user } = useAuth();
  if (can(user, area)) return children;
  return (
    <div className="max-w-md mx-auto text-center bg-white border border-gray-200 rounded-2xl p-8 mt-8">
      <h2 className="text-lg font-bold text-gray-900">Not part of your role</h2>
      <p className="text-sm text-gray-600 mt-2">Ask an owner if you need this page.</p>
      <Link to="/admin" className="inline-block mt-4 px-4 py-2 rounded-lg bg-indigo-600 text-white text-sm font-semibold">
        Admin home
      </Link>
    </div>
  );
}

function Menus({ user, onNavigate }) {
  const { pathname } = useLocation();
  const [query, setQuery] = useState('');
  const current = pageFor(pathname)?.path;
  const wanted = query.trim().toLowerCase();

  const sections = ADMIN_SECTIONS
    .map(section => ({
      ...section,
      pages: section.pages.filter(p => can(user, p.area) &&
        (!wanted || p.label.toLowerCase().includes(wanted) || section.label?.toLowerCase().includes(wanted))),
    }))
    .filter(section => section.pages.length);

  return (
    <>
      <div className="px-4 pt-3">
        <label className="relative block">
          <Search size={15} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" />
          <input
            type="search"
            value={query}
            onChange={e => setQuery(e.target.value)}
            placeholder="Find a page"
            aria-label="Find an admin page"
            className="w-full pl-9 pr-3 py-2 text-sm rounded-lg border border-gray-200 bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500"
          />
        </label>
      </div>
      <nav aria-label="Admin" className="flex-1 overflow-y-auto px-3 py-2">
        {sections.map(section => (
          <div key={section.label ?? 'top'} className="mb-2">
            {section.label && (
              <p className="px-3 pt-3 pb-1 text-[11px] font-bold uppercase tracking-wider text-gray-400">{section.label}</p>
            )}
            {section.pages.map(page => (
              <Link
                key={page.path}
                to={page.path}
                onClick={onNavigate}
                aria-current={current === page.path ? 'page' : undefined}
                className={`flex items-center gap-3 px-3 py-2.5 rounded-lg text-sm font-medium ${current === page.path ? 'bg-indigo-50 text-indigo-700' : 'text-gray-600 hover:bg-gray-50'}`}
              >
                <page.icon size={18} /> {page.label}
              </Link>
            ))}
          </div>
        ))}
        {!sections.length && <p className="px-3 py-4 text-sm text-gray-500">No page matches.</p>}
      </nav>
    </>
  );
}

function Account({ user }) {
  const { logout } = useAuth();
  const navigate = useNavigate();
  return (
    <div className="border-t border-gray-100 p-3">
      <div className="px-3 pb-2">
        <p className="text-sm font-semibold text-gray-900 truncate">{user.name || user.email}</p>
        <p className="text-xs text-gray-500">{ROLE_LABELS[user.role]}</p>
      </div>
      <Link to="/shop" className="flex items-center gap-3 px-3 py-2 rounded-lg text-sm text-gray-600 hover:bg-gray-50">
        <ShoppingBag size={16} /> View the shop
      </Link>
      <Link to="/home" className="flex items-center gap-3 px-3 py-2 rounded-lg text-sm text-gray-600 hover:bg-gray-50">
        <ArrowLeft size={16} /> Leave admin
      </Link>
      <button
        type="button"
        onClick={() => { logout(); navigate('/login'); }}
        className="w-full flex items-center gap-3 px-3 py-2 rounded-lg text-sm text-red-600 hover:bg-red-50"
      >
        <LogOut size={16} /> Sign out
      </button>
    </div>
  );
}

const Brand = () => (
  <Link to="/admin" className="flex items-center gap-2">
    <span className="w-8 h-8 rounded-lg bg-[#0B0D12] text-[#E6FF2B] flex items-center justify-center"><Zap size={18} fill="currentColor" /></span>
    <span className="font-bold text-gray-900">Volt254 admin</span>
  </Link>
);

export default function AdminLayout() {
  const { user, isAuthenticated, loading } = useAuth();
  const { pathname } = useLocation();
  const [open, setOpen] = useState(false);

  useEffect(() => { setOpen(false); window.scrollTo(0, 0); }, [pathname]);
  useEffect(() => {
    document.body.style.overflow = open ? 'hidden' : '';
    return () => { document.body.style.overflow = ''; };
  }, [open]);

  const tabs = useMemo(() => PHONE_TABS
    .map(path => adminPages().find(p => p.path === path))
    .filter(p => p && can(user, p.area))
    .slice(0, 4), [user]);

  if (loading) {
    return <div className="initial-loader"><div className="spinner"></div><p>Checking your access...</p></div>;
  }
  if (!isAuthenticated) return <Navigate to="/login" replace />;
  if (!isStaff(user)) return <Navigate to="/home" replace />;

  const page = pageFor(pathname);

  return (
    <div className="min-h-screen bg-gray-50 text-left">
      <aside className="hidden lg:flex fixed inset-y-0 left-0 w-64 flex-col bg-white border-r border-gray-200 z-30">
        <div className="px-5 py-4 border-b border-gray-100"><Brand /></div>
        <Menus user={user} />
        <Account user={user} />
      </aside>

      <header className="lg:hidden sticky top-0 z-30 h-14 flex items-center justify-between gap-3 px-4 bg-white border-b border-gray-200">
        <Brand />
        <span className="text-xs font-semibold text-indigo-700 bg-indigo-50 rounded-full px-2.5 py-1">{ROLE_LABELS[user.role]}</span>
      </header>

      <main className="lg:pl-64">
        <div className="max-w-7xl mx-auto p-4 sm:p-6 lg:p-8 pb-24 lg:pb-8">
          <Outlet />
        </div>
      </main>

      <nav
        aria-label="Admin shortcuts"
        className="lg:hidden fixed bottom-0 inset-x-0 z-30 flex bg-white border-t border-gray-200"
        style={{ paddingBottom: 'env(safe-area-inset-bottom)' }}
      >
        {tabs.map(tab => (
          <Link
            key={tab.path}
            to={tab.path}
            className={`flex-1 flex flex-col items-center gap-0.5 py-2 text-[11px] font-medium ${page?.path === tab.path ? 'text-indigo-600' : 'text-gray-500'}`}
          >
            <tab.icon size={20} />
            {tab.short ?? tab.label}
          </Link>
        ))}
        <button type="button" onClick={() => setOpen(true)} className="flex-1 flex flex-col items-center gap-0.5 py-2 text-[11px] font-medium text-gray-500">
          <Menu size={20} />
          Menu
        </button>
      </nav>

      {open && (
        <div className="lg:hidden fixed inset-0 z-50" role="dialog" aria-modal="true" aria-label="Admin menu">
          <button type="button" aria-label="Close menu" className="absolute inset-0 bg-black/40" onClick={() => setOpen(false)} />
          <div className="absolute inset-y-0 right-0 w-[85%] max-w-xs bg-white flex flex-col shadow-xl">
            <div className="flex items-center justify-between px-4 py-3 border-b border-gray-100">
              <Brand />
              <button type="button" aria-label="Close menu" onClick={() => setOpen(false)} className="p-2 rounded-lg text-gray-600 hover:bg-gray-100">
                <X size={20} />
              </button>
            </div>
            <Menus user={user} onNavigate={() => setOpen(false)} />
            <Account user={user} />
          </div>
        </div>
      )}
    </div>
  );
}
