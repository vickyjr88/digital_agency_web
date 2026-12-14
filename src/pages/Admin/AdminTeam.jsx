import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { Search, UserPlus } from 'lucide-react';
import { toast } from 'sonner';
import { api } from '../../services/api';
import { useAuth } from '../../context/AuthContext';
import { ROLE_LABELS, ROLE_SUMMARIES } from '../../config/adminNav';

const STAFF = ['admin', 'operations', 'finance'];

// Owners only: who is on the team and what each person looks after.
export default function AdminTeam() {
  const { user: me } = useAuth();
  const [team, setTeam] = useState([]);
  const [loading, setLoading] = useState(true);
  const [query, setQuery] = useState('');
  const [found, setFound] = useState(null);
  const [busy, setBusy] = useState(null);

  const load = useCallback(async () => {
    try {
      const res = await api.getAdminUsers({ role: 'staff', limit: 100, sort_by: 'name', sort_order: 'asc' });
      setTeam(res.users);
    } catch (error) {
      toast.error(error.message || 'Could not load the team');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { load(); }, [load]);

  const search = async (e) => {
    e.preventDefault();
    if (query.trim().length < 3) return toast.error('Type at least 3 letters of a name or email');
    try {
      const res = await api.getAdminUsers({ search: query.trim(), limit: 10 });
      setFound(res.users.filter(u => !STAFF.includes(u.role)));
    } catch (error) {
      toast.error(error.message || 'Search failed');
    }
  };

  const setRole = async (person, role) => {
    const name = person.name || person.email;
    const question = role === 'user'
      ? `Take ${name} off the team? They keep their account but lose all admin access.`
      : `Make ${name} ${ROLE_LABELS[role]}? ${ROLE_SUMMARIES[role]}`;
    if (!window.confirm(question)) return;
    setBusy(person.id);
    try {
      await api.updateUserRole(person.id, role);
      toast.success(role === 'user' ? `${name} is off the team` : `${name} is now ${ROLE_LABELS[role]}`);
      setFound(null);
      setQuery('');
      await load();
    } catch (error) {
      toast.error(error.message || 'Could not change the role');
    } finally {
      setBusy(null);
    }
  };

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-gray-900">Team &amp; roles</h1>
        <p className="text-sm text-gray-600 mt-1">Sellers and creators are not listed here. They manage only their own stores and work.</p>
      </div>

      <div className="grid gap-3 sm:grid-cols-3">
        {STAFF.map(role => (
          <div key={role} className="bg-white border border-gray-200 rounded-xl p-4">
            <p className="font-semibold text-gray-900">{ROLE_LABELS[role]}</p>
            <p className="text-sm text-gray-600 mt-1">{ROLE_SUMMARIES[role]}</p>
          </div>
        ))}
      </div>

      <section className="bg-white border border-gray-200 rounded-xl">
        <h2 className="font-bold text-gray-900 px-4 py-3 border-b border-gray-100">On the team</h2>
        {loading ? (
          <p className="p-4 text-sm text-gray-500">Loading...</p>
        ) : (
          <ul className="divide-y divide-gray-100">
            {team.map(person => (
              <li key={person.id} className="flex flex-col sm:flex-row sm:items-center gap-3 p-4">
                <div className="min-w-0 flex-1">
                  <Link to={`/admin/user/${person.id}`} className="font-medium text-gray-900 hover:text-indigo-600">
                    {person.name || 'No name'}{person.id === me.id && <span className="text-gray-500 font-normal"> (you)</span>}
                  </Link>
                  <p className="text-sm text-gray-500 break-all">{person.email}</p>
                </div>
                {person.id === me.id ? (
                  <span className="text-sm font-semibold text-indigo-700">{ROLE_LABELS[person.role]}</span>
                ) : (
                  <select
                    aria-label={`Role of ${person.name || person.email}`}
                    value={person.role}
                    disabled={busy === person.id}
                    onChange={e => setRole(person, e.target.value)}
                    className="w-full sm:w-48 px-3 py-2 text-sm border border-gray-200 rounded-lg bg-white"
                  >
                    {STAFF.map(role => <option key={role} value={role}>{ROLE_LABELS[role]}</option>)}
                    <option value="user">Remove from team</option>
                  </select>
                )}
              </li>
            ))}
          </ul>
        )}
      </section>

      <section className="bg-white border border-gray-200 rounded-xl p-4">
        <h2 className="font-bold text-gray-900 flex items-center gap-2"><UserPlus size={18} /> Add someone</h2>
        <p className="text-sm text-gray-600 mt-1">They sign up on Volt254 first, then you find them here.</p>
        <form onSubmit={search} className="mt-3 flex gap-2">
          <label className="relative flex-1">
            <Search size={16} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" />
            <input
              type="search"
              value={query}
              onChange={e => setQuery(e.target.value)}
              placeholder="Name or email"
              aria-label="Name or email"
              className="w-full pl-9 pr-3 py-2 text-sm border border-gray-200 rounded-lg"
            />
          </label>
          <button type="submit" className="px-4 py-2 text-sm font-semibold rounded-lg bg-indigo-600 text-white">Find</button>
        </form>

        {found && !found.length && <p className="text-sm text-gray-500 mt-3">Nobody outside the team matches that.</p>}
        {!!found?.length && (
          <ul className="mt-3 divide-y divide-gray-100">
            {found.map(person => (
              <li key={person.id} className="flex flex-col sm:flex-row sm:items-center gap-2 py-3">
                <div className="min-w-0 flex-1">
                  <p className="font-medium text-gray-900">{person.name || 'No name'}</p>
                  <p className="text-sm text-gray-500 break-all">{person.email}</p>
                </div>
                <div className="flex flex-wrap gap-2">
                  {STAFF.map(role => (
                    <button
                      key={role}
                      type="button"
                      disabled={busy === person.id}
                      onClick={() => setRole(person, role)}
                      className="px-3 py-1.5 text-xs font-semibold rounded-lg border border-gray-200 hover:bg-indigo-50"
                    >
                      {ROLE_LABELS[role]}
                    </button>
                  ))}
                </div>
              </li>
            ))}
          </ul>
        )}
      </section>
    </div>
  );
}
