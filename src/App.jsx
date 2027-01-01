import { BrowserRouter as Router, Routes, Route, Navigate, useLocation } from 'react-router-dom';
import Signup from './pages/auth/Signup';
import { AuthProvider, useAuth } from './context/AuthContext';
import { FeatureFlagProvider } from './context/FeatureFlagContext';
import { PostHogProvider } from './context/PostHogContext';
import { Toaster } from 'sonner';
import AppLayout from './components/layout/AppLayout';
import CartDrawer from './components/shop/CartDrawer';
import { CartProvider } from './context/CartContext';
import { WishlistProvider } from './context/WishlistContext';
import { MeProvider } from './context/MeContext';
import Home from './pages/account/Home';
import MyOrders from './pages/account/MyOrders';
import SellHome from './pages/account/SellHome';
import Features from './pages/account/Features';
import VerifyEmail from './pages/account/VerifyEmail';
import Welcome from './pages/start/Welcome';
import SellWizard from './pages/start/SellWizard';
import EarnStart from './pages/start/EarnStart';
import { isShopHost } from './config/store';
import CarHire from './pages/Travel/CarHire';
import ShortStays from './pages/Travel/ShortStays';

// Pages
import Dashboard from './pages/dashboard/Dashboard';
import CreateBrand from './pages/dashboard/CreateBrand';
import BrandDetails from './pages/dashboard/BrandDetails';
import EditBrand from './pages/dashboard/EditBrand';

import EditContent from './pages/dashboard/EditContent';
import BillingCallback from './pages/dashboard/BillingCallback';
import Login from './pages/auth/Login';
import ForgotPassword from './pages/auth/ForgotPassword';
import LandingPage from './pages/home/LandingPage';
import UserDetails from './features/admin/UserDetails';

// Marketplace Pages
import Marketplace from './pages/Marketplace/Marketplace';
import InfluencerOnboarding from './pages/Influencer/InfluencerOnboarding';
import InfluencerDashboard from './pages/Influencer/InfluencerDashboard';
import InfluencerProfile from './pages/Influencer/InfluencerProfile';
import CreatePackage from './pages/Influencer/CreatePackage';
import PackageDetail from './pages/Package/PackageDetail';
import CampaignDetail from './pages/Campaign/CampaignDetail';
import CampaignDetailRouter from './pages/Campaign/CampaignDetailRouter';
import BrandDashboard from './pages/Brand/BrandDashboard';
import Wallet from './pages/Wallet/Wallet';
import AdminCommerce, { AdminOrders } from './pages/Admin/AdminCommerce';
import AdminSubscriptionTransactions from './pages/Admin/AdminSubscriptionTransactions';
import AdminWalletTransactions from './pages/Admin/AdminWalletTransactions';
import AdminAffiliateOverview from './pages/Admin/AdminAffiliateOverview';
import AdminUsersList from './features/admin/AdminUsersList';
import AdminBrandsList from './features/admin/AdminBrandsList';
import AdminTeam from './pages/Admin/AdminTeam';
import ResponsiveTables from './components/ResponsiveTables';
import AdminLayout, { RequireArea } from './components/admin/AdminLayout';
import AdminDashboard from './pages/Admin/AdminDashboard';
import AdminAnalytics from './pages/Admin/AdminAnalytics';

// Open Campaigns (Bidding System)
import CreateCampaign from './pages/OpenCampaigns/CreateCampaign';
import OpenCampaignsList from './pages/OpenCampaigns/OpenCampaignsList';
import OpenCampaignDetail from './pages/OpenCampaigns/OpenCampaignDetail';
import ContentGenerator from './pages/OpenCampaigns/ContentGenerator';
import EditGeneratedContent from './pages/Campaign/EditGeneratedContent';

// Proof of Work
import SubmitProof from './pages/ProofOfWork/SubmitProof';
import MySubmissions from './pages/ProofOfWork/MySubmissions';
import ReviewProof from './pages/ProofOfWork/ReviewProof';

// Wallet & Payments
import PaymentMethods from './pages/Wallet/PaymentMethods';

// Admin
import AdminWithdrawals from './pages/Admin/AdminWithdrawals';

