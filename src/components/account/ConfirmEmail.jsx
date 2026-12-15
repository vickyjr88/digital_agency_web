import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { MailCheck } from 'lucide-react';
import { toast } from 'sonner';
import { useMe } from '../../context/MeContext';
import { meApi } from '../../services/affiliateApi';
import { Label, field, primary, secondary } from './Wizard';

/** A prompt wherever orders found by email address would otherwise be missing. */
export function ConfirmEmailBanner({ className = '' }) {
  const me = useMe()?.me;
  if (!me?.email || me.email.verified || !me.email.can_send) return null;
  return (
    <div className={`flex flex-wrap items-center justify-between gap-3 rounded-xl border border-amber-200 bg-amber-50 p-4 ${className}`}>
      <p className="text-sm font-medium text-gray-900">Confirm your email address to see orders and downloads bought with it.</p>
      <Link to="/account/verify-email" className={primary}><MailCheck className="h-4 w-4" /> Confirm email</Link>
    </div>
  );
}

/** Send a code, type it in. */
export default function ConfirmEmail({ onDone }) {
  const { me, refresh } = useMe();
  const [asked, setAsked] = useState(false);
  const [code, setCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [wait, setWait] = useState(0);

  useEffect(() => {
    if (!wait) return undefined;
    const timer = setTimeout(() => setWait(wait - 1), 1000);
    return () => clearTimeout(timer);
  }, [wait]);

  const failed = (error, fallback) => toast.error(error.response?.data?.detail || fallback);
  const done = async () => { await refresh(); toast.success('Email confirmed'); onDone?.(); };

  const send = async () => {
    setBusy(true);
    try {
      const { data } = await meApi.sendEmailCode();
      if (data.verified) return await done();
      setAsked(true);
      setWait(60);
    } catch (error) {
      if (error.response?.status === 429) setAsked(true);
      failed(error, 'The code could not be sent.');
    } finally {
      setBusy(false);
    }
  };

  const confirm = async (event) => {
    event.preventDefault();
    setBusy(true);
    try {
      await meApi.verifyEmail(code);
      await done();
    } catch (error) {
      failed(error, 'That did not work. Try again.');
    } finally {
      setBusy(false);
    }
  };

  if (!me?.email) return null;
  if (!me.email.can_send) {
    return <p className="text-sm text-gray-600">We can't send emails right now. Orders you place while signed in still show in My orders.</p>;
  }

  if (!asked) {
    return (
      <div className="space-y-3">
        <p className="text-sm text-gray-600">We'll send a six-digit code to <strong className="break-all text-gray-900">{me.email.address}</strong>.</p>
        <button type="button" onClick={send} disabled={busy} className={`${primary} w-full`}>{busy ? 'Sending…' : 'Email me a code'}</button>
        <button type="button" onClick={() => setAsked(true)} className="w-full text-sm font-semibold text-gray-500">I already have a code</button>
      </div>
    );
  }

  return (
    <form onSubmit={confirm} className="space-y-4">
      <Label text="Six-digit code" hint={`Sent to ${me.email.address}. Check the spam folder too.`}>
        <input className={`${field} text-center text-2xl tracking-[0.4em]`} inputMode="numeric" autoComplete="one-time-code" maxLength={6}
          value={code} onChange={e => setCode(e.target.value.replace(/\D/g, ''))} placeholder="000000" />
      </Label>
      <div className="flex flex-wrap gap-3">
        <button type="button" onClick={send} disabled={busy || wait > 0} className={secondary}>{wait > 0 ? `Send again in ${wait}s` : 'Send again'}</button>
        <button type="submit" disabled={busy || code.length !== 6} className={`${primary} flex-1`}>Confirm</button>
      </div>
    </form>
  );
}
