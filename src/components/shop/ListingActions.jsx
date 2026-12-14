import { MessageCircle, ShoppingCart } from 'lucide-react';
import { toast } from 'sonner';
import { cartItemFrom, useCart } from '../../context/CartContext';
import { whatsappInquiryUrl, whatsappMessageUrl } from '../../utils/whatsapp';
import { track } from '../../utils/analytics';
import { record } from '../../utils/shopEvents';

const green = 'flex min-w-0 flex-1 items-center justify-center gap-2 rounded-lg bg-[#25D366] px-3 py-2.5 text-sm font-semibold text-white transition-colors hover:bg-[#20bd5a]';

/**
 * The WhatsApp and cart buttons under every listing.
 * - priced: "Order on WhatsApp" opens the order sheet, so the order is recorded
 * - no price: "Inquire on WhatsApp" opens a chat about the product
 * - digital: bought online, so WhatsApp is for questions only
 */
export default function ListingActions({ product, whatsappNumber, path }) {
  const cart = useCart();
  const item = cartItemFrom(product);
  const unpriced = item.price == null;

  const add = () => {
    cart.add(item);
    toast.success('Added to cart', { description: product.name });
  };

  const orderNow = () => {
    track('whatsapp_click', { button: 'order', item_name: product.name, page_path: window.location.pathname });
    record('whatsapp', { detail: 'order', product_id: item.product_id });
    if (!cart.has(item)) cart.add(item);
    cart.open();
  };

  let primary = null;
  if (product.is_digital) {
    const href = whatsappMessageUrl(whatsappNumber, `Hi, I have a question about "${product.name}". ${window.location.origin}${path}`);
    primary = href && (
      <a href={href} target="_blank" rel="noopener noreferrer" data-wa="ask" data-item={product.name} data-product={product.id} className={green}>
        <MessageCircle className="h-4 w-4 shrink-0" /> Ask on WhatsApp
      </a>
    );
  } else if (unpriced) {
    const href = whatsappInquiryUrl(whatsappNumber, product.name, path);
    primary = href && (
      <a href={href} target="_blank" rel="noopener noreferrer" data-wa="inquire" data-item={product.name} data-product={product.id} className={green}>
        <MessageCircle className="h-4 w-4 shrink-0" /> Inquire on WhatsApp
      </a>
    );
  } else if (whatsappNumber) {
    primary = (
      <button type="button" onClick={orderNow} className={green}>
        <MessageCircle className="h-4 w-4 shrink-0" /> Order on WhatsApp
      </button>
    );
  }

  return (
    <div className="relative z-20 flex items-stretch gap-2">
      {primary}
      {!product.is_digital && whatsappNumber && (
        <button
          type="button"
          onClick={add}
          aria-label={`Add ${product.name} to cart`}
          title="Add to cart"
          className="flex shrink-0 items-center justify-center rounded-lg border border-gray-300 px-3 text-gray-700 hover:border-blue-500 hover:text-blue-600"
        >
          <ShoppingCart className="h-4 w-4" />
        </button>
      )}
    </div>
  );
}
