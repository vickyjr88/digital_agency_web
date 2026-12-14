import { useState } from 'react';
import { api } from '../../services/api';
import { useNavigate, useSearchParams, Link } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import AuthShell from '../../components/layout/AuthShell';
import { Label, field, primary } from '../../components/account/Wizard';
import { safeNext } from '../../utils/safeNext';

export default function Signup({ onSignup } = {}) {
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const next = safeNext(params.get('next'));
  const { register } = useAuth();
  const [form, setForm] = useState({ name: '', email: '', password: '' });
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  const change = event => setForm(current => ({ ...current, [event.target.name]: event.target.value }));

  const handleSubmit = async (event) => {
    event.preventDefault();
    setError('');
    if (form.password.length < 8) {
      setError('Use a password of at least 8 characters.');
      return;
    }
    setLoading(true);
    try {
      // Everyone starts as a shopper. Selling and creator set-up happen in the welcome steps.
      const result = await register({ ...form, user_type: 'brand' });
      if (!result.success) {
        setError(result.error || 'Sign up failed');
        return;
      }
      if (onSignup) onSignup();

      const planId = params.get('plan');
      if (planId && planId !== 'free') {
        try {
          const callbackUrl = `${window.location.origin}/dashboard/billing/callback`;
          const subscription = await api.subscribeToPlan(planId, callbackUrl);
          if (subscription?.data?.authorization_url) {
            window.location.href = subscription.data.authorization_url;
            return;
          }
        } catch (err) {
          console.error('Subscription init failed:', err); // They can pick the plan again under Plan & billing.
        }
      }
      navigate(next ? `/welcome?next=${encodeURIComponent(next)}` : '/welcome');
    } catch (err) {
      setError(err.message || 'Network error. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <AuthShell page="Create account" title="Create your account" intro="One account to shop, and to sell if you want to.">
      <form onSubmit={handleSubmit} className="space-y-4">
        {error && <p role="alert" className="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{error}</p>}
        <Label text="Your name">
          <input name="name" autoComplete="name" value={form.name} onChange={change} className={field} required />
        </Label>
        <Label text="Email address">
          <input type="email" name="email" autoComplete="email" value={form.email} onChange={change} className={field} placeholder="you@example.com" required />
        </Label>
        <Label text="Password" hint="At least 8 characters.">
          <input type="password" name="password" autoComplete="new-password" minLength={8} value={form.password} onChange={change} className={field} required />
        </Label>
        <label className="flex items-start gap-2 text-sm text-gray-600">
          <input type="checkbox" required className="mt-0.5 h-4 w-4" />
          <span>
            I agree to the <Link to="/terms" className="font-semibold underline">Terms of Service</Link> and <Link to="/privacy" className="font-semibold underline">Privacy Policy</Link>
          </span>
        </label>
        <button type="submit" disabled={loading} className={`${primary} w-full`}>{loading ? 'Creating…' : 'Create account'}</button>
      </form>
      <p className="mt-5 text-center text-sm text-gray-600">
        Already have an account? <Link to={next ? `/login?next=${encodeURIComponent(next)}` : '/login'} className="font-semibold text-blue-700 underline">Sign in</Link>
      </p>
    </AuthShell>
  );
}
