// Turns an API refusal into one sentence a person can read.
//
// FastAPI sends a list of problems when a form fails its checks. Handing that list
// straight to a toast makes React throw ("Objects are not valid as a React child")
// and the whole page falls over to the error screen, so always pass text.

const FIELD_NAMES = {
  name: 'Product name',
  description: 'Description',
  category: 'Category',
  price: 'Price',
  compare_at_price: 'Compare-at price',
  commission_rate: 'Commission rate',
  fixed_commission: 'Fixed commission',
  platform_fee_rate: 'Platform fee',
  platform_fee_fixed: 'Platform fee',
  stock_quantity: 'Stock quantity',
  weight: 'Weight',
  dimensions: 'Dimensions',
};

function oneProblem(problem) {
  if (typeof problem === 'string') return problem;
  if (!problem || typeof problem !== 'object') return '';
  const msg = String(problem.msg || '').replace(/^Value error, /, '');
  const loc = Array.isArray(problem.loc) ? problem.loc : [];
  const field = loc.length > 1 ? loc[loc.length - 1] : null;
  const label = typeof field === 'string' ? FIELD_NAMES[field] || field.replace(/_/g, ' ') : null;
  if (!msg) return '';
  return label && !msg.toLowerCase().includes(label.toLowerCase()) ? `${label}: ${msg}` : msg;
}

export function apiErrorText(error, fallback = 'Something went wrong. Please try again.') {
  const data = error?.response?.data;
  const detail = data?.detail ?? data?.message;
  if (typeof detail === 'string' && detail.trim()) return detail;
  if (Array.isArray(detail)) {
    const lines = detail.map(oneProblem).filter(Boolean);
    if (lines.length) return lines.join('. ');
  } else if (detail && typeof detail === 'object') {
    const line = oneProblem(detail);
    if (line) return line;
  }
  if (error?.response?.status === 413) return 'That file is too large for the server.';
  if (error && !error.response && error.request) return 'Could not reach the server. Check your connection and try again.';
  return fallback;
}
