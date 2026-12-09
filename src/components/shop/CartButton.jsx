import { ShoppingCart } from 'lucide-react';
import { useCart } from '../../context/CartContext';

export default function CartButton({ floating = false }) {
  const { count, open } = useCart();
  if (floating && count === 0) return null;
  return (
    <button
      type="button"
      onClick={open}
      aria-label={`Cart, ${count} item${count === 1 ? '' : 's'}`}
      className={floating
        ? 'fixed bottom-24 right-5 z-[60] flex h-14 w-14 items-center justify-center rounded-full bg-blue-600 text-white shadow-xl hover:bg-blue-700'
        : 'relative rounded-lg p-2 text-gray-700 hover:bg-gray-100'}
    >
      <ShoppingCart className="h-6 w-6" />
      {count > 0 && (
        <span className="absolute -right-1 -top-1 flex h-5 min-w-[1.25rem] items-center justify-center rounded-full bg-red-500 px-1 text-xs font-bold text-white">
          {count}
        </span>
      )}
    </button>
  );
}
