import { useLocation } from 'react-router-dom';
import { isShopPage, STORE_NAME, STORE_WHATSAPP } from '../config/store';
import { whatsappMessageUrl } from '../utils/whatsapp';

export default function FloatingWhatsApp() {
  const { pathname } = useLocation();
  const message = isShopPage(pathname)
    ? `Hi ${STORE_NAME}, I have a question. ${window.location.origin}${pathname}`
    : 'Hi, I have a question about Dexter.';
  const href = whatsappMessageUrl(STORE_WHATSAPP, message);
  if (!href) return null;
  return (
    <a
      href={href}
      target="_blank"
      rel="noopener noreferrer"
      aria-label="Chat with us on WhatsApp"
      title="Chat with us on WhatsApp"
      className="fixed bottom-5 right-5 z-[60] flex h-14 w-14 items-center justify-center rounded-full bg-[#25D366] text-white shadow-xl transition-transform hover:scale-110"
    >
      <svg viewBox="0 0 32 32" className="h-8 w-8" fill="currentColor" aria-hidden="true">
        <path d="M16.004 3C8.82 3 3 8.82 3 16c0 2.294.6 4.532 1.74 6.504L3 29l6.65-1.71A12.94 12.94 0 0 0 16.004 29C23.18 29 29 23.18 29 16S23.18 3 16.004 3zm0 23.8c-1.98 0-3.92-.532-5.61-1.536l-.402-.238-3.946 1.014 1.052-3.846-.262-.416A10.76 10.76 0 0 1 5.2 16c0-5.955 4.848-10.8 10.804-10.8S26.8 10.045 26.8 16 21.96 26.8 16.004 26.8zm5.924-8.09c-.324-.162-1.92-.948-2.218-1.056-.298-.108-.514-.162-.73.162-.216.324-.838 1.056-1.028 1.272-.19.216-.378.244-.702.082-.324-.162-1.37-.504-2.61-1.61-.964-.86-1.616-1.922-1.806-2.246-.19-.324-.02-.5.142-.66.146-.146.324-.378.486-.568.162-.19.216-.324.324-.54.108-.216.054-.406-.028-.568-.082-.162-.73-1.76-1-2.41-.264-.632-.532-.546-.73-.556l-.622-.012c-.216 0-.568.082-.866.406-.298.324-1.136 1.11-1.136 2.708s1.164 3.14 1.326 3.358c.162.216 2.29 3.496 5.548 4.902.776.334 1.38.534 1.852.684.778.248 1.486.212 2.046.128.624-.092 1.92-.784 2.192-1.542.27-.758.27-1.408.19-1.542-.082-.136-.298-.216-.624-.38z" />
      </svg>
    </a>
  );
}
