import { useState } from 'react';
import { useNavigate, useSearchParams, Link } from 'react-router-dom';
import api from '../../services/api';
import { useAuth } from '../../context/AuthContext';
import AuthShell from '../../components/layout/AuthShell';
import { Label, field, primary } from '../../components/account/Wizard';

/**
 * Forgotten password, in two steps: the email gets a six-digit code, then the code and a new
 * password sign the person in. The first step says the same thing whether or not the email has an account.
 */
export default function ForgotPassword() {
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const { signInWithToken } = useAuth();
  const [email, setEmail] = useState(params.get('email') || '');
  const [sent, setSent] = useState(false);
  const [code, setCode] = useState('');
  const [password, setPassword] = useState('');
  const [again, setAgain] = useState('');
  const [error, setError] = useState('');
  const [note, setNote] = useState('');
  const [loading, setLoading] = useState(false);

  const askForCode = async (event) => {
    event?.preventDefault();
    setLoading(true);
    setError('');
    try {
      const result = await api.forgotPassword(email.trim());
      setNote(result.message || 'If that email has an account, a code is on its way.');
      setSent(true);
    } catch (err) {
      setError(err.message || 'Something went wrong. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  const setNewPassword = async (event) => {
    event.preventDefault();
    setError('');
    if (password.length < 8) return setError('Use at least 8 characters for the new password.');
    if (password !== again) return setError('The two passwords are not the same.');
    setLoading(true);
    try {
      const { access_token } = await api.resetPassword(email.trim(), code, password);
      await signInWithToken(access_token);
      navigate('/home', { replace: true });
    } catch (err) {
      setError(err.message || 'Something went wrong. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <AuthShell page="Forgot password" title="Reset your password" intro="We'll email you a code to set a new password.">
      {error && <p role="alert" className="mb-4 rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{error}</p>}
      {!sent ? (
        <form onSubmit={askForCode} className="space-y-4">
          <Label text="Email address">
            <input type="email" autoComplete="email" value={email} onChange={e => setEmail(e.target.value)} className={field} placeholder="you@example.com" required />
          </Label>
          <button type="submit" disabled={loading} className={`${primary} w-full`}>{loading ? 'Sending…' : 'Email me a code'}</button>
        </form>
      ) : (
        <form onSubmit={setNewPassword} className="space-y-4">
          <p className="rounded-lg bg-blue-50 px-3 py-2 text-sm text-blue-900">{note} Check spam if it hasn't arrived in a few minutes.</p>
          <Label text="Code from the email">
            <input inputMode="numeric" autoComplete="one-time-code" value={code} onChange={e => setCode(e.target.value)} className={field} placeholder="123456" maxLength={12} required />
          </Label>
          <Label text="New password">
            <input type="password" autoComplete="new-password" value={password} onChange={e => setPassword(e.target.value)} className={field} minLength={8} required />
          </Label>
          <Label text="New password again">
            <input type="password" autoComplete="new-password" value={again} onChange={e => setAgain(e.target.value)} className={field} minLength={8} required />
          </Label>
          <button type="submit" disabled={loading} className={`${primary} w-full`}>{loading ? 'Saving…' : 'Set new password'}</button>
          <button type="button" disabled={loading} onClick={askForCode} className="w-full text-sm font-semibold text-blue-700 underline">Send a new code</button>
        </form>
      )}
      <p className="mt-5 text-center text-sm text-gray-600">
        Remembered it? <Link to="/login" className="font-semibold text-blue-700 underline">Sign in</Link>
      </p>
    </AuthShell>
  );
}
