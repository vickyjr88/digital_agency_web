import { createContext, useCallback, useContext, useEffect, useState } from 'react';
import { useLocation } from 'react-router-dom';
import { meApi } from '../services/affiliateApi';
import { useAuth } from './AuthContext';
import { pendingOrders, clearPendingOrders } from '../utils/pendingOrders';

const MeContext = createContext(null);

/** What the signed-in person has set up (shops, creator profile, orders). Null until loaded. */
export function MeProvider({ children }) {
  const { user, isAuthenticated } = useAuth();
  const { pathname } = useLocation();
  const [me, setMe] = useState(null);

  const refresh = useCallback(async () => {
    try {
      const { data } = await meApi.get();
      setMe(data);
      return data;
    } catch {
      return null;
    }
  }, []);

  // Reload as they move about, so a new shop or creator profile shows in the menu at once.
  useEffect(() => {
    if (isAuthenticated) refresh();
    else setMe(null);
  }, [isAuthenticated, user?.id, pathname, refresh]);

  // Orders sent from this device before signing in join the account.
  useEffect(() => {
    const waiting = pendingOrders();
    if (!isAuthenticated || !waiting.length) return;
    meApi.claimOrders(waiting).then(() => { clearPendingOrders(); refresh(); }).catch(() => {});
  }, [isAuthenticated, refresh]);

  return <MeContext.Provider value={{ me, refresh }}>{children}</MeContext.Provider>;
}

export const useMe = () => useContext(MeContext);
