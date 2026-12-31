import { useState } from 'react';
import { useNavigate, useSearchParams, Link } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import AuthShell from '../../components/layout/AuthShell';
import { Label, field, primary } from '../../components/account/Wizard';
import { safeNext } from '../../utils/safeNext';

export default function Login({ onLogin } = {}) {
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const next = safeNext(params.get('next'));
  const { login } = useAuth();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (event) => {
    event.preventDefault();
    setLoading(true);
    setError('');
    try {
      const result = await login(email, password);
      if (result.success) {
        if (onLogin) onLogin();
        navigate(next || '/home');
      } else {
        setError(result.error || 'Sign in failed');
      }
    } catch (err) {
      setError(err.message || 'Network error. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <AuthShell page="Sign in" title="Welcome back" intro="Sign in to shop, track your orders and run your shop.">
      <form onSubmit={handleSubmit} className="space-y-4">
        {error && <p role="alert" className="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{error}</p>}
        <Label text="Email address">
          <input type="email" autoComplete="email" value={email} onChange={e => setEmail(e.target.value)} className={field} placeholder="you@example.com" required />
        </Label>
        <Label text="Password">
          <input type="password" autoComplete="current-password" value={password} onChange={e => setPassword(e.target.value)} className={field} required />
        </Label>
        <p className="-mt-2 text-right text-sm">
          <Link to={email ? `/forgot-password?email=${encodeURIComponent(email)}` : '/forgot-password'} className="font-semibold text-blue-700 underline">Forgot your password?</Link>
        </p>
        <button type="submit" disabled={loading} className={`${primary} w-full`}>{loading ? 'Signing in…' : 'Sign in'}</button>
      </form>
      <p className="mt-5 text-center text-sm text-gray-600">
        New here? <Link to={next ? `/signup?next=${encodeURIComponent(next)}` : '/signup'} className="font-semibold text-blue-700 underline">Create an account</Link>
      </p>
    </AuthShell>
  );
}
