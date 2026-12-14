import { Heart } from 'lucide-react';
import { toast } from 'sonner';
import { useWishlist } from '../../context/WishlistContext';
import ShareButton from './ShareButton';

const round = 'flex h-9 w-9 items-center justify-center rounded-full bg-white/95 text-gray-700 shadow hover:text-blue-600';
const wide = 'flex w-full items-center justify-center gap-2 rounded-lg border border-gray-300 whitespace-nowrap px-2 py-2.5 text-sm font-semibold text-gray-700 hover:border-blue-500 hover:text-blue-600';

/**
 * Save to wishlist, and share. On a card they are two round buttons over the picture
 * (`className` places them); on the product page (`wide`) they are two labelled buttons.
 */
export default function ProductTools({ product, referral, wide: asRow = false, className = '' }) {
  const wishlist = useWishlist();
  const saved = wishlist.has(product.id || product.product_id);

  const toggle = () => {
    if (wishlist.toggle(product)) toast.success('Saved to your wishlist', { description: product.name });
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
      <ShareButton product={product} referral={referral} label={asRow} className={asRow ? wide : round} />
    </div>
  );
}
