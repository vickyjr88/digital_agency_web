// Every signed-in page, in one place: the sidebar, the phone menu and "All features" all read this.
// Shopping comes first for everyone. "My shop" and "Promote & earn" appear once someone sets them up.
import {
  BarChart3, Camera, ClipboardCheck, ClipboardList, CreditCard, Download, FileText, Globe, Heart, Home, Inbox,
  LayoutGrid, Link2, Mail, Megaphone, Package, PlusCircle, Repeat, Rocket, Search, Settings, Shield, ShoppingBag,
  Star, Store, Target, TrendingUp, UserCheck, Users, Wallet,
} from 'lucide-react';
import { storePath } from './store';

export const APP_SECTIONS = [
  {
    id: 'shop', label: 'Shopping',
    pages: [
      { path: '/home', label: 'Home', icon: Home, about: 'Your orders, saved products and what is new.' },
      { path: '/shop', label: 'Browse the shop', icon: ShoppingBag, about: 'Search every product from every store.' },
      { path: '/shop/stores', label: 'Stores', icon: Store, about: 'See who is selling.' },
      { path: '/account/orders', label: 'My orders', icon: Package, about: 'What you bought and where each order is.' },
      { path: '/shop/wishlist', label: 'Wishlist', icon: Heart, about: 'Products you saved on this device.' },
      { path: '/shop/digital-library', label: 'Downloads', icon: Download, about: 'E-books and files you paid for.' },
    ],
  },
  {
    id: 'sell', label: 'My shop',
    visible: me => me.shops.length > 0,
    start: { path: '/start/sell', label: 'Start selling', icon: Rocket, about: 'Open your shop in three short steps.' },
    pages: [
      { path: '/sell', label: 'Shop overview', icon: Store, about: 'What needs doing in your shop.' },
      { path: '/affiliate/orders', label: 'Orders to fulfil', icon: ClipboardCheck, about: 'Orders from buyers: set prices, mark them done.' },
      { path: '/affiliate/products', label: 'My products', icon: Package, about: 'Edit, hide or remove what you sell.' },
      { path: '/affiliate/products/create', label: 'Add a product', icon: PlusCircle, about: 'Photos, price, stock and digital files.' },
      { path: '/affiliate/brand-profile', label: 'Shop details', icon: Settings, about: 'WhatsApp number, location, hours and socials.' },
      { path: me => me.shops[0] && storePath(me.shops[0]), label: 'View my shop', icon: Globe, about: 'Your shop as buyers see it.' },
      { path: '/affiliate/analytics', label: 'Sales figures', icon: BarChart3, about: 'Orders, sales and commission for your products.' },
      { path: '/affiliate/pending-approvals', label: 'Creator requests', icon: Inbox, about: 'Creators asking to promote your products.' },
      { path: '/affiliate/influencers', label: 'Creators selling for me', icon: Users, about: 'Who is promoting you and what they bring.' },
    ],
  },
  {
    id: 'earn', label: 'Promote & earn',
    visible: me => !!me.creator,
    start: { path: '/start/earn', label: 'Promote & earn', icon: Megaphone, about: 'Share products or offer your audience to sellers, and get paid.' },
    pages: [
      { path: '/affiliate/my-dashboard', label: 'My performance', icon: BarChart3, about: 'Clicks, sales and commission from your links.' },
      { path: '/affiliate/marketplace', label: 'Products to promote', icon: Search, about: 'Pick products and get your own link.' },
      { path: '/affiliate/my-links', label: 'My links', icon: Link2, about: 'The links you share.' },
      { path: '/affiliate/my-orders', label: 'My earnings', icon: Wallet, about: 'Orders your links brought in.' },
      { path: me => me.creator && `/shop/i/${me.creator.id}`, label: 'My creator shop', icon: Globe, about: 'Your page of recommended products.' },
      { path: '/influencer/dashboard', label: 'My services', icon: Star, about: 'Your creator profile and packages.' },
      { path: '/campaigns/open', label: 'Paid campaigns', icon: Target, about: 'Campaigns you can bid on.' },
      { path: '/campaign-invites', label: 'Invites', icon: Mail, about: 'Sellers who asked you to take part.' },
      { path: '/my-bids', label: 'My bids', icon: FileText, about: 'Bids you sent and their answers.' },
      { path: '/proof-of-work/submit', label: 'Submit proof', icon: Camera, about: 'Show the work you did for a campaign.' },
      { path: '/proof-of-work/my-submissions', label: 'My submissions', icon: ClipboardList, about: 'Proof you sent and whether it was accepted.' },
    ],
  },
  {
    id: 'market', label: 'Marketing', folded: true,
    visible: me => me.shops.length > 0 || me.brands.length > 0,
    pages: [
      { path: '/campaigns/create', label: 'Start a campaign', icon: PlusCircle, about: 'Pay creators to promote you.' },
      { path: '/my-campaigns', label: 'My campaigns', icon: Target, about: 'Campaigns you run and the bids on them.' },
      { path: '/marketplace', label: 'Find creators', icon: UserCheck, about: 'Browse creators and book their packages.' },
      { path: '/proof-of-work/review', label: 'Review proof', icon: ClipboardCheck, about: 'Approve work creators send you.' },
      { path: '/trends', label: 'Trends & posts', icon: TrendingUp, about: 'Write social posts from what is trending.' },
      { path: '/my-brands', label: 'Brand voices', icon: LayoutGrid, about: 'How your generated posts should sound.' },
    ],
  },
  {
    id: 'money', label: 'Money',
    pages: [
      { path: '/wallet', label: 'Wallet', icon: Wallet, about: 'Your balance, deposits and withdrawals.' },
      { path: '/payment-methods', label: 'Payout methods', icon: Repeat, about: 'Where withdrawals are sent.' },
      { path: '/billing', label: 'Plan & billing', icon: CreditCard, about: 'Your subscription and payments.' },
    ],
  },
  {
    id: 'account', label: 'Account',
    pages: [
      { path: '/profile', label: 'Profile', icon: Settings, about: 'Name, email and password.' },
      { path: '/account/features', label: 'All features', icon: LayoutGrid, about: 'Everything you can do here.' },
      { path: '/admin', label: 'Admin', icon: Shield, about: 'Run the platform.', staffOnly: true },
    ],
  },
];

const NOTHING = { shops: [], brands: [], creator: null };

/** A section's pages with their real addresses, without the ones that do not apply. */
export function pagesOf(section, me, staff) {
  return section.pages
    .filter(page => staff || !page.staffOnly)
    .map(page => ({ ...page, path: typeof page.path === 'function' ? page.path(me || NOTHING) : page.path }))
    .filter(page => page.path);
}

/** The menu for this person: sections they use, and one "start" entry for those they could. */
export function menuFor(me, staff) {
  const mine = me || NOTHING;
  return APP_SECTIONS.map(section => {
    if (section.visible && !section.visible(mine)) {
      return section.start ? { id: section.id, label: null, pages: [section.start], start: true } : null;
    }
    return { id: section.id, label: section.label, folded: section.folded, pages: pagesOf(section, mine, staff) };
  }).filter(Boolean);
}

/** The menu entry for an address: the longest one it sits under. */
export function activePath(menu, pathname) {
  return menu.flatMap(s => s.pages.map(p => p.path))
    .filter(path => pathname === path || (path !== '/shop' && pathname.startsWith(`${path}/`)))
    .sort((a, b) => b.length - a.length)[0];
}
