import { Link } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { STORE_NAME } from '../../config/store';
import CartButton from '../shop/CartButton';
import VoltLogo from './VoltLogo';

export default function StoreNavbar() {
  const { isAuthenticated } = useAuth();
  return (
    <nav className="sticky top-0 z-50 bg-[#0B0D12]">
      <div className="mx-auto flex h-16 max-w-7xl items-center justify-between px-4 sm:px-6 lg:px-8">
        <Link to="/shop" aria-label={`${STORE_NAME} home`}>
          <VoltLogo />
        </Link>
        <div className="flex items-center gap-2 sm:gap-5">
          <Link to="/shop" className="hidden font-medium text-gray-300 hover:text-white sm:block">Shop</Link>
          <Link to="/shop/stores" className="text-sm font-medium text-gray-300 hover:text-white sm:text-base">Stores</Link>
          <Link
            to={isAuthenticated ? '/dashboard' : '/login'}
            className="text-sm font-medium text-gray-300 hover:text-white"
          >
            {isAuthenticated ? 'Dashboard' : 'Sign in'}
          </Link>
          <CartButton />
        </div>
      </div>
    </nav>
  );
}
