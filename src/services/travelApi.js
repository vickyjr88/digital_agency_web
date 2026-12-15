// Car hire (from gari_me) and short stays (from Mahali Stays), read through our own API,
// which keeps the partners' answers for a few minutes and only passes on public fields.
import axios from 'axios';

const api = axios.create({ baseURL: import.meta.env.VITE_API_URL || 'http://localhost:4001/api' });

export const travelApi = {
  carHire: (params) => api.get('/travel/car-hire', { params }),
  stays: (params) => api.get('/travel/stays', { params }),
};
