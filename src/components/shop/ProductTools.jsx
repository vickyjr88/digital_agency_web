import { Heart, ShoppingCart } from 'lucide-react';
import { toast } from 'sonner';
import { cartItemFrom, useCart } from '../../context/CartContext';
import { useWishlist } from '../../context/WishlistContext';
import ShareButton from './ShareButton';

const round = 'flex h-9 w-9 items-center justify-center rounded-full bg-white/95 text-gray-700 shadow hover:text-blue-600';
const wide = 'flex w-full items-center justify-center gap-2 rounded-lg border border-gray-300 whitespace-nowrap px-2 py-2.5 text-sm font-semibold text-gray-700 hover:border-blue-500 hover:text-blue-600';

/**
 * Save to wishlist, add to cart, and share. On a card they are round buttons over the picture
 * (`className` places them). On the product page (`wide`) save and share are labelled buttons;
 * the page has its own cart button. A card offers the cart when the store takes WhatsApp orders.
 */
export default function ProductTools({ product, referral, whatsappNumber, wide: asRow = false, className = '' }) {
  const wishlist = useWishlist();
  const cart = useCart();
  const saved = wishlist.has(product.id || product.product_id);

  const toggle = () => {
    if (wishlist.toggle(product)) toast.success('Saved to your wishlist', { description: product.name });
  };

  const addToCart = () => {
    cart.add(cartItemFrom(product));
    toast.success('Added to cart', { description: product.name });
  };

  const heart = (
    <button type="button" onClick={toggle} aria-pressed={saved}
      aria-label={saved ? `Remove ${product.name} from your wishlist` : `Save ${product.name} to your wishlist`}
      title={saved ? 'Remove from wishlist' : 'Add to wishlist'}
      className={asRow ? wide : round}>
      <Heart className={`h-4 w-4 shrink-0 ${saved ? 'fill-red-500 text-red-500' : ''}`} />
      {asRow && <span>{saved ? 'In your wishlist' : 'Add to wishlist'}</span>}
    </button>
  );

  return (
    <div className={asRow ? `grid grid-cols-[3fr_2fr] gap-3 ${className}` : `flex flex-col gap-2 ${className}`}>
      {heart}
      {!asRow && !product.is_digital && whatsappNumber && (
        <button type="button" onClick={addToCart} aria-label={`Add ${product.name} to cart`} title="Add to cart" className={round}>
          <ShoppingCart className="h-4 w-4 shrink-0" />
        </button>
      )}
      <ShareButton product={product} referral={referral} label={asRow} className={asRow ? wide : round} />
    </div>
  );
}
