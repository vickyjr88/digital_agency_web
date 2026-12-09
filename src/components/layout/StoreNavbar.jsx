import { Link } from 'react-router-dom';
import { Store } from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { STORE_NAME } from '../../config/store';
import CartButton from '../shop/CartButton';

export default function StoreNavbar() {
  const { isAuthenticated } = useAuth();
  return (
    <nav className="sticky top-0 z-50 border-b border-gray-200 bg-white/90 backdrop-blur-md">
      <div className="mx-auto flex h-16 max-w-7xl items-center justify-between px-4 sm:px-6 lg:px-8">
        <Link to="/shop" className="flex items-center gap-2 text-2xl font-black tracking-tight text-gray-900">
          <span className="flex h-9 w-9 items-center justify-center rounded-lg bg-blue-600 text-white">
            <Store className="h-5 w-5" />
          </span>
          <span>Store<span className="text-blue-600">254</span></span>
          <span className="sr-only">{STORE_NAME} home</span>
        </Link>
        <div className="flex items-center gap-2 sm:gap-5">
          <Link to="/shop" className="hidden font-medium text-gray-600 hover:text-gray-900 sm:block">Shop</Link>
          <Link
            to={isAuthenticated ? '/dashboard' : '/login'}
            className="text-sm font-medium text-gray-600 hover:text-gray-900"
          >
            {isAuthenticated ? 'Dashboard' : 'Sign in'}
          </Link>
          <CartButton />
        </div>
      </div>
    </nav>
  );
}
