import { useEffect, useState } from 'react';
import { api } from '../../services/api';
import { toast } from 'sonner';

const CHANNELS = ['facebook', 'instagram', 'threads', 'x', 'tiktok'];
const inputClass = 'w-full rounded-lg border border-gray-200 px-3 py-2 text-sm';

export default function AdminSocial() {
  const [home, setHome] = useState(null);
  const [form, setForm] = useState(null);
  const [channel, setChannel] = useState('facebook');
  const [preview, setPreview] = useState(null);
  const [loading, setLoading] = useState(true);

  const load = async () => {
    setLoading(true);
    try {
      const res = await api.getSocial();
      setHome(res);
      setForm({
        times: res.times?.length ? res.times : ['09:00', '13:00', '19:00'],
        cooldown_days: res.cooldown_days,
        photos_per_post: res.photos_per_post,
        tiktok_mode: res.tiktok_mode || 'INBOX',
        whatsapp_number: res.whatsapp_number || '',
        origin: res.origin || '',
        facebook_enabled: false,
        instagram_enabled: false,
        threads_enabled: false,
        x_enabled: false,
        tiktok_enabled: false,
        ...(res.channels || []).reduce((flags, item) => ({ ...flags, [`${item.channel}_enabled`]: item.enabled }), {}),
      });
    } catch (error) {
      toast.error(error.message || 'Could not load social settings');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { load(); }, []);

  const save = async () => {
    try {
      const saved = await api.saveSocialSettings(form);
      setHome(saved);
      toast.success('Saved');
    } catch (error) {
      toast.error(error.message || 'Could not save');
    }
  };

  const flip = async (flag, value, sentence) => {
    if (!window.confirm(sentence)) return;
    try {
      const saved = await api.saveSocialSettings({ [flag]: value });
      setHome(saved);
      toast.success(value && flag === 'started' ? 'Posting is on' : 'Updated');
    } catch (error) {
      toast.error(error.message || 'Could not update');
    }
  };

  const runPreview = async () => {
    try {
      setPreview(await api.previewSocial(channel));
    } catch (error) {
      toast.error(error.message || 'Could not preview');
    }
  };

  const publish = async () => {
    if (!preview?.product) return;
    const sentence = `This publishes “${preview.product.name}” to ${channel} now.`;
    if (!window.confirm(sentence)) return;
    try {
      const post = await api.postSocialNow({ channel, product_id: preview.product.id });
      toast.success(post.status === 'posted' ? 'Posted' : (post.detail || post.status));
      load();
    } catch (error) {
      toast.error(error.message || 'The post was refused');
    }
  };

  const remove = async (post) => {
    if (!window.confirm('Take this post down from the channel?')) return;
    try {
      const result = await api.takeDownSocialPost(post.id);
      if (!result.ok) toast.error(result.detail || 'It could not be taken down');
      else toast.success('Taken down');
      load();
    } catch (error) {
      toast.error(error.message || 'Could not take it down');
    }
  };

  if (loading || !form || !home) return <p className="text-sm text-gray-500">Loading social…</p>;

  return (
    <div className="space-y-4 max-w-3xl">
      <div>
        <h2 className="text-2xl font-bold text-gray-900">Social</h2>
        <p className="text-sm text-gray-500 mt-1">
          Posts a product at the saved Nairobi times. Every channel starts off. Preview sends nothing.
        </p>
      </div>

      {home.killed && (
        <p className="rounded-xl bg-red-50 text-red-700 text-sm p-3">Posting is stopped for the whole shop, including Post now.</p>
      )}

      <section className="bg-white border border-gray-200 rounded-2xl p-4 space-y-3">
        <div className="flex flex-wrap gap-2">
          {!home.started ? (
            <button
              type="button"
              className="px-3 py-2 rounded-lg bg-indigo-600 text-white text-sm font-semibold"
              onClick={() => flip('started', true, 'Automatic posting will publish a product at each saved time, on every channel that is switched on, with no review. Start posting?')}
            >
              Start posting
            </button>
          ) : (
            <button type="button" className="px-3 py-2 rounded-lg border border-gray-300 text-sm font-semibold" onClick={() => flip('started', false, 'Stop the daily posts? Post now will still work.')}>
              Stop the schedule
            </button>
          )}
          <button
            type="button"
            className="px-3 py-2 rounded-lg border border-red-300 text-red-700 text-sm font-semibold"
            onClick={() => flip('killed', !home.killed, home.killed
              ? 'Allow posting again? Channels stay as they are.'
              : 'This stops every channel, including Post now, until you switch it off. Stop all posting?')}
          >
            {home.killed ? 'Allow posting' : 'Stop all posting'}
          </button>
        </div>
        {CHANNELS.map(name => (
          <label key={name} className="flex items-center justify-between gap-3 text-sm">
            <span className="capitalize">{name}{home.channels.find(item => item.channel === name)?.connected ? '' : ' · not connected'}</span>
            <input
              type="checkbox"
              checked={!!form[`${name}_enabled`]}
              onChange={event => setForm({ ...form, [`${name}_enabled`]: event.target.checked })}
            />
          </label>
        ))}
        <div className="space-y-2">
          <p className="text-sm font-medium text-gray-700">Times (Nairobi), up to six</p>
          {form.times.map((time, index) => (
            <div key={index} className="flex gap-2">
              <input
                className={inputClass}
                value={time}
                onChange={event => {
                  const times = [...form.times];
                  times[index] = event.target.value;
                  setForm({ ...form, times });
                }}
              />
              {form.times.length > 1 && (
                <button type="button" className="text-sm text-gray-500" onClick={() => setForm({ ...form, times: form.times.filter((_, item) => item !== index) })}>
                  Remove
                </button>
              )}
            </div>
          ))}
          {form.times.length < 6 && (
            <button type="button" className="text-sm text-indigo-600" onClick={() => setForm({ ...form, times: [...form.times, '12:00'] })}>
              Add a time
            </button>
          )}
        </div>
        <label className="block text-sm text-gray-700">
          Days before a product can be posted again
          <input className={`${inputClass} mt-1`} type="number" min="1" max="90" value={form.cooldown_days} onChange={event => setForm({ ...form, cooldown_days: Number(event.target.value) })} />
        </label>
        <label className="block text-sm text-gray-700">
          Photos per post
          <input className={`${inputClass} mt-1`} type="number" min="1" max="10" value={form.photos_per_post} onChange={event => setForm({ ...form, photos_per_post: Number(event.target.value) })} />
        </label>
        <label className="block text-sm text-gray-700">
          TikTok
          <select className={`${inputClass} mt-1`} value={form.tiktok_mode} onChange={event => setForm({ ...form, tiktok_mode: event.target.value })}>
            <option value="INBOX">Send to the TikTok inbox</option>
            <option value="DIRECT">Publish (only after TikTok audits the app)</option>
          </select>
        </label>
        <label className="block text-sm text-gray-700">
          WhatsApp number on the caption
          <input className={`${inputClass} mt-1`} value={form.whatsapp_number} onChange={event => setForm({ ...form, whatsapp_number: event.target.value })} />
        </label>
        <label className="block text-sm text-gray-700">
          Shop address
          <input className={`${inputClass} mt-1`} value={form.origin} onChange={event => setForm({ ...form, origin: event.target.value })} />
        </label>
        <button type="button" onClick={save} className="px-3 py-2 rounded-lg bg-indigo-600 text-white text-sm font-semibold">Save settings</button>
        {home.threads_token_error && <p className="text-sm text-red-600 break-words">Threads token: {home.threads_token_error}</p>}
        {home.tiktok_token_error && <p className="text-sm text-red-600 break-words">TikTok token: {home.tiktok_token_error}</p>}
      </section>

      <section className="bg-white border border-gray-200 rounded-2xl p-4 space-y-3">
        <h3 className="font-semibold text-gray-900">Preview</h3>
        <div className="flex flex-wrap gap-2">
          <select className={inputClass + ' max-w-xs'} value={channel} onChange={event => { setChannel(event.target.value); setPreview(null); }}>
            {CHANNELS.map(name => <option key={name} value={name}>{name}</option>)}
          </select>
          <button type="button" onClick={runPreview} className="px-3 py-2 rounded-lg border border-gray-300 text-sm font-semibold">Preview</button>
        </div>
        {preview && (
          <div className="space-y-2">
            {preview.reason && <p className="text-sm text-gray-600">{preview.reason}</p>}
            {preview.product && <p className="text-sm font-medium">{preview.product.name} · {preview.product.price_label}</p>}
            {preview.caption && <pre className="text-sm whitespace-pre-wrap break-words bg-gray-50 rounded-lg p-3">{preview.caption}</pre>}
            {(preview.notes || []).map(note => <p key={note} className="text-xs text-gray-500">{note}</p>)}
            {preview.product && (
              <button type="button" onClick={publish} className="px-3 py-2 rounded-lg bg-indigo-600 text-white text-sm font-semibold">
                Post now
              </button>
            )}
          </div>
        )}
      </section>

      <section className="bg-white border border-gray-200 rounded-2xl p-4 space-y-3">
        <h3 className="font-semibold text-gray-900">Recent posts</h3>
        {(home.posts || []).length === 0 && <p className="text-sm text-gray-500">Nothing has been posted.</p>}
        {(home.posts || []).map(post => (
          <article key={post.id} className="border-t border-gray-100 pt-3 text-sm space-y-1">
            <p className="font-medium capitalize">{post.channel} · {post.status}{post.product_name ? ` · ${post.product_name}` : ''}</p>
            {post.detail && <p className="text-gray-600 break-words">{post.detail}</p>}
            {post.permalink && <a className="text-indigo-600 break-all" href={post.permalink} target="_blank" rel="noreferrer">{post.permalink}</a>}
            {post.status === 'posted' && (
              <button type="button" className="block text-red-600" onClick={() => remove(post)}>Take down</button>
            )}
          </article>
        ))}
      </section>
    </div>
  );
}
