import { useAuth } from '../../context/AuthContext';
import { Link } from 'react-router-dom';
import { STORE_HANDLE, STORE_NAME, STORE_WHATSAPP } from '../../config/store';
import VoltLogo from './VoltLogo';
import { whatsappMessageUrl } from '../../utils/whatsapp';

export default function StoreFooter() {
  const { isAuthenticated } = useAuth();
  return (
    <footer className="bg-[#0B0D12] py-10 pb-24 text-gray-400">
      <div className="mx-auto max-w-7xl space-y-4 px-4 text-center text-sm">
        <div className="flex justify-center"><VoltLogo /></div>
        <p>Order on WhatsApp. We confirm price and delivery in the chat.</p>
        <div className="flex flex-wrap justify-center gap-x-6 gap-y-2">
          <Link to="/shop" className="hover:text-white">Shop</Link>
          <Link to="/shop/stores" className="hover:text-white">All stores</Link>
          <Link to="/car-hire" className="hover:text-white">Car hire</Link>
          <Link to="/stays" className="hover:text-white">Short stays</Link>
          <Link to="/shop/wishlist" className="hover:text-white">Wishlist</Link>
          <a href={whatsappMessageUrl(STORE_WHATSAPP, `Hi ${STORE_NAME}, I have a question.`)} target="_blank" rel="noopener noreferrer" className="hover:text-white">
            WhatsApp {STORE_WHATSAPP}
          </a>
          <Link to={isAuthenticated ? '/start/sell' : '/signup?next=/start/sell'} className="hover:text-white">Sell with us</Link>
          <Link to="/privacy" className="hover:text-white">Privacy</Link>
          <Link to="/terms" className="hover:text-white">Terms</Link>
        </div>
        <p className="text-gray-500">&copy; {new Date().getFullYear()} {STORE_NAME} · {STORE_HANDLE}</p>
      </div>
    </footer>
  );
}
