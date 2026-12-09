import { Link } from 'react-router-dom';
import { STORE_NAME, STORE_WHATSAPP } from '../../config/store';
import { whatsappMessageUrl } from '../../utils/whatsapp';

export default function StoreFooter() {
  return (
    <footer className="bg-gray-900 py-10 pb-24 text-gray-400">
      <div className="mx-auto max-w-7xl space-y-4 px-4 text-center text-sm">
        <p className="text-xl font-bold text-white">{STORE_NAME}</p>
        <p>Order on WhatsApp. We confirm price and delivery in the chat.</p>
        <div className="flex flex-wrap justify-center gap-x-6 gap-y-2">
          <Link to="/shop" className="hover:text-white">Shop</Link>
          <a href={whatsappMessageUrl(STORE_WHATSAPP, `Hi ${STORE_NAME}, I have a question.`)} target="_blank" rel="noopener noreferrer" className="hover:text-white">
            WhatsApp {STORE_WHATSAPP}
          </a>
          <Link to="/signup" className="hover:text-white">Sell with us</Link>
          <Link to="/privacy" className="hover:text-white">Privacy</Link>
          <Link to="/terms" className="hover:text-white">Terms</Link>
        </div>
        <p className="text-gray-500">&copy; {new Date().getFullYear()} {STORE_NAME}.</p>
      </div>
    </footer>
  );
}
