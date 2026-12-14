import { MessageCircle } from 'lucide-react';
import { cartItemFrom, useCart } from '../../context/CartContext';
import { whatsappInquiryUrl, whatsappMessageUrl } from '../../utils/whatsapp';
import { track } from '../../utils/analytics';
import { record } from '../../utils/shopEvents';

// One size for every card, and never two lines.
const green = 'flex h-11 w-full items-center justify-center gap-2 whitespace-nowrap rounded-lg bg-[#25D366] px-2 text-sm font-semibold text-white transition-colors hover:bg-[#20bd5a]';

/**
 * The WhatsApp button under every listing. Adding to the cart sits with the icons on the picture.
 * - priced: "Order on WhatsApp" opens the order sheet, so the order is recorded
 * - no price, or digital (bought online): "Inquire on WhatsApp" opens a chat about the product
 */
export default function ListingActions({ product, whatsappNumber, path }) {
  const cart = useCart();
  const item = cartItemFrom(product);
  const unpriced = item.price == null;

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
        <MessageCircle className="h-4 w-4 shrink-0" /> Inquire on WhatsApp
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

  return primary ? <div className="relative z-20">{primary}</div> : null;
}
