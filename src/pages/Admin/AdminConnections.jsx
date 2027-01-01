import { useEffect, useState } from 'react';
import { api } from '../../services/api';
import { toast } from 'sonner';

const inputClass = 'w-full rounded-lg border border-gray-200 px-3 py-2 text-sm';

function words(key) {
  return key.replace(/_/g, ' ');
}

export default function AdminConnections() {
  const [providers, setProviders] = useState([]);
  const [drafts, setDrafts] = useState({});
  const [loading, setLoading] = useState(true);

  const load = async () => {
    setLoading(true);
    try {
      const res = await api.getConnections();
      setProviders(res.providers || []);
      const next = {};
      (res.providers || []).forEach(provider => {
        next[provider.provider] = {
          enabled: provider.enabled,
          external_id: provider.external_id || '',
          config: { ...provider.config },
          typed: {},
          clear: [],
        };
      });
      setDrafts(next);
    } catch (error) {
      toast.error(error.message || 'Could not load connections');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { load(); }, []);

  const patch = (name, change) => {
    setDrafts(current => ({ ...current, [name]: { ...current[name], ...change } }));
  };

  const save = async (provider) => {
    const draft = drafts[provider.provider];
    const secrets = {};
    Object.entries(draft.typed).forEach(([key, value]) => {
      if (value && value.trim()) secrets[key] = value.trim();
    });
    const body = {
      enabled: draft.enabled,
      config: draft.config,
      secrets,
      clear: draft.clear,
    };
    if (provider.external_label) body.external_id = draft.external_id;
    try {
      const saved = await api.saveConnection(provider.provider, body);
      toast.success(`${provider.label} saved`);
      setProviders(current => current.map(item => (item.provider === saved.provider ? saved : item)));
      patch(provider.provider, { typed: {}, clear: [], enabled: saved.enabled, external_id: saved.external_id || '' });
    } catch (error) {
      toast.error(error.message || 'Could not save');
    }
  };

  const test = async (provider) => {
    try {
      const saved = await api.testConnection(provider.provider);
      setProviders(current => current.map(item => (item.provider === saved.provider ? saved : item)));
      if (saved.last_error) toast.error(saved.last_error);
      else toast.success(`${provider.label} answered`);
    } catch (error) {
      toast.error(error.message || 'The test failed');
    }
  };

  if (loading) return <p className="text-sm text-gray-500">Loading connections…</p>;

  return (
    <div className="space-y-4 max-w-3xl">
      <div>
        <h2 className="text-2xl font-bold text-gray-900">Connections</h2>
        <p className="text-sm text-gray-500 mt-1">
          Page ids and tokens for Volt254. Secrets are encrypted in the database. A blank field keeps the saved value.
          Only an owner can open this page.
        </p>
      </div>
      {providers.map(provider => {
        const draft = drafts[provider.provider];
        if (!draft) return null;
        const chip = provider.secrets_unreadable ? 'Unreadable' : provider.last_error ? 'Error' : provider.enabled ? 'On' : 'Off';
        return (
          <section key={provider.provider} className="bg-white border border-gray-200 rounded-2xl p-4 space-y-3">
            <div className="flex items-center justify-between gap-3">
              <h3 className="font-semibold text-gray-900">{provider.label}</h3>
              <span className="text-xs font-semibold uppercase tracking-wide text-gray-500">{chip}</span>
            </div>
            <label className="flex items-center gap-2 text-sm text-gray-700">
              <input
                type="checkbox"
                checked={draft.enabled}
                onChange={event => patch(provider.provider, { enabled: event.target.checked })}
              />
              Use this connection
            </label>
            {provider.provider === 'email' && (
              <p className="text-sm text-gray-500">
                Sends sign-up confirmation codes. Paste a Brevo or a Resend key, and a From email that service has verified.
                Save, then test: it sends a message to your own address.
              </p>
            )}
            {provider.provider === 'push' && (
              <p className="text-sm text-gray-500">
                Sends notifications to phones with the Volt254 app. In Firebase, open Project settings, then Service accounts,
                and press Generate new private key. Open the downloaded .json file, paste all of it below, save, then test.
                Delete the downloaded file afterwards.
              </p>
            )}
            {provider.external_label && (
              <label className="block text-sm text-gray-700">
                {provider.external_label}
                <input
                  className={`${inputClass} mt-1`}
                  value={draft.external_id}
                  onChange={event => patch(provider.provider, { external_id: event.target.value })}
                />
              </label>
            )}
            {provider.provider === 'push' && (
              <p className="text-sm text-gray-700">Firebase project: <strong>{draft.config.project_id || 'none yet'}</strong></p>
            )}
            {provider.config_fields.filter(key => provider.provider !== 'push').map(key => (
              <label key={key} className="block text-sm text-gray-700">
                {words(key)}
                <input
                  className={`${inputClass} mt-1`}
                  value={draft.config[key] || ''}
                  onChange={event => patch(provider.provider, { config: { ...draft.config, [key]: event.target.value } })}
                />
              </label>
            ))}
            {provider.secret_fields.map(key => {
              const secret = provider.secrets[key] || { set: false, hint: '' };
              const marked = draft.clear.includes(key);
              return (
                <label key={key} className="block text-sm text-gray-700">
                  <span className="flex items-center justify-between gap-2">
                    <span className="capitalize">{words(key)}</span>
                    <span className="text-xs text-gray-500">{marked ? 'Will be removed' : secret.set ? secret.hint : 'Not set'}</span>
                  </span>
                  {key === 'service_account_json' ? (
                    <textarea
                      rows={4}
                      autoComplete="off"
                      spellCheck={false}
                      className={`${inputClass} mt-1 font-mono text-xs`}
                      style={{ WebkitTextSecurity: 'disc' }}
                      value={draft.typed[key] || ''}
                      placeholder={secret.set ? 'Replace: paste a new key file' : 'Paste the whole key file'}
                      onChange={event => patch(provider.provider, {
                        typed: { ...draft.typed, [key]: event.target.value },
                        clear: draft.clear.filter(item => item !== key),
                      })}
                    />
                  ) : (
                  <input
                    type="password"
                    autoComplete="off"
                    className={`${inputClass} mt-1`}
                    value={draft.typed[key] || ''}
                    placeholder={secret.set ? 'Replace' : 'Paste'}
                    onChange={event => patch(provider.provider, {
                      typed: { ...draft.typed, [key]: event.target.value },
                      clear: draft.clear.filter(item => item !== key),
                    })}
                  />
                  )}
                  {secret.set && (
                    <button
                      type="button"
                      className="mt-1 text-xs text-red-600"
                      onClick={() => patch(provider.provider, { clear: [...draft.clear, key], typed: { ...draft.typed, [key]: '' } })}
                    >
                      Remove saved value
                    </button>
                  )}
                </label>
              );
            })}
            {provider.last_error && <p className="text-sm text-red-600 break-words">{provider.last_error}</p>}
            {provider.token_expires_at && (
              <p className="text-xs text-gray-500">Token expiry {provider.token_expires_at}</p>
            )}
            <div className="flex flex-wrap gap-2">
              <button type="button" onClick={() => save(provider)} className="px-3 py-2 rounded-lg bg-indigo-600 text-white text-sm font-semibold">
                Save
              </button>
              <button type="button" onClick={() => test(provider)} className="px-3 py-2 rounded-lg border border-gray-300 text-sm font-semibold">
                Test connection
              </button>
            </div>
          </section>
        );
      })}
    </div>
  );
}
