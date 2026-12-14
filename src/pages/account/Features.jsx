import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Search } from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { useMe } from '../../context/MeContext';
import { APP_SECTIONS, pagesOf } from '../../config/appNav';
import { isStaff } from '../../lib/access';

/** Every signed-in page with a line on what it does, whether or not it is in this person's menu. */
export default function Features() {
  const { user } = useAuth();
  const { me } = useMe();
  const [query, setQuery] = useState('');
  const wanted = query.trim().toLowerCase();

  const sections = APP_SECTIONS.map(section => {
    const off = section.visible && me && !section.visible(me);
    const pages = pagesOf(section, me, isStaff(user))
      .filter(p => !wanted || `${p.label} ${p.about} ${section.label}`.toLowerCase().includes(wanted));
    return { ...section, pages, off };
  }).filter(s => s.pages.length);

  return (
    <div className="mx-auto max-w-5xl">
      <h1 className="text-2xl font-bold text-gray-900">All features</h1>
      <label className="relative mt-4 mb-6 block max-w-md">
        <Search className="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
        <input type="search" value={query} onChange={e => setQuery(e.target.value)} placeholder="Find a feature" aria-label="Find a feature"
          className="w-full rounded-lg border border-gray-300 bg-white py-2 pl-9 pr-3 text-sm focus:ring-2 focus:ring-blue-500" />
      </label>
      {sections.map(section => (
        <section key={section.id} className="mb-8">
          <div className="mb-3 flex flex-wrap items-baseline gap-3">
            <h2 className="text-lg font-bold text-gray-900">{section.label}</h2>
            {section.off && section.start && <Link to={section.start.path} className="text-sm font-semibold text-blue-600">Set this up</Link>}
          </div>
          <ul className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {section.pages.map(page => (
              <li key={page.path}>
                <Link to={page.path} className="flex h-full gap-3 rounded-xl border border-gray-200 bg-white p-4 hover:border-blue-500">
                  <page.icon className="mt-0.5 h-5 w-5 shrink-0 text-blue-600" />
                  <span>
                    <span className="block text-sm font-semibold text-gray-900">{page.label}</span>
                    <span className="block text-sm text-gray-500">{page.about}</span>
                  </span>
                </Link>
              </li>
            ))}
          </ul>
        </section>
      ))}
      {!sections.length && <p className="text-sm text-gray-500">Nothing matches “{query}”.</p>}
    </div>
  );
}
