import { Link, useNavigate } from 'react-router-dom';
import { CheckCircle } from 'lucide-react';
import { useMe } from '../../context/MeContext';
import ConfirmEmail from '../../components/account/ConfirmEmail';

export default function VerifyEmail() {
  const { me } = useMe();
  const navigate = useNavigate();

  return (
    <div className="mx-auto max-w-md">
      <h1 className="text-2xl font-bold text-gray-900">Confirm your email</h1>
      <p className="mt-1 mb-6 text-sm text-gray-600">This shows us the address is yours, so we can show you what was bought with it.</p>
      <div className="rounded-xl border border-gray-200 bg-white p-5">
        {me?.email.verified ? (
          <p className="flex items-start gap-2 text-sm text-gray-900">
            <CheckCircle className="h-5 w-5 shrink-0 text-green-600" />
            <span><span className="break-all font-semibold">{me.email.address}</span> is confirmed. <Link to="/account/orders" className="font-semibold text-blue-600">See my orders</Link></span>
          </p>
        ) : <ConfirmEmail onDone={() => navigate('/account/orders')} />}
      </div>
    </div>
  );
}
