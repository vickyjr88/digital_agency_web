import { useEffect, useState } from 'react';
import { toast } from 'sonner';
import { useMe } from '../../context/MeContext';
import { meApi } from '../../services/affiliateApi';
import { Label, field, primary } from './Wizard';

/** What checkout fills in for the shopper. */
export default function DeliveryDetails() {
  const { me, refresh } = useMe();
  const [form, setForm] = useState(null);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    if (me && !form) setForm({ phone: me.details.phone || '', delivery_area: me.details.delivery_area || '' });
  }, [me, form]);

  if (!form) return null;
  const change = event => setForm({ ...form, [event.target.name]: event.target.value });
  const save = async (event) => {
    event.preventDefault();
    setSaving(true);
    try {
      await meApi.saveDetails(form);
      await refresh();
      toast.success('Delivery details saved');
    } catch {
      toast.error('Could not save. Try again.');
    } finally {
      setSaving(false);
    }
  };

  return (
    <form onSubmit={save} className="mx-auto max-w-2xl space-y-4 rounded-xl border border-gray-200 bg-white p-6">
      <div>
        <h2 className="text-xl font-bold text-gray-900">Delivery details</h2>
        <p className="text-sm text-gray-500">Filled in for you at checkout.</p>
      </div>
      <Label text="Phone number"><input className={field} name="phone" type="tel" maxLength={20} value={form.phone} onChange={change} /></Label>
      <Label text="Delivery area"><input className={field} name="delivery_area" maxLength={200} value={form.delivery_area} onChange={change} /></Label>
      <button type="submit" disabled={saving} className={primary}>{saving ? 'Saving…' : 'Save'}</button>
    </form>
  );
}
