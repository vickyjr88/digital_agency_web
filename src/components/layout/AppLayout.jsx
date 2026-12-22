import { useEffect } from 'react';
import { useLocation, Outlet } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import AccountLayout from './AccountLayout';
import PublicNavbar from './PublicNavbar';
import PublicFooter from './PublicFooter';
import StoreNavbar from './StoreNavbar';
import StoreFooter from './StoreFooter';
import FloatingWhatsApp from '../FloatingWhatsApp';
import { isShopPage } from '../../config/store';
import { Helmet } from 'react-helmet-async';
import { robotsFor } from '../SEO/indexing';

// Pages that look the same signed in or out: no account menu on these.
const PUBLIC_ROUTES = ['/', '/about', '/contact', '/privacy', '/delete-data', '/terms', '/security', '/api', '/integrations', '/careers', '/shop', '/car-hire', '/stays'];

export default function AppLayout() {
  const { isAuthenticated, loading } = useAuth();
  const location = useLocation();

  const isPublicRoute = PUBLIC_ROUTES.some(route =>
    location.pathname === route || location.pathname.startsWith(route + '/')
  );
  const isAdminRoute = location.pathname.startsWith('/admin');
  const inAccount = isAuthenticated && !isPublicRoute && !isAdminRoute;

  // The Volt254 colours and fonts apply to the shop and to signed-in pages. Set on
  // <body> so the cart drawer, which sits outside this layout, is themed too.
  const themed = !isAdminRoute && (inAccount || isShopPage(location.pathname));
  useEffect(() => {
    document.body.classList.toggle('volt', themed);
    return () => document.body.classList.remove('volt');
  }, [themed]);

  // The admin has its own layout.
  if (isAdminRoute) {
    return (
      <div className="min-h-screen bg-gray-50">
        <Helmet>
          <title>Volt254 admin</title>
          <meta name="robots" content="noindex, nofollow" />
        </Helmet>
        <Outlet />
      </div>
    );
  }

  if (inAccount) return <AccountLayout />;

  // Signed in but not yet confirmed: wait, rather than flash the public menu.
  if (loading && !isPublicRoute && localStorage.getItem('token')) {
    return (
      <div className="initial-loader">
        <div className="spinner"></div>
      </div>
    );
  }

  // The shop has its own menu and footer, so shoppers never land in the platform marketing.
  const shop = isShopPage(location.pathname);
  return (
    <div className="min-h-screen flex flex-col bg-white">
      <Helmet>
        <meta name="robots" content={robotsFor(location.pathname, location.search)} />
      </Helmet>
      {shop ? <StoreNavbar /> : <PublicNavbar />}
      <main className="flex-1 pt-0">
        <Outlet />
      </main>
      {shop ? <StoreFooter /> : <PublicFooter />}
      <FloatingWhatsApp />
    </div>
  );
}
