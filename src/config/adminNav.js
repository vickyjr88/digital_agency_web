// Every admin page, in one place: the sidebar, the phone menu, the home screen and the route guards all read this.
// `area` is a name from the server's permission table (backend auth/staff.py). The server enforces it; this only
// decides what to show.
import {
  AlertTriangle, ArrowUpRight, BarChart3, BellRing, Boxes, Cable, FileText, Handshake, Home, KeyRound,
  Megaphone, Network, Package, Receipt, Rss, Share2, ShieldAlert, ShieldCheck, ShoppingCart, Tags, Target,
  UserCheck, Users, Wallet, Store,
} from 'lucide-react';

export const ADMIN_SECTIONS = [
  {
    label: null,
    pages: [
      { path: '/admin', label: 'Home', icon: Home, area: 'overview', exact: true },
      { path: '/admin/analytics', label: 'Analytics', icon: BarChart3, area: 'overview' },
    ],
  },
  {
    label: 'Shopping',
    pages: [
      { path: '/admin/commerce', label: 'Orders', icon: ShoppingCart, area: 'orders' },
      { path: '/admin/products', label: 'Products', icon: Package, area: 'catalogue' },
      { path: '/admin/brands', label: 'Shops & brands', short: 'Shops', icon: Store, area: 'users' },
      { path: '/admin/categories', label: 'Categories', icon: Tags, area: 'catalogue' },
    ],
  },
  {
    label: 'Reach shoppers',
    pages: [
      { path: '/admin/status-kit', label: 'Status kit', icon: Share2, area: 'catalogue' },
      { path: '/admin/social', label: 'Social', icon: Megaphone, area: 'catalogue' },
      { path: '/admin/ad-feeds', label: 'Ad feeds', icon: Rss, area: 'catalogue' },
      { path: '/admin/push', label: 'Push notifications', short: 'Push', icon: BellRing, area: 'push' },
    ],
  },
  {
    label: 'People',
    pages: [
      { path: '/admin/users', label: 'Users', icon: Users, area: 'users' },
      { path: '/admin/team', label: 'Team & roles', short: 'Team', icon: ShieldCheck, area: 'team' },
    ],
  },
  {
    label: 'Money',
    pages: [
      { path: '/admin/withdrawals', label: 'Withdrawals', short: 'Payouts', icon: ArrowUpRight, area: 'money' },
      { path: '/admin/wallet-transactions', label: 'Wallet transactions', short: 'Wallets', icon: Wallet, area: 'money' },
      { path: '/admin/subscriptions', label: 'Subscription payments', short: 'Payments', icon: Receipt, area: 'money' },
      { path: '/admin/affiliate-network', label: 'Affiliate earnings', icon: Network, area: 'money' },
    ],
  },
  {
    label: 'Creators & campaigns',
    pages: [
      { path: '/admin/influencers', label: 'Creators', icon: UserCheck, area: 'marketplace' },
      { path: '/admin/campaigns', label: 'Campaigns', icon: Target, area: 'marketplace' },
      { path: '/admin/bids', label: 'Bids & invites', icon: Handshake, area: 'marketplace' },
      { path: '/admin/packages', label: 'Packages', icon: Boxes, area: 'marketplace' },
      { path: '/admin/disputes', label: 'Disputes', icon: ShieldAlert, area: 'marketplace' },
    ],
  },
  {
    label: 'System',
    pages: [
      { path: '/admin/content', label: 'Generated content', icon: FileText, area: 'marketplace' },
      { path: '/admin/failures', label: 'Failures', icon: AlertTriangle, area: 'marketplace' },
      { path: '/admin/connections', label: 'Connections', icon: Cable, area: 'keys' },
      { path: '/admin/external-services', label: 'Access keys', icon: KeyRound, area: 'keys' },
    ],
  },
];

// What a phone shows along the bottom, in order of preference: the first four this person may open.
export const PHONE_TABS = [
  '/admin', '/admin/commerce', '/admin/products', '/admin/withdrawals', '/admin/brands', '/admin/users', '/admin/disputes',
  '/admin/wallet-transactions', '/admin/subscriptions',
];

export const ROLE_LABELS = { admin: 'Owner', operations: 'Operations', finance: 'Finance', user: 'Not on the team' };

export const ROLE_SUMMARIES = {
  admin: 'Everything, including access keys and who is on the team.',
  operations: 'Users, products, orders, creators, campaigns and disputes. No money.',
  finance: 'Withdrawals, wallets, payments and affiliate earnings. Can look up users and orders.',
};

export const adminPages = () => ADMIN_SECTIONS.flatMap(section => section.pages);

export function pageFor(pathname) {
  if (pathname.startsWith('/admin/user/')) return adminPages().find(p => p.path === '/admin/users');
  return adminPages().find(p => (p.exact ? pathname === p.path : pathname === p.path || pathname.startsWith(`${p.path}/`)));
}
