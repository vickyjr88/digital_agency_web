// Tells our own server what shoppers do, for the admin Analytics page. Only the
// action is sent: no names, numbers or device ids.
const API = import.meta.env.VITE_API_URL || 'http://localhost:4001/api';
const STAFF_DEVICE = 'volt254_no_count';

/** A device the team has signed in on is left out of the counts from then on. */
export function markStaffDevice() {
  try { localStorage.setItem(STAFF_DEVICE, '1'); } catch { /* private browsing */ }
}

/** kind: view, whatsapp, cart or search. */
export function record(kind, data = {}) {
  try {
    if (localStorage.getItem(STAFF_DEVICE)) return;
    fetch(`${API}/events`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ kind, ...data }),
      keepalive: true, // so it still arrives when the tap leaves the page
    }).catch(() => {});
  } catch { /* counting must never get in a shopper's way */ }
}

/**
 * The car hire and short stays pages. section: car-hire or stays.
 * kind: visit, open (a car or place opened on the partner's site), browse (the partner's own list),
 * search or filter.
 */
export function recordTravel(section, kind, data = {}) {
  try {
    if (localStorage.getItem(STAFF_DEVICE)) return;
    fetch(`${API}/events/travel`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ section, kind, ...data }),
      keepalive: true,
    }).catch(() => {});
  } catch { /* counting must never get in a visitor's way */ }
}
