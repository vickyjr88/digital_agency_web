import { Link } from 'react-router-dom';
import { Heart } from 'lucide-react';
import { useWishlist } from '../../context/WishlistContext';
import { useAuth } from '../../context/AuthContext';
import { STORE_NAME } from '../../config/store';
import CartButton from '../shop/CartButton';
import VoltLogo from './VoltLogo';

export default function StoreNavbar() {
  const { isAuthenticated } = useAuth();
  const { count } = useWishlist();
  return (
    <nav className="sticky top-0 z-50 bg-[#0B0D12]">
      <div className="mx-auto flex h-16 max-w-7xl items-center justify-between px-4 sm:px-6 lg:px-8">
        <Link to="/shop" aria-label={`${STORE_NAME} home`}>
          <VoltLogo />
        </Link>
        <div className="flex items-center gap-2 sm:gap-5">
          <Link to="/shop" className="hidden font-medium text-gray-300 hover:text-white sm:block">Shop</Link>
          <Link to="/shop/stores" className="hidden text-sm font-medium text-gray-300 hover:text-white sm:block sm:text-base">Stores</Link>
          <Link to="/car-hire" className="whitespace-nowrap text-sm font-medium text-gray-300 hover:text-white sm:text-base">Car hire</Link>
          <Link to="/stays" className="text-sm font-medium text-gray-300 hover:text-white sm:text-base">Stays</Link>
          {!isAuthenticated && (
            <Link to="/signup?next=/start/sell" className="hidden font-medium text-gray-300 hover:text-white md:block">Sell on {STORE_NAME}</Link>
          )}
          {isAuthenticated && (
            <Link to="/account/orders" className="hidden font-medium text-gray-300 hover:text-white md:block">My orders</Link>
          )}
          <Link
            to={isAuthenticated ? '/home' : '/login'}
            className="whitespace-nowrap text-sm font-medium text-gray-300 hover:text-white sm:text-base"
          >
            {isAuthenticated ? 'Account' : 'Sign in'}
          </Link>
          <Link to="/shop/wishlist" aria-label={`Wishlist, ${count} item${count === 1 ? '' : 's'}`} title="Wishlist" className="relative -mr-1 rounded-lg p-2 text-white hover:bg-white/10 sm:-mr-3">
            <Heart className="h-6 w-6" />
            {count > 0 && (
              <span className="absolute -right-1 -top-1 flex h-5 min-w-[1.25rem] items-center justify-center rounded-full bg-red-500 px-1 text-xs font-bold text-white">
                {count}
              </span>
            )}
          </Link>
          <CartButton />
        </div>
      </div>
    </nav>
  );
}
