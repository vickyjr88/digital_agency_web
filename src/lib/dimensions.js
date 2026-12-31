// Dimensions are typed as "30 x 20 x 10" (length x width x height, cm) and stored as numbers.

const KEYS = ['length', 'width', 'height'];

/** { value } for the API (null when blank), or { error } with words for the seller. */
export function parseDimensions(text) {
  if (text && typeof text === 'object') return { value: text };
  const raw = String(text ?? '').trim();
  if (!raw) return { value: null };
  const parts = raw.split(/\s*(?:x|X|×|\*|,)\s*|\s+/).filter(Boolean);
  const numbers = parts.map((p) => Number(p.toLowerCase().replace('cm', '')));
  if (parts.length < 1 || parts.length > 3 || numbers.some((n) => !Number.isFinite(n))) {
    return { error: 'Dimensions should look like 30 x 20 x 10 (cm), or leave them blank.' };
  }
  if (numbers.some((n) => n <= 0)) return { error: 'Dimensions must be greater than 0.' };
  return { value: Object.fromEntries(numbers.map((n, i) => [KEYS[i], n])) };
}

/** What to show in the text box for stored dimensions. */
export function formatDimensions(value) {
  if (!value) return '';
  if (typeof value === 'string') return value;
  if (typeof value === 'object') return KEYS.filter((k) => value[k] != null).map((k) => value[k]).join(' x ');
  return '';
}
