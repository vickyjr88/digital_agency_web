// Where to go after signing in. Only an address on this site is followed.
export const safeNext = value => (value && value.startsWith('/') && !value.startsWith('//') && !value.includes('\\') ? value : null);
