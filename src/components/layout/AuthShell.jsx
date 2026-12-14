import { useEffect } from 'react';
import { Link } from 'react-router-dom';
import { Helmet } from 'react-helmet-async';
import { Heart, MessageCircle, Store } from 'lucide-react';
import { STORE_NAME } from '../../config/store';
import VoltLogo from './VoltLogo';

const PERKS = [
  [Heart, 'Save what you like and find it again'],
  [MessageCircle, 'Order on WhatsApp and keep track of it'],
  [Store, 'Open your own shop when you are ready'],
];

/** The frame for signing in and signing up. */
export default function AuthShell({ title, intro, page, children }) {
  useEffect(() => {
    document.body.classList.add('volt');
    return () => document.body.classList.remove('volt');
  }, []);
  return (
    <div className="flex min-h-screen flex-col bg-gray-50 text-left">
      <Helmet>
        <title>{`${page} — ${STORE_NAME}`}</title>
        <meta name="robots" content="noindex, nofollow" />
      </Helmet>
      <header className="flex h-16 items-center justify-between bg-[#0B0D12] px-4 sm:px-6">
        <Link to="/shop" aria-label={`${STORE_NAME} home`}><VoltLogo /></Link>
        <Link to="/shop" className="text-sm font-medium text-gray-300 hover:text-white">Browse the shop</Link>
      </header>
      <main className="mx-auto flex w-full max-w-md flex-1 flex-col justify-center px-4 py-8">
        <div className="rounded-2xl border border-gray-200 bg-white p-6 sm:p-8">
          <h1 className="text-2xl font-bold text-gray-900">{title}</h1>
          <p className="mb-6 mt-1 text-sm text-gray-600">{intro}</p>
          {children}
        </div>
        <ul className="mt-6 space-y-2 px-2">
          {PERKS.map(([Icon, text]) => (
            <li key={text} className="flex items-center gap-3 text-sm text-gray-600"><Icon className="h-4 w-4 shrink-0 text-gray-900" /> {text}</li>
          ))}
        </ul>
      </main>
    </div>
  );
}
