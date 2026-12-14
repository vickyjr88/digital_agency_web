import { Zap } from 'lucide-react';

// For dark backgrounds: the shop header and footer.
// `compact` keeps only the mark on narrow screens.
export default function VoltLogo({ compact = false }) {
  return (
    <span className="volt-heading flex items-center gap-2 text-2xl font-bold uppercase tracking-tight text-white">
      <span className="flex h-9 w-9 items-center justify-center rounded-lg bg-[#E6FF2B] text-[#0B0D12]">
        <Zap className="h-5 w-5" fill="currentColor" />
      </span>
      <span className={compact ? 'max-sm:sr-only' : undefined}>Volt<span className="text-[#E6FF2B]">254</span></span>
    </span>
  );
}
