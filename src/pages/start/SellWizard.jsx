import { useEffect, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { ArrowRight, ImagePlus, Loader, PartyPopper } from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { useMe } from '../../context/MeContext';
import { brandProfileApi, brandsApi, productsApi, systemCategoriesApi } from '../../services/affiliateApi';
import Wizard, { Label, field, primary, secondary } from '../../components/account/Wizard';
import ShopLink from '../../components/account/ShopLink';
import { storeKey } from '../../config/store';

const STEPS = ['Your shop', 'Contact', 'First product', 'Done'];

/** Kenyan numbers typed as 07… or 01… become +254…; others need their country code. */
function whatsappNumber(typed) {
  const digits = typed.replace(/[^\d+]/g, '');
  if (/^0[17]\d{8}$/.test(digits)) return `+254${digits.slice(1)}`;
  if (/^254\d{9}$/.test(digits)) return `+${digits}`;
  return /^\+\d{9,15}$/.test(digits) ? digits : null;
}

function problem(error, fallback) {
  const detail = error.response?.data?.detail;
  if (typeof detail === 'string') return detail;
  if (Array.isArray(detail)) return detail[0]?.msg?.replace(/^Value error, /, '') || fallback;
  return fallback;
}

const useCategories = type => {
  const [list, setList] = useState([]);
  useEffect(() => { systemCategoriesApi.list(type).then(r => setList(r.data)).catch(() => {}); }, [type]);
  return list;
};

/**
 * Opens a shop in three short steps. The shop is saved after the second, so
 * leaving at the product step loses nothing.
 */
export default function SellWizard() {
  const { user } = useAuth();
  const { me, refresh } = useMe();
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const [step, setStep] = useState(0);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [shop, setShop] = useState(null); // { id, name } once saved
  const [shopForm, setShopForm] = useState({ brandId: '', name: '', category: '', description: '' });
  const [contact, setContact] = useState({ whatsapp: '', location: '', hours: '' });
  const [item, setItem] = useState({ name: '', category: '', price: '', onRequest: false, description: '', commission: '10' });
  const [photo, setPhoto] = useState(null);
  const [preview, setPreview] = useState('');
  const shopCategories = useCategories('brand');
  const productCategories = useCategories('product');

  const spare = me?.brands.filter(b => !b.has_shop) || []; // a brand made earlier can become the shop

  useEffect(() => {
    if (!me) return;
    setContact(c => ({ ...c, whatsapp: c.whatsapp || me.details.phone || '', location: c.location || me.details.delivery_area || '' }));
    const first = me.brands.find(b => !b.has_shop);
    if (first) setShopForm(f => (f.name ? f : { brandId: first.id, name: first.name, category: first.industry || '', description: first.description || '' }));
  }, [me]);

  useEffect(() => {
    if (!photo) { setPreview(''); return undefined; }
    const url = URL.createObjectURL(photo);
    setPreview(url);
    return () => URL.revokeObjectURL(url);
  }, [photo]);

  const go = n => { setError(''); setStep(n); window.scrollTo(0, 0); };

  if (!me) return <Loader className="mx-auto h-8 w-8 animate-spin text-blue-600" />;

  // Already selling and not in the middle of this: send them to their shop.
  if (me.shops.length && !shop) {
    return (
      <Wizard steps={STEPS} step={3} title="You already have a shop" intro={`${me.shops[0].name} is open.`}>
        <ShopLink shopId={storeKey(me.shops[0])} name={me.shops[0].name} />
        <div className="mt-5 flex flex-wrap gap-3">
          <Link to="/sell" className={primary}>Manage my shop</Link>
          <Link to="/affiliate/brand-profile" className={secondary}>Shop details</Link>
        </div>
      </Wizard>
    );
  }

  const saveShop = async (event) => {
    event.preventDefault();
    const number = whatsappNumber(contact.whatsapp);
    if (!number) { setError('Enter a WhatsApp number such as 0712 345 678, or start with your country code.'); return; }
    setBusy(true);
    setError('');
    try {
      let brandId = shopForm.brandId;
      if (!brandId) {
        const { data } = await brandsApi.create({ name: shopForm.name.trim(), industry: shopForm.category || null, description: shopForm.description.trim() || null });
        brandId = data.id;
        setShopForm(f => ({ ...f, brandId })); // a second try must not make a second brand
      }
      const { data } = await brandProfileApi.create({
        brand_id: brandId,
        whatsapp_number: number,
        business_location: contact.location.trim(),
        business_hours: contact.hours.trim() || null,
        business_category: shopForm.category || null,
        business_description: shopForm.description.trim() || null,
      });
      setShop({ id: data.id, name: data.brand_name || shopForm.name });
      await refresh();
      go(2);
    } catch (err) {
      setError(problem(err, 'Your shop could not be saved. Try again.'));
    } finally {
      setBusy(false);
    }
  };

  const saveProduct = async (event) => {
    event.preventDefault();
    if (item.description.trim().length < 10) { setError('Describe the product in at least 10 characters.'); return; }
    setBusy(true);
    setError('');
    try {
      const { data } = await productsApi.create({
        brand_profile_id: shop.id,
        name: item.name.trim(),
        description: item.description.trim(),
        category: item.category,
        call_to_order: item.onRequest,
        price: item.onRequest ? null : Number(item.price),
        commission_type: 'percentage',
        commission_rate: Number(item.commission),
      });
      if (photo) await productsApi.uploadImage(data.id, photo).catch(() => setError('The product is saved, but the photo did not upload. Add it from My products.'));
      await refresh();
      setStep(3);
      window.scrollTo(0, 0);
    } catch (err) {
      setError(problem(err, 'The product could not be saved. Try again.'));
    } finally {
      setBusy(false);
    }
  };

  const alert = error && <p role="alert" className="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{error}</p>;
  const set = (setter, key) => event => setter(current => ({ ...current, [key]: event.target.type === 'checkbox' ? event.target.checked : event.target.value }));
  const options = list => <><option value="">Choose one</option>{list.map(c => <option key={c.id || c.name} value={c.name}>{c.name}</option>)}</>;

  if (step === 0) {
    return (
      <Wizard steps={STEPS} step={0} title="Name your shop" intro={`Buyers see this on every product, ${(user?.name || '').split(' ')[0] || 'so choose well'}.`}>
        <form onSubmit={e => { e.preventDefault(); go(1); }} className="space-y-4">
          {spare.length > 0 && (
            <Label text="Use a brand you already made">
              <select className={field} value={shopForm.brandId} onChange={e => {
                const b = spare.find(x => x.id === e.target.value);
                setShopForm(b ? { brandId: b.id, name: b.name, category: b.industry || '', description: b.description || '' } : { brandId: '', name: '', category: '', description: '' });
              }}>
                {spare.map(b => <option key={b.id} value={b.id}>{b.name}</option>)}
                <option value="">Start a new one</option>
              </select>
            </Label>
          )}
          <Label text="Shop name">
            <input className={field} required minLength={2} maxLength={80} readOnly={!!shopForm.brandId} value={shopForm.name} onChange={set(setShopForm, 'name')} placeholder="e.g. Amani Fashion" />
          </Label>
          <Label text="What do you sell?">
            <select className={field} value={shopForm.category} onChange={set(setShopForm, 'category')}>
              {options(shopCategories)}
              {shopForm.category && !shopCategories.some(c => c.name === shopForm.category) && <option value={shopForm.category}>{shopForm.category}</option>}
            </select>
          </Label>
          <Label text="About your shop (optional)">
            <textarea className={field} rows={3} maxLength={500} value={shopForm.description} onChange={set(setShopForm, 'description')} />
          </Label>
          <button type="submit" className={`${primary} w-full`}>Continue <ArrowRight className="h-4 w-4" /></button>
        </form>
      </Wizard>
    );
  }

  if (step === 1) {
    return (
      <Wizard steps={STEPS} step={1} title="How buyers reach you" intro="Orders arrive as WhatsApp messages to this number.">
        <form onSubmit={saveShop} className="space-y-4">
          <Label text="WhatsApp number">
            <input className={field} required type="tel" autoComplete="tel" value={contact.whatsapp} onChange={set(setContact, 'whatsapp')} placeholder="0712 345 678" />
          </Label>
          <Label text="Where you are" hint="Shown to buyers for pickup and delivery.">
            <input className={field} required maxLength={200} value={contact.location} onChange={set(setContact, 'location')} placeholder="e.g. Moi Avenue, Nairobi" />
          </Label>
          <Label text="Opening hours (optional)">
            <input className={field} maxLength={200} value={contact.hours} onChange={set(setContact, 'hours')} placeholder="Mon to Sat, 9am to 6pm" />
          </Label>
          {alert}
          <div className="flex gap-3">
            <button type="button" onClick={() => go(0)} className={secondary}>Back</button>
            <button type="submit" disabled={busy} className={`${primary} flex-1`}>{busy ? 'Opening…' : 'Open my shop'}</button>
          </div>
        </form>
      </Wizard>
    );
  }

  if (step === 2) {
    return (
      <Wizard steps={STEPS} step={2} title="Add your first product" intro="One is enough to start. You can add stock levels, variants and files later.">
        <form onSubmit={saveProduct} className="space-y-4">
          <label className="flex cursor-pointer items-center gap-3 rounded-xl border-2 border-dashed border-gray-300 p-3 hover:border-blue-500">
            {preview
              ? <img src={preview} alt="" className="h-20 w-20 rounded-lg object-cover" />
              : <span className="flex h-20 w-20 items-center justify-center rounded-lg bg-gray-100"><ImagePlus className="h-6 w-6 text-gray-400" /></span>}
            <span className="text-sm font-semibold text-gray-700">{photo ? 'Change photo' : 'Add a photo'}</span>
            <input type="file" accept="image/jpeg,image/png,image/webp,image/gif" className="sr-only" onChange={e => setPhoto(e.target.files?.[0] || null)} />
          </label>
          <Label text="Product name">
            <input className={field} required minLength={3} maxLength={255} value={item.name} onChange={set(setItem, 'name')} />
          </Label>
          <Label text="Category">
            <select className={field} required value={item.category} onChange={set(setItem, 'category')}>{options(productCategories)}</select>
          </Label>
          <Label text="Price (KES)">
            <input className={field} type="number" min="1" step="any" required={!item.onRequest} disabled={item.onRequest} value={item.onRequest ? '' : item.price} onChange={set(setItem, 'price')} />
          </Label>
          <label className="flex items-center gap-2 text-sm text-gray-700">
            <input type="checkbox" checked={item.onRequest} onChange={set(setItem, 'onRequest')} /> Price on request: buyers ask on WhatsApp
          </label>
          <Label text="Description">
            <textarea className={field} required rows={3} value={item.description} onChange={set(setItem, 'description')} />
          </Label>
          <Label text="Commission for creators (%)" hint="Paid only when a creator's link brings you the sale.">
            <input className={field} type="number" min="1" max="90" required value={item.commission} onChange={set(setItem, 'commission')} />
          </Label>
          {alert}
          <div className="flex flex-wrap gap-3">
            <button type="button" onClick={() => go(3)} className={secondary}>Skip for now</button>
            <button type="submit" disabled={busy} className={`${primary} flex-1`}>{busy ? 'Saving…' : 'Add product'}</button>
          </div>
        </form>
      </Wizard>
    );
  }

  return (
    <Wizard steps={STEPS} step={3} title="Your shop is open" intro="Send the link to your customers. It works on any phone.">
      <PartyPopper className="mb-3 h-8 w-8 text-blue-600" />
      {alert}
      <div className="mt-3"><ShopLink shopId={storeKey(shop)} name={shop.name} /></div>
      <div className="mt-5 flex flex-wrap gap-3">
        <button type="button" onClick={() => navigate('/affiliate/products/create')} className={primary}>Add another product</button>
        <Link to="/sell" className={secondary}>Go to my shop</Link>
        {params.get('then') === 'earn' && <Link to="/start/earn" className={secondary}>Next: promote and earn <ArrowRight className="h-4 w-4" /></Link>}
      </div>
    </Wizard>
  );
}