// Bids
import MyBids from './pages/Bids/MyBids';
import CampaignInvites from './pages/Bids/CampaignInvites';

// Admin Pages
import AdminCampaigns from './pages/Admin/AdminCampaigns';
import AdminBids from './pages/Admin/AdminBids';
import AdminDisputes from './pages/Admin/AdminDisputes';
import AdminCategories from './pages/Admin/AdminCategories';
import AdminExternalServices from './pages/Admin/AdminExternalServices';
import AdminConnections from './pages/Admin/AdminConnections';
import AdminSocial from './pages/Admin/AdminSocial';
import AdminPush from './pages/Admin/AdminPush';
import AdminStatusKit from './pages/Admin/AdminStatusKit';
import AdminAdFeeds from './pages/Admin/AdminAdFeeds';

// Affiliate Commerce Pages
import BrandProfileSetup from './pages/AffiliateCommerce/BrandProfile/BrandProfileSetup';
import ProductsList from './pages/AffiliateCommerce/Products/ProductsList';
import PendingApprovals from './pages/AffiliateCommerce/Products/PendingApprovals';
import CreateProduct from './pages/AffiliateCommerce/Products/CreateProduct';
import EditProduct from './pages/AffiliateCommerce/Products/EditProduct';
import ProductMarketplace from './pages/AffiliateCommerce/Products/ProductMarketplace';
import BrandOrders from './pages/AffiliateCommerce/Orders/BrandOrders';
import InfluencerOrders from './pages/AffiliateCommerce/Orders/InfluencerOrders';
import PlaceOrder from './pages/AffiliateCommerce/Orders/PlaceOrder';
import PaymentVerify from './pages/AffiliateCommerce/Orders/PaymentVerify';
import DigitalLibrary from './pages/AffiliateCommerce/Orders/DigitalLibrary';
import BrandAffiliateDashboard from './pages/AffiliateCommerce/Analytics/BrandDashboard';
import BrandInfluencers from './pages/AffiliateCommerce/Influencers/BrandInfluencers';
import InfluencerAffiliateDashboard from './pages/AffiliateCommerce/Analytics/InfluencerDashboard';
import PublicShop from './pages/AffiliateCommerce/Shop/PublicShop';
import BrandStorefront from './pages/AffiliateCommerce/Shop/BrandStorefront';
import ShopStores from './pages/AffiliateCommerce/Shop/ShopStores';
import ShopWishlist from './pages/AffiliateCommerce/Shop/ShopWishlist';
import InfluencerStorefront from './pages/AffiliateCommerce/Shop/InfluencerStorefront';
import MyLinks from './pages/AffiliateCommerce/MyLinks/MyLinks';

// Public Pages
import About from './pages/public/About';
import Contact from './pages/public/Contact';
import Privacy from './pages/public/Privacy';
import DeleteData from './pages/public/DeleteData';
import Terms from './pages/public/Terms';
import Security from './pages/public/Security';
import API from './pages/public/API';
import Integrations from './pages/public/Integrations';
import Careers from './pages/public/Careers';




// Protected Route Component (Simplified for now)
function ProtectedRoute({ children }) {
  const { isAuthenticated, loading } = useAuth();
  const { pathname, search } = useLocation();
  if (loading) return (
    <div className="initial-loader">
      <div className="spinner"></div>
      <p>Verifying Access...</p>
    </div>
  );
  // Come back here after signing in.
  return isAuthenticated ? children : <Navigate to={`/login?next=${encodeURIComponent(pathname + search)}`} replace />;
}

// Admin Route Component
// Signed-in pages are padded by their frame; public ones need their own.
function PageContainer({ children }) {
  const { isAuthenticated } = useAuth();
  if (isAuthenticated) return children;
  return (
    <div className="p-4 sm:p-6 md:p-8">
      {children}
    </div>
  );
}

