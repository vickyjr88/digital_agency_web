import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { Loader, Package } from 'lucide-react';
import { meApi } from '../../services/affiliateApi';
import OrderList from '../../components/account/OrderList';
import { ConfirmEmailBanner } from '../../components/account/ConfirmEmail';

export default function MyOrders() {
  const [orders, setOrders] = useState(null);
  const [failed, setFailed] = useState(false);
  const load = () => {
    setFailed(false);
    meApi.myOrders().then(r => setOrders(r.data)).catch(() => setFailed(true));
  };
  useEffect(load, []);

  return (
    <div className="mx-auto max-w-3xl">
      <h1 className="text-2xl font-bold text-gray-900">My orders</h1>
      <p className="mt-1 mb-6 text-sm text-gray-600">Orders you placed while signed in, or with your confirmed email address.</p>
      <ConfirmEmailBanner className="mb-6" />
      {failed && <p className="text-sm text-gray-600">Your orders could not be loaded. <button onClick={load} className="font-semibold text-blue-600 underline">Try again</button></p>}
      {!failed && !orders && <Loader className="h-8 w-8 animate-spin text-blue-600" />}
      {orders?.length === 0 && (
        <div className="rounded-xl border border-dashed border-gray-300 bg-white py-16 text-center">
          <Package className="mx-auto mb-3 h-12 w-12 text-gray-300" />
          <p className="mb-4 text-gray-600">No orders yet.</p>
          <Link to="/shop" className="rounded-lg bg-blue-600 px-4 py-2 text-sm font-semibold text-white hover:bg-blue-700">Browse the shop</Link>
        </div>
      )}
      {orders?.length > 0 && <OrderList orders={orders} />}
    </div>
  );
}
