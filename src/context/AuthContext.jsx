import { createContext, useContext, useState, useEffect } from 'react';
import { api } from '../services/api';
import { identifyUser, resetUser, setUserProperties } from '../lib/posthog';
import { markStaffDevice } from '../utils/shopEvents';

const AuthContext = createContext(null);

export const AuthProvider = ({ children }) => {
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);
  const [token, setToken] = useState(localStorage.getItem('token'));

  useEffect(() => {
    if (token) {
      loadUser();
    } else {
      setLoading(false);
    }
  }, [token]);

  useEffect(() => {
    if (user?.areas?.length) markStaffDevice();
  }, [user]);

  const loadUser = async () => {
    try {
      const userData = await api.getProfile();
      setUser(userData);

      // Update PostHog user properties
      if (userData) {
        setUserProperties({
          email: userData.email,
          name: userData.name,
          role: userData.role,
          account_type: userData.account_type,
        });
      }
    } catch (error) {
      console.error('Failed to load user:', error);
      logout();
    } finally {
      setLoading(false);
    }
  };

  const login = async (email, password) => {
    try {
      const response = await api.login(email, password);
      const { access_token, user: userData } = response;

      localStorage.setItem('token', access_token);
      setToken(access_token);

      if (userData) {
        setUser(userData);

        // Identify user in PostHog
        identifyUser(userData.id?.toString() || userData.email, {
          email: userData.email,
          name: userData.name,
          role: userData.role,
          account_type: userData.account_type,
        });
      } else {
        await loadUser();
      }

      return { success: true };
    } catch (error) {
      return { success: false, error: error.message };
    }
  };

  const register = async (userData) => {
    try {
      const response = await api.register(userData);
      const { access_token, user: newUser } = response;

      localStorage.setItem('token', access_token);
      setToken(access_token);

      if (newUser) {
        setUser(newUser);

        // Identify new user in PostHog
        identifyUser(newUser.id?.toString() || newUser.email, {
          email: newUser.email,
          name: newUser.name,
          role: newUser.role,
          account_type: newUser.account_type,
        });
      } else {
        await loadUser();
      }

      return { success: true };
    } catch (error) {
      return { success: false, error: error.message };
    }
  };

  // After a password reset the server hands back a sign-in key directly.
  const signInWithToken = async (accessToken) => {
    localStorage.setItem('token', accessToken);
    setToken(accessToken);
    await loadUser();
  };

  const logout = () => {
    localStorage.removeItem('token');
    setToken(null);
    setUser(null);

    // Reset PostHog user on logout
    resetUser();
  };

  const value = {
    user,
    loading,
    login,
    register,
    signInWithToken,
    logout,
    isAuthenticated: !!user,
  };

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
};

export const useAuth = () => {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
};