function App() {
  return (
    <AuthProvider>
      <FeatureFlagProvider>
        <Toaster richColors position="top-right" />
        <ResponsiveTables />
        <Router>
          <PostHogProvider>
            <CartProvider>
            <WishlistProvider>
            <MeProvider>
            <CartDrawer />
            <Routes>
              {/* Auth routes - no layout */}
              <Route path="/login" element={<Login />} />
              <Route path="/forgot-password" element={<ForgotPassword />} />
              <Route path="/signup" element={<Signup />} />

              {/* All other routes wrapped in AppLayout */}
              <Route element={<AppLayout />}>
                <Route path="/" element={isShopHost ? <Navigate to="/shop" replace /> : <LandingPage />} />

                {/* Public Pages */}
                <Route path="/about" element={<About />} />
                <Route path="/contact" element={<Contact />} />
                <Route path="/privacy" element={<Privacy />} />
                <Route path="/delete-data" element={<DeleteData />} />
                <Route path="/terms" element={<Terms />} />
                <Route path="/security" element={<Security />} />
                <Route path="/api" element={<API />} />
                <Route path="/integrations" element={<Integrations />} />
                <Route path="/careers" element={<Careers />} />
                {/* Signed-in home, orders, selling and the set-up steps */}
                {[
                  ['/home', <Home />],
                  ['/account/orders', <MyOrders />],
                  ['/account/features', <Features />],
                  ['/account/verify-email', <VerifyEmail />],
                  ['/sell', <SellHome />],
                  ['/welcome', <Welcome />],
                  ['/start/sell', <SellWizard />],
                  ['/start/earn', <EarnStart />],
                ].map(([path, page]) => (
                  <Route key={path} path={path} element={<ProtectedRoute>{page}</ProtectedRoute>} />
                ))}
                <Route path="/account" element={<Navigate to="/home" replace />} />
                <Route path="/dashboard" element={<Navigate to="/home" replace />} />
                <Route path="/trends" element={
                  <ProtectedRoute>
                    <PageContainer><Dashboard defaultTab="trends" /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/my-brands" element={
                  <ProtectedRoute>
                    <PageContainer><Dashboard defaultTab="brands" /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/billing" element={
                  <ProtectedRoute>
                    <PageContainer><Dashboard defaultTab="billing" /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/profile" element={
                  <ProtectedRoute>
                    <PageContainer><Dashboard defaultTab="profile" /></PageContainer>
                  </ProtectedRoute>
                } />
                {/* Admin: one layout; each page names the area (backend auth/staff.py) it belongs to */}
                <Route path="/admin" element={<AdminLayout />}>
                  {[
                    ['', 'overview', <AdminDashboard key="overview" tab="overview" />],
                    ['analytics', 'overview', <AdminAnalytics />],
                    ['commerce', 'orders', <AdminOrders />],
                    ['products', 'catalogue', <AdminCommerce key="products" tab="products" />],
                    ['categories', 'catalogue', <AdminCategories />],
                    ['influencers', 'marketplace', <AdminDashboard key="influencers" tab="influencers" />],
                    ['campaigns', 'marketplace', <AdminCampaigns />],
                    ['bids', 'marketplace', <AdminBids />],
                    ['packages', 'marketplace', <AdminDashboard key="packages" tab="packages" />],
                    ['disputes', 'marketplace', <AdminDisputes />],
                    ['withdrawals', 'money', <AdminWithdrawals />],
                    ['wallet-transactions', 'money', <AdminWalletTransactions />],
                    ['subscriptions', 'money', <AdminSubscriptionTransactions />],
                    ['affiliate-network', 'money', <AdminAffiliateOverview />],
                    ['users', 'users', <AdminUsersList />],
                    ['user/:id', 'users', <UserDetails />],
                    ['brands', 'users', <AdminBrandsList />],
                    ['team', 'team', <AdminTeam />],
                    ['content', 'marketplace', <AdminDashboard key="content" tab="content" />],
                    ['failures', 'marketplace', <AdminDashboard key="failures" tab="failures" />],
                    ['connections', 'keys', <AdminConnections />],
                    ['status-kit', 'catalogue', <AdminStatusKit />],
                    ['ad-feeds', 'catalogue', <AdminAdFeeds />],
                    ['social', 'catalogue', <AdminSocial />],
                    ['push', 'push', <AdminPush />],
                    ['external-services', 'keys', <AdminExternalServices />],
                  ].map(([path, area, page]) => (
                    <Route key={path} path={path || undefined} index={!path} element={<RequireArea area={area}>{page}</RequireArea>} />
                  ))}
                </Route>

                {/* Brand Pages wrapped in Dashboard for Sidebar */}
                <Route path="/dashboard/brands/new" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="brands">
                        <CreateBrand />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/dashboard/brands/:id" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="brands">
                        <BrandDetails />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/dashboard/brands/:id/edit" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="brands">
                        <EditBrand />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/dashboard/content/:id/edit" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="brands">
                        <EditContent />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/dashboard/billing/callback" element={
                  <ProtectedRoute>
                    <PageContainer><BillingCallback /></PageContainer>
                  </ProtectedRoute>
                } />

                {/* =================================================================== */}
                {/* MARKETPLACE ROUTES */}
                {/* =================================================================== */}

                {/* Marketplace Browse (Public, but login recommended) */}
                <Route path="/marketplace" element={
                  <PageContainer><Marketplace /></PageContainer>
                } />
                <Route path="/marketplace/influencer/:influencerId" element={
                  <PageContainer><InfluencerProfile /></PageContainer>
                } />
                <Route path="/marketplace/package/:packageId" element={
                  <PageContainer><PackageDetail /></PageContainer>
                } />




                {/* =================================================================== */}
                {/* AFFILIATE COMMERCE ROUTES */}
                {/* =================================================================== */}

                {/* Brand Affiliate Commerce */}
                <Route path="/affiliate/brand-profile" element={
                  <ProtectedRoute>
                    <PageContainer><BrandProfileSetup /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/affiliate/products" element={
                  <ProtectedRoute>
                    <PageContainer><ProductsList /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/affiliate/pending-approvals" element={
                  <ProtectedRoute>
                    <PageContainer><PendingApprovals /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/affiliate/products/create" element={
                  <ProtectedRoute>
                    <PageContainer><CreateProduct /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/affiliate/products/edit/:id" element={
                  <ProtectedRoute>
                    <PageContainer><EditProduct /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/affiliate/orders" element={
                  <ProtectedRoute>
                    <PageContainer><BrandOrders /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/affiliate/influencers" element={
                  <ProtectedRoute>
                    <PageContainer><BrandInfluencers /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/affiliate/analytics" element={
                  <ProtectedRoute>
                    <PageContainer><BrandAffiliateDashboard /></PageContainer>
                  </ProtectedRoute>
                } />

                {/* Influencer Affiliate Commerce */}
                <Route path="/affiliate/marketplace" element={
                  <ProtectedRoute>
                    <PageContainer><ProductMarketplace /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/affiliate/my-orders" element={
                  <ProtectedRoute>
                    <PageContainer><InfluencerOrders /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/affiliate/my-dashboard" element={
                  <ProtectedRoute>
                    <PageContainer><InfluencerAffiliateDashboard /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/affiliate/my-links" element={
                  <ProtectedRoute>
                    <PageContainer><MyLinks /></PageContainer>
                  </ProtectedRoute>
                } />

                {/* Public Affiliate Commerce (Shop & Customer Order Page) */}
                <Route path="/shop" element={
                  <PublicShop />
                } />
                <Route path="/shop/p/:slug" element={
                  <PlaceOrder />
                } />
                <Route path="/shop/stores" element={<ShopStores />} />

                {/* Car hire from Garime and short stays from Mahali Stays, booked on those sites */}
                <Route path="/car-hire" element={<CarHire />} />
                <Route path="/stays" element={<ShortStays />} />
                <Route path="/shop/wishlist" element={<ShopWishlist />} />
                <Route path="/shop/store/:brandProfileId" element={
                  <BrandStorefront />
                } />
                <Route path="/shop/i/:influencerId" element={
                  <InfluencerStorefront />
                } />
                <Route path="/shop/payment/verify" element={
                  <PaymentVerify />
                } />

                {/* Digital Library (Customer Downloads) */}
                <Route path="/shop/digital-library" element={
                  <DigitalLibrary />
                } />



                {/* Public Influencer Profile by ID (short URL) */}
                {/* This MUST come before specific /influencer/* routes,
                  but React Router v6 correctly prefers static segments first */}

                {/* Influencer Onboarding */}
                <Route path="/influencer/onboarding" element={
                  <ProtectedRoute>
                    <PageContainer><InfluencerOnboarding /></PageContainer>
                  </ProtectedRoute>
                } />

                {/* Influencer Dashboard */}
                <Route path="/influencer/dashboard" element={
                  <ProtectedRoute>
                    <PageContainer><Dashboard defaultTab="influencer" /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/influencer/profile" element={
                  <ProtectedRoute>
                    <PageContainer><Dashboard defaultTab="influencer" /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/influencer/packages" element={
                  <ProtectedRoute>
                    <PageContainer><Dashboard defaultTab="influencer" /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/influencer/packages/new" element={
                  <ProtectedRoute>
                    <PageContainer><CreatePackage /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/influencer/packages/:packageId/edit" element={
                  <ProtectedRoute>
                    <PageContainer><CreatePackage /></PageContainer>
                  </ProtectedRoute>
                } />

                {/* Public influencer profile — dynamic, keep after all static /influencer/* paths */}
                <Route path="/influencer/:influencerId" element={
                  <PageContainer><InfluencerProfile /></PageContainer>
                } />

                {/* Wallet - Now part of Dashboard */}
                <Route path="/wallet" element={
                  <ProtectedRoute>
                    <PageContainer><Dashboard defaultTab="wallet" /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/wallet/callback" element={
                  <ProtectedRoute>
                    <PageContainer><Dashboard defaultTab="wallet" /></PageContainer>
                  </ProtectedRoute>
                } />

                {/* Campaigns */}
                <Route path="/campaigns" element={
                  <ProtectedRoute>
                    <BrandDashboard />
                  </ProtectedRoute>
                } />
                <Route path="/campaigns/:campaignId" element={
                  <PageContainer><CampaignDetailRouter /></PageContainer>
                } />

                {/* Open Campaign Creation */}
                <Route path="/campaigns/create" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="campaigns">
                        <CreateCampaign />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />

                {/* Direct Links for Sidebar */}
                <Route path="/my-campaigns" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="campaigns">
                        <BrandDashboard />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/campaign-invites" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="campaigns">
                        <CampaignInvites />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/my-bids" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="campaigns">
                        <MyBids />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />

                <Route path="/campaigns/open" element={
                  <ProtectedRoute>
                    <PageContainer><OpenCampaignsList /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/campaigns/open/:campaignId" element={
                  <PageContainer><OpenCampaignDetail /></PageContainer>
                } />
                <Route path="/content/generate" element={
                  <ProtectedRoute>
                    <PageContainer><ContentGenerator /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/campaign-content/:contentId/edit" element={
                  <ProtectedRoute>
                    <PageContainer><EditGeneratedContent /></PageContainer>
                  </ProtectedRoute>
                } />

                {/* Proof of Work */}
                <Route path="/proof-of-work/submit" element={
                  <ProtectedRoute>
                    <PageContainer><SubmitProof /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/proof-of-work/my-submissions" element={
                  <ProtectedRoute>
                    <PageContainer><MySubmissions /></PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/proof-of-work/review" element={
                  <ProtectedRoute>
                    <PageContainer><ReviewProof /></PageContainer>
                  </ProtectedRoute>
                } />

                {/* Payment Methods */}
                <Route path="/payment-methods" element={
                  <ProtectedRoute>
                    <PageContainer><PaymentMethods /></PageContainer>
                  </ProtectedRoute>
                } />

                {/* Brand Dashboard */}
                <Route path="/brand-dashboard" element={
                  <ProtectedRoute>
                    <BrandDashboard />
                  </ProtectedRoute>
                } />

                {/* Add direct brand routes for public/legacy links */}
                <Route path="/brand/:id" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="brands">
                        <BrandDetails />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/brand/:id/edit" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="brands">
                        <EditBrand />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />
                <Route path="/brands/new" element={
                  <ProtectedRoute>
                    <PageContainer>
                      <Dashboard defaultTab="brands">
                        <CreateBrand />
                      </Dashboard>
                    </PageContainer>
                  </ProtectedRoute>
                } />
              </Route>
            </Routes>
            </MeProvider>
            </WishlistProvider>
            </CartProvider>
          </PostHogProvider>
        </Router>
      </FeatureFlagProvider>
    </AuthProvider>
  );
}

export default App;

