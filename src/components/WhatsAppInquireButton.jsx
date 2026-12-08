import { MessageCircle } from 'lucide-react';

export default function WhatsAppInquireButton({ href, className = '' }) {
  return (
    <a
      href={href}
      target="_blank"
      rel="noopener noreferrer"
      className={`flex w-full items-center justify-center gap-2 rounded-lg bg-[#25D366] px-4 py-2.5 text-sm font-semibold text-white transition-colors hover:bg-[#20bd5a] ${className}`}
    >
      <MessageCircle className="w-4 h-4" />
      Inquire on WhatsApp
    </a>
  );
}
