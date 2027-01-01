import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { toast } from 'sonner';
import { api } from '../../services/api';

// Write a notification, test it on your own phone, then send it once to the people you chose.
// The server refuses a send before a test, and a send to more phones than you confirmed.

const inputClass = 'w-full rounded-lg border border-gray-200 px-3 py-2 text-sm';
const EMPTY = { title: '', body: '', link: '', audience: 'all', platform: '' };

function when(value) {
  if (!value) return '';
  return new Date(value).toLocaleString('en-KE', { dateStyle: 'medium', timeStyle: 'short' });
}

function segmentOf(form) {
  return { audience: form.audience, platform: form.platform || null };
}

const STATUS_LABELS = { draft: 'Draft', sending: 'Sending', sent: 'Sent', failed: 'Failed' };

export default function AdminPush() {
  const [status, setStatus] = useState(null);
  const [campaigns, setCampaigns] = useState([]);
  const [failed, setFailed] = useState('');
  const [form, setForm] = useState(EMPTY);
  const [editing, setEditing] = useState(null);
  const [reach, setReach] = useState(null);
  const [testEmail, setTestEmail] = useState('');
  const [busy, setBusy] = useState('');
  const [confirming, setConfirming] = useState(null);

  const load = useCallback(async () => {
    try {
      const [nextStatus, list] = await Promise.all([api.getPushStatus(), api.getPushCampaigns()]);
      setStatus(nextStatus);
      setCampaigns(list.items || []);
    } catch (error) {
      setFailed(error.message || 'Could not load push notifications');
    }
  }, []);

  useEffect(() => { load(); }, [load]);

  useEffect(() => {
    let cancelled = false;
    api.previewPush(segmentOf(form))
      .then(result => { if (!cancelled) setReach(result); })
      .catch(() => { if (!cancelled) setReach(null); });
    return () => { cancelled = true; };
  }, [form.audience, form.platform]); // eslint-disable-line react-hooks/exhaustive-deps

  const change = (key) => (event) => setForm(current => ({ ...current, [key]: event.target.value }));

  const save = async (event) => {
    event.preventDefault();
    setBusy('save');
    const body = { title: form.title, body: form.body, link: form.link || null, segment: segmentOf(form) };
    try {
      if (editing) await api.updatePushCampaign(editing, body);
      else await api.createPushCampaign(body);
      toast.success(editing ? 'Draft updated. Send a new test before sending it.' : 'Draft saved. Send yourself a test next.');
      setForm(EMPTY);
      setEditing(null);
      await load();
    } catch (error) {
      toast.error(error.message || 'Could not save');
    } finally {
      setBusy('');
    }
  };

  const edit = (campaign) => {
    setEditing(campaign.id);
    setForm({
      title: campaign.title, body: campaign.body, link: campaign.link || '',
      audience: campaign.segment?.audience || 'all', platform: campaign.segment?.platform || '',
    });
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };

  const remove = async (campaign) => {
    if (!window.confirm(`Delete the draft “${campaign.title}”?`)) return;
    try {
      await api.deletePushCampaign(campaign.id);
      await load();
    } catch (error) {
      toast.error(error.message || 'Could not delete');
    }
  };

  const test = async (campaign) => {
    setBusy(`test-${campaign.id}`);
    try {
      const report = await api.testPushCampaign(campaign.id, testEmail.trim() || null);
      if (report.sent > 0) toast.success(`Test sent to ${report.sent} phone${report.sent === 1 ? '' : 's'}. Check it arrived and opens the right page.`);
      else toast.error(report.last_error || 'The test did not reach any phone');
      await load();
    } catch (error) {
      toast.error(error.message || 'The test failed');
    } finally {
      setBusy('');
    }
  };

  const askToSend = async (campaign) => {
    try {
      const fresh = await api.getPushCampaign(campaign.id);
      setConfirming(fresh);
    } catch (error) {
      toast.error(error.message || 'Could not count the audience');
    }
  };

  const send = async () => {
    const campaign = confirming;
    const devices = campaign?.current_reach?.devices || 0;
    setBusy(`send-${campaign.id}`);
    try {
      const report = await api.sendPushCampaign(campaign.id, devices);
      toast.success(`Sent to ${report.sent} of ${report.devices} phones.`);
      setConfirming(null);
      await load();
    } catch (error) {
      toast.error(error.message || 'Could not send');
    } finally {
      setBusy('');
    }
  };

  if (failed) return <p className="text-sm text-red-600">{failed}</p>;
  if (!status) return <p className="text-sm text-gray-500">Loading push notifications…</p>;

  const audiences = status.audiences || {};
  const platforms = status.platform_names || {};

  return (
    <div className="space-y-4 max-w-3xl">
      <div>
        <h2 className="text-2xl font-bold text-gray-900">Push notifications</h2>
        <p className="text-sm text-gray-500 mt-1">
          Messages that pop up on phones with the Volt254 app. Save a draft, send yourself a test, then send it once.
        </p>
      </div>

      <section className="bg-white border border-gray-200 rounded-2xl p-4 space-y-2">
        {status.configured ? (
          <p className="text-sm text-gray-900">
            Connected to Firebase project <strong>{status.project_id}</strong>.
          </p>
        ) : (
          <p className="text-sm text-amber-700">
            Push isn&apos;t set up yet. An owner pastes the Firebase key under{' '}
            <Link to="/admin/connections" className="underline">Connections</Link>, in Push notifications.
          </p>
        )}
        <p className="text-sm text-gray-700">
          <strong>{status.devices}</strong> phone{status.devices === 1 ? '' : 's'} can get notifications
          {Object.keys(status.platforms || {}).length > 0 && (
            <> ({Object.entries(status.platforms).map(([key, count]) => `${platforms[key] || key} ${count}`).join(', ')})</>
          )}
          , and <strong>{status.signed_in}</strong> of them are signed in.
        </p>
      </section>

      <form onSubmit={save} className="bg-white border border-gray-200 rounded-2xl p-4 space-y-3">
        <h3 className="font-semibold text-gray-900">{editing ? 'Edit draft' : 'New notification'}</h3>
        <label className="block text-sm text-gray-700">
          Title <span className="text-xs text-gray-400">({form.title.length}/65)</span>
          <input className={`${inputClass} mt-1`} maxLength={65} value={form.title} onChange={change('title')} required />
        </label>
        <label className="block text-sm text-gray-700">
          Message <span className="text-xs text-gray-400">({form.body.length}/240)</span>
          <textarea className={`${inputClass} mt-1`} rows={3} maxLength={240} value={form.body} onChange={change('body')} required />
        </label>
        <label className="block text-sm text-gray-700">
          Opens <span className="text-xs text-gray-400">(optional: a page like /shop/store/drip-emporium, /car-hire or /stays)</span>
          <input className={`${inputClass} mt-1`} value={form.link} onChange={change('link')} placeholder="/shop" />
        </label>
        <div className="grid sm:grid-cols-2 gap-3">
          <label className="block text-sm text-gray-700">
            Who gets it
            <select className={`${inputClass} mt-1`} value={form.audience} onChange={change('audience')}>
              {Object.entries(audiences).map(([key, label]) => <option key={key} value={key}>{label}</option>)}
            </select>
          </label>
          <label className="block text-sm text-gray-700">
            Phones
            <select className={`${inputClass} mt-1`} value={form.platform} onChange={change('platform')}>
              <option value="">Android and iPhone</option>
              {Object.entries(platforms).map(([key, label]) => <option key={key} value={key}>{label} only</option>)}
            </select>
          </label>
        </div>
        {reach && (
          <p className="text-sm text-gray-500">
            Reaches {reach.devices} phone{reach.devices === 1 ? '' : 's'} now
            {reach.people > 0 && `, belonging to ${reach.people} signed-in ${reach.people === 1 ? 'person' : 'people'}`}.
          </p>
        )}
        <div className="flex flex-wrap gap-2">
          <button type="submit" disabled={busy === 'save'} className="px-3 py-2 rounded-lg bg-indigo-600 text-white text-sm font-semibold disabled:opacity-50">
            {editing ? 'Save changes' : 'Save draft'}
          </button>
          {editing && (
            <button type="button" onClick={() => { setEditing(null); setForm(EMPTY); }} className="px-3 py-2 rounded-lg border border-gray-300 text-sm font-semibold">
              Cancel
            </button>
          )}
        </div>
      </form>

      <section className="bg-white border border-gray-200 rounded-2xl p-4 space-y-3">
        <div className="flex flex-wrap items-end justify-between gap-2">
          <h3 className="font-semibold text-gray-900">Notifications</h3>
          <label className="text-xs text-gray-500">
            Send tests to another account (optional)
            <input className={`${inputClass} mt-1`} type="email" value={testEmail} onChange={event => setTestEmail(event.target.value)} placeholder="Your own phones if blank" />
          </label>
        </div>
        {campaigns.length === 0 && <p className="text-sm text-gray-500">No notifications yet.</p>}
        {campaigns.map(campaign => (
          <div key={campaign.id} className="border-t border-gray-100 pt-3 space-y-1">
            <div className="flex items-start justify-between gap-2">
              <div className="min-w-0">
                <p className="font-semibold text-gray-900 break-words">{campaign.title}</p>
                <p className="text-sm text-gray-700 break-words">{campaign.body}</p>
              </div>
              <span className="text-xs font-semibold uppercase tracking-wide text-gray-500 shrink-0">{STATUS_LABELS[campaign.status] || campaign.status}</span>
            </div>
            <p className="text-xs text-gray-500">
              {campaign.audience}
              {campaign.link && ` · opens ${campaign.link}`}
              {campaign.test_sent_at && ` · tested ${when(campaign.test_sent_at)}`}
              {campaign.sent_at && ` · sent ${when(campaign.sent_at)} to ${campaign.success_count} of ${campaign.recipient_count} phones`}
            </p>
            {campaign.last_error && campaign.status !== 'draft' && (
              <p className="text-xs text-red-600 break-words">{campaign.last_error}</p>
            )}
            {campaign.status === 'draft' && (
              <div className="flex flex-wrap gap-2 pt-1">
                <button type="button" disabled={!status.configured || busy === `test-${campaign.id}`} onClick={() => test(campaign)}
                  className="px-3 py-1.5 rounded-lg border border-gray-300 text-sm font-semibold disabled:opacity-50">
                  Send test
                </button>
                <button type="button" disabled={!status.configured || !campaign.test_sent_at} onClick={() => askToSend(campaign)}
                  title={campaign.test_sent_at ? '' : 'Send yourself a test first'}
                  className="px-3 py-1.5 rounded-lg bg-indigo-600 text-white text-sm font-semibold disabled:opacity-50">
                  Send to audience
                </button>
                <button type="button" onClick={() => edit(campaign)} className="px-3 py-1.5 rounded-lg border border-gray-300 text-sm font-semibold">Edit</button>
                <button type="button" onClick={() => remove(campaign)} className="px-3 py-1.5 rounded-lg text-red-600 text-sm font-semibold">Delete</button>
              </div>
            )}
          </div>
        ))}
      </section>

      {confirming && (
        <div className="fixed inset-0 z-50 bg-black/40 flex items-center justify-center p-4" role="dialog" aria-modal="true">
          <div className="bg-white rounded-2xl p-5 max-w-md w-full space-y-3">
            <h3 className="font-semibold text-gray-900">Send “{confirming.title}”?</h3>
            <p className="text-sm text-gray-700">
              It goes once to <strong>{confirming.current_reach?.devices || 0} phones</strong>: {confirming.audience}. It can&apos;t be taken back.
            </p>
            <div className="flex justify-end gap-2">
              <button type="button" onClick={() => setConfirming(null)} className="px-3 py-2 rounded-lg border border-gray-300 text-sm font-semibold">Cancel</button>
              <button type="button" disabled={!confirming.current_reach?.devices || busy === `send-${confirming.id}`} onClick={send}
                className="px-3 py-2 rounded-lg bg-indigo-600 text-white text-sm font-semibold disabled:opacity-50">
                Send to {confirming.current_reach?.devices || 0} phones
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
