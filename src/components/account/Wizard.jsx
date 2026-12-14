import { Check } from 'lucide-react';

export const field = 'w-full rounded-lg border border-gray-300 bg-white px-3 py-2.5 text-sm focus:border-transparent focus:ring-2 focus:ring-blue-500';
export const primary = 'inline-flex items-center justify-center gap-2 rounded-lg bg-blue-600 px-5 py-2.5 text-sm font-semibold text-white hover:bg-blue-700 disabled:opacity-60';
export const secondary = 'inline-flex items-center justify-center gap-2 rounded-lg border border-gray-300 px-5 py-2.5 text-sm font-semibold text-gray-700 hover:border-blue-500';

export function Label({ text, hint, children }) {
  return (
    <label className="block">
      <span className="mb-1 block text-sm font-semibold text-gray-800">{text}</span>
      {children}
      {hint && <span className="mt-1 block text-xs text-gray-500">{hint}</span>}
    </label>
  );
}

/** A step-by-step card with its place shown at the top. `step` counts from 0. */
export default function Wizard({ steps, step, title, intro, children }) {
  return (
    <div className="mx-auto max-w-xl">
      <ol aria-label="Progress" className="mb-5 flex gap-2">
        {steps.map((name, i) => (
          <li key={name} aria-current={i === step ? 'step' : undefined} className="flex-1">
            <span className={`block h-1.5 rounded-full ${i <= step ? 'bg-blue-600' : 'bg-gray-200'}`} />
            <span className={`mt-1 flex items-center gap-1 text-xs ${i === step ? 'font-semibold text-gray-900' : 'text-gray-500'}`}>
              {i < step && <Check className="h-3 w-3" />} {name}
            </span>
          </li>
        ))}
      </ol>
      <div className="rounded-2xl border border-gray-200 bg-white p-5 sm:p-7">
        <h1 className="text-xl font-bold text-gray-900 sm:text-2xl">{title}</h1>
        {intro && <p className="mt-1 text-sm text-gray-600">{intro}</p>}
        <div className="mt-5">{children}</div>
      </div>
    </div>
  );
}
