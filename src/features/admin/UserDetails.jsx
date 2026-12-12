import { useCallback, useEffect, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { ArrowLeft, Trash2 } from 'lucide-react';
import { toast } from 'sonner';
import { api } from '../../services/api';
import { useAuth } from '../../context/AuthContext';
import { ROLE_LABELS } from '../../config/adminNav';
import { can } from '../../lib/access';

const TIERS = ['free', 'day_pass', 'starter', 'professional', 'agency'];
const STATUSES = ['trial', 'active', 'cancelled', 'expired'];
const words = value => (value || '').replace(/_/g, ' ').replace(/^./, c => c.toUpperCase());

const Card = ({ title, children }) => (
  <section className="bg-white border border-gray-200 rounded-xl">
    <h2 className="font-bold text-gray-900 px-4 py-3 border-b border-gray-100">{title}</h2>
    <div className="p-4">{children}</div>
  </section>
);

// One account. Each part appears only for the roles that may use it.
export default function UserDetails() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { user: me } = useAuth();
  const seesMoney = can(me, 'money');

  const [account, setAccount] = useState(null);
  const [payments, setPayments] = useState([]);
  const [plan, setPlan] = useState({ subscription_tier: 'free', subscription_status: 'active' });
  const [error, setError] = useState(null);
  const [busy, setBusy] = useState(false);

  const load = useCallback(async () => {
    try {
      const details = await api.request(`/admin/users/${id}`);
      setAccount(details);
      setPlan({
        subscription_tier: details.subscription_tier || 'free',
        subscription_status: details.subscription_status || 'active',
      });
      if (seesMoney) setPayments((await api.request(`/admin/users/${id}/transactions`)).transactions);
    } catch (err) {
      setError(err.message);
    }
  }, [id, seesMoney]);

  useEffect(() => { load(); }, [load]);

  const run = async (action, done) => {
    setBusy(true);
    try {
      await action();
      toast.success(done);
      await load();
    } catch (err) {
      toast.error(err.message || 'That did not work');
    } finally {
      setBusy(false);
    }
  };

  if (error) return <p className="text-center text-red-600 py-12">{error}</p>;
  if (!account) {
    return <div className="py-20 flex justify-center"><div className="animate-spin rounded-full h-10 w-10 border-b-2 border-indigo-600"></div></div>;
  }

  const isMe = account.id === me.id;
  const isStaffAccount = account.role !== 'user';
  const mayDelete = can(me, 'users.manage') && !isMe && (!isStaffAccount || can(me, 'team'));
  const name = account.name || account.email;

  const changeRole = role => {
    if (!window.confirm(role === 'user' ? `Take ${name} off the team?` : `Make ${name} ${ROLE_LABELS[role]}?`)) return;
    run(() => api.updateUserRole(account.id, role), 'Role changed');
  };

  const remove = async () => {
    if (!window.confirm(`Permanently delete ${name}, with their content and records? This cannot be undone.`)) return;
    setBusy(true);
    try {
      await api.deleteAdminUser(account.id);
      toast.success('User deleted');
      navigate('/admin/users');
    } catch (err) {
      toast.error(err.message || 'Could not delete this user');
      setBusy(false);
    }
  };

  return (
    <div className="space-y-4">
      <Link to="/admin/users" className="inline-flex items-center gap-2 text-sm text-gray-600 hover:text-indigo-600">
        <ArrowLeft size={16} /> All users
      </Link>

      <div className="bg-white border border-gray-200 rounded-xl p-4 sm:p-6">
        <h1 className="text-2xl font-bold text-gray-900">{account.name || 'No name'}</h1>
        <p className="text-sm text-gray-600 break-all">{account.email}</p>
        <div className="flex flex-wrap gap-2 mt-3 text-xs font-semibold">
          {isStaffAccount && <span className="px-2.5 py-1 rounded-full bg-indigo-100 text-indigo-700">{ROLE_LABELS[account.role]}</span>}
          <span className="px-2.5 py-1 rounded-full bg-blue-100 text-blue-700">{words(account.subscription_tier || 'free')} plan</span>
          <span className="px-2.5 py-1 rounded-full bg-gray-100 text-gray-700">{words(account.subscription_status || 'inactive')}</span>
          <span className="px-2.5 py-1 rounded-full bg-gray-100 text-gray-600">Joined {new Date(account.created_at).toLocaleDateString()}</span>
        </div>
      </div>

      <Card title={`Brands (${account.brands.length})`}>
        {account.brands.length ? (
          <ul className="divide-y divide-gray-100 -my-2">
            {account.brands.map(brand => (
              <li key={brand.id} className="py-2">
                <p className="font-medium text-gray-900">{brand.name}</p>
                <p className="text-sm text-gray-500">{brand.industry || 'No industry'}</p>
              </li>
            ))}
          </ul>
        ) : <p className="text-sm text-gray-500">No brands yet.</p>}
      </Card>

      {seesMoney && (
        <>
          <Card title="Subscription">
            <form
              className="flex flex-col sm:flex-row sm:items-end gap-3"
              onSubmit={e => {
                e.preventDefault();
                run(() => api.request(`/admin/users/${id}/subscription`, { method: 'PUT', body: JSON.stringify(plan) }), 'Subscription saved');
              }}
            >
              <label className="text-sm text-gray-600 flex-1">
                Plan
                <select value={plan.subscription_tier} onChange={e => setPlan(p => ({ ...p, subscription_tier: e.target.value }))} className="mt-1 w-full px-3 py-2 border border-gray-200 rounded-lg bg-white">
                  {TIERS.map(t => <option key={t} value={t}>{words(t)}</option>)}
                </select>
              </label>
              <label className="text-sm text-gray-600 flex-1">
                Status
                <select value={plan.subscription_status} onChange={e => setPlan(p => ({ ...p, subscription_status: e.target.value }))} className="mt-1 w-full px-3 py-2 border border-gray-200 rounded-lg bg-white">
                  {STATUSES.map(s => <option key={s} value={s}>{words(s)}</option>)}
                </select>
              </label>
              <button type="submit" disabled={busy} className="px-5 py-2 rounded-lg bg-indigo-600 text-white text-sm font-semibold disabled:opacity-50">Save</button>
            </form>
          </Card>

          <Card title="Payments">
            {payments.length ? (
              <ul className="divide-y divide-gray-100 -my-2">
                {payments.map(tx => (
                  <li key={tx.id} className="py-2 flex justify-between gap-3">
                    <div className="min-w-0">
                      <p className="text-sm font-medium text-gray-900">{tx.plan_id ? `${words(tx.plan_id)} plan` : 'Payment'}</p>
                      <p className="text-xs text-gray-500 break-all">{new Date(tx.created_at).toLocaleDateString()} · {tx.payment_reference}</p>
                    </div>
                    <div className="text-right shrink-0">
                      <p className="text-sm font-semibold text-gray-900">{tx.currency} {Number(tx.amount).toLocaleString()}</p>
                      <p className={`text-xs font-medium ${tx.status === 'success' ? 'text-green-700' : tx.status === 'pending' ? 'text-yellow-700' : 'text-red-700'}`}>{words(tx.status)}</p>
                    </div>
                  </li>
                ))}
              </ul>
            ) : <p className="text-sm text-gray-500">No payments.</p>}
          </Card>
        </>
      )}

      {can(me, 'team') && !isMe && (
        <Card title="Admin access">
          <select aria-label="Role" value={account.role} disabled={busy} onChange={e => changeRole(e.target.value)} className="w-full sm:w-64 px-3 py-2 border border-gray-200 rounded-lg bg-white text-sm">
            {['user', 'operations', 'finance', 'admin'].map(role => <option key={role} value={role}>{ROLE_LABELS[role]}</option>)}
          </select>
        </Card>
      )}

      {mayDelete && (
        <Card title="Delete account">
          <p className="text-sm text-gray-600 mb-3">Removes this user, their content and records for good.</p>
          <button type="button" onClick={remove} disabled={busy} className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-red-100 text-red-700 text-sm font-semibold disabled:opacity-50">
            <Trash2 size={16} /> Delete user
          </button>
        </Card>
      )}
    </div>
  );
}
