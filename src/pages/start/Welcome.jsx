import { useEffect, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { ArrowRight, Megaphone, ShoppingBag, Store } from 'lucide-react';
import { toast } from 'sonner';
import { useMe } from '../../context/MeContext';
import { meApi } from '../../services/affiliateApi';
import Wizard, { Label, field, primary, secondary } from '../../components/account/Wizard';
import ConfirmEmail from '../../components/account/ConfirmEmail';
import { safeNext } from '../../utils/safeNext';

const GOALS = [
  ['shop', ShoppingBag, 'Shop', 'Browse, order on WhatsApp and keep track of orders.'],
  ['sell', Store, 'Sell my products', 'Open a shop. Takes about three minutes.'],
  ['earn', Megaphone, 'Promote and earn', 'Share products with your own link and earn commission.'],
];

/** The first thing a new account sees. Every step can be skipped. */
export default function Welcome() {
  const { me, refresh } = useMe();
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const [step, setStep] = useState(0);
  // Someone who came here to sell or promote has that ticked already.
  const [goals, setGoals] = useState(() => ({
    shop: true, sell: !!params.get('next')?.startsWith('/start/sell'), earn: !!params.get('next')?.startsWith('/start/earn'),
  }));
  const [phone, setPhone] = useState('');
  const [area, setArea] = useState('');
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    setPhone(p => p || me?.details.phone || '');
    setArea(a => a || me?.details.delivery_area || '');
  }, [me]);

  const askEmail = step === 2 || (me?.email && !me.email.verified && me.email.can_send);
  const steps = ['What you want', 'Delivery details', ...(askEmail ? ['Confirm email'] : [])];

  const leave = () => {
    const after = safeNext(params.get('next'));
    if (goals.sell && !me?.shops.length) navigate(goals.earn && !me?.creator ? '/start/sell?then=earn' : '/start/sell');
    else if (goals.earn && !me?.creator) navigate('/start/earn');
    else navigate(after || '/home');
  };

  const finish = async (details) => {
    setSaving(true);
    try {
      await meApi.saveDetails({ ...details, onboarded: true });
      await refresh();
    } catch {
      toast.error('That could not be saved. You can add it later.');
    }
    if (askEmail) {
      setSaving(false);
      setStep(2);
    } else leave();
  };

  if (step === 0) {
    return (
      <Wizard steps={steps} step={0} title="Welcome to Volt254" intro="What would you like to do? Pick as many as you like. You can change your mind later.">
        <div className="space-y-3">
          {GOALS.map(([id, Icon, name, about]) => (
            <label key={id} className={`flex cursor-pointer items-start gap-3 rounded-xl border-2 p-4 ${goals[id] ? 'border-blue-600 bg-blue-50' : 'border-gray-200'}`}>
              <input type="checkbox" className="mt-1 h-4 w-4" checked={goals[id]} disabled={id === 'shop'} onChange={e => setGoals(g => ({ ...g, [id]: e.target.checked }))} />
              <Icon className="h-5 w-5 shrink-0 text-blue-600" />
              <span><span className="block font-semibold text-gray-900">{name}</span><span className="block text-sm text-gray-600">{about}</span></span>
            </label>
          ))}
        </div>
        <button type="button" onClick={() => setStep(1)} className={`${primary} mt-5 w-full`}>Continue <ArrowRight className="h-4 w-4" /></button>
      </Wizard>
    );
  }

  if (step === 2) {
    return (
      <Wizard steps={steps} step={2} title="Confirm your email" intro="So orders and downloads bought with it show in your account.">
        <ConfirmEmail onDone={leave} />
        <button type="button" onClick={leave} className="mt-4 w-full text-sm font-semibold text-gray-500">Do this later</button>
      </Wizard>
    );
  }

  return (
    <Wizard steps={steps} step={1} title="Where should orders reach you?" intro="We fill these in at checkout so you don't type them each time.">
      <form onSubmit={e => { e.preventDefault(); finish({ phone, delivery_area: area }); }} className="space-y-4">
        <Label text="Phone number" hint="The one you use on WhatsApp.">
          <input className={field} type="tel" autoComplete="tel" value={phone} onChange={e => setPhone(e.target.value)} placeholder="0712 345 678" maxLength={20} />
        </Label>
        <Label text="Delivery area">
          <input className={field} value={area} onChange={e => setArea(e.target.value)} placeholder="Estate or town, e.g. Westlands, Nairobi" maxLength={200} />
        </Label>
        <div className="flex flex-wrap gap-3">
          <button type="button" onClick={() => setStep(0)} className={secondary}>Back</button>
          <button type="submit" disabled={saving} className={`${primary} flex-1`}>{saving ? 'Saving…' : 'Save and continue'}</button>
        </div>
        <button type="button" disabled={saving} onClick={() => finish({})} className="w-full text-sm font-semibold text-gray-500">Skip for now</button>
      </form>
    </Wizard>
  );
}
