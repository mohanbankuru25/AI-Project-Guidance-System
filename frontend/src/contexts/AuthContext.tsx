
import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useState,
} from "react";

import type { Session } from "@supabase/supabase-js";

import { apiClient } from "../services/api";
import {
  isSupabaseConfigured,
  supabase,
} from "../services/supabase";

import type { AuthUserSummary } from "../types";

interface AuthContextValue {
  session: Session | null;
  user: AuthUserSummary | null;
  loading: boolean;
  configured: boolean;

  signIn: (username: string, password: string) => Promise<void>;

  signUp: (
    fullName: string,
    username: string,
    password: string
  ) => Promise<void>;

  signOut: () => Promise<void>;
  refreshUser: () => Promise<void>;
}

const AuthContext = createContext<AuthContextValue | undefined>(
  undefined
);

const isValidUsername = (username: string): boolean => {
  return /^[a-z0-9_]{3,20}$/.test(username);
};

export const AuthProvider: React.FC<{
  children: React.ReactNode;
}> = ({ children }) => {
  const [session, setSession] = useState<Session | null>(null);
  const [user, setUser] = useState<AuthUserSummary | null>(null);
  const [loading, setLoading] = useState(true);

  // Load authenticated user and role from FastAPI.
  const loadBackendUser = useCallback(
    async (activeSession: Session | null): Promise<void> => {
      if (!activeSession) {
        setUser(null);
        return;
      }

      const { data } = await apiClient.get<AuthUserSummary>(
        "/api/auth/me",
        {
          headers: {
            Authorization: `Bearer ${activeSession.access_token}`,
          },
        }
      );

      if (!data?.id || !data?.role) {
        throw new Error("Backend returned an invalid user profile.");
      }

      const validRoles = ["student", "faculty", "admin"];

      if (!validRoles.includes(data.role)) {
        throw new Error("Your account has an invalid role.");
      }

      if (data.id !== activeSession.user.id) {
        throw new Error(
          "Authenticated user does not match the backend profile."
        );
      }

      setUser(data);
    },
    []
  );

  // Restore and monitor Supabase session.
  useEffect(() => {
    if (!supabase) {
      setLoading(false);
      return;
    }

    let mounted = true;

    const initializeAuth = async () => {
      try {
        const {
          data: { session: initialSession },
          error,
        } = await supabase.auth.getSession();

        if (error) throw error;
        if (!mounted) return;

        setSession(initialSession);
        await loadBackendUser(initialSession);
      } catch (error) {
        console.error("Session initialization failed:", error);

        if (mounted) {
          setUser(null);
        }
      } finally {
        if (mounted) {
          setLoading(false);
        }
      }
    };

    initializeAuth();

    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange(
      (_event, nextSession) => {
        if (!mounted) return;

        setSession(nextSession);
        setLoading(true);

        Promise.resolve().then(async () => {
          if (!mounted) return;

          try {
            await loadBackendUser(nextSession);
          } catch (error) {
            console.error(
              "Backend authentication failed:",
              error
            );

            if (mounted) {
              setUser(null);
            }
          } finally {
            if (mounted) {
              setLoading(false);
            }
          }
        });
      }
    );

    return () => {
      mounted = false;
      subscription.unsubscribe();
    };
  }, [loadBackendUser]);

  // Username-based login through FastAPI.
  const signIn = async (
    username: string,
    password: string
  ): Promise<void> => {
    if (!supabase) {
      throw new Error(
        "Supabase is not configured. Check frontend/.env."
      );
    }

    const normalizedUsername = (username ?? "").trim().toLowerCase();
    const normalizedPassword = password ?? "";

    if (!isValidUsername(normalizedUsername)) {
      throw new Error(
        "Enter a valid username (3–20 letters, numbers, or underscores)."
      );
    }

    if (!normalizedPassword) {
      throw new Error("Please enter your password.");
    }

    setLoading(true);
    setUser(null);

    try {
      const { data } = await apiClient.post<{
        access_token: string;
        refresh_token: string;
        token_type: string;
        expires_in?: number;
      }>("/api/auth/login", {
        username: normalizedUsername,
        password: normalizedPassword,
      });

      if (!data?.access_token || !data?.refresh_token) {
        throw new Error(
          "The login server did not return a valid session."
        );
      }

      const { data: sessionData, error: sessionError } =
        await supabase.auth.setSession({
          access_token: data.access_token,
          refresh_token: data.refresh_token,
        });

      if (sessionError) {
        throw sessionError;
      }

      if (!sessionData.session) {
        throw new Error("Unable to establish your login session.");
      }

      setSession(sessionData.session);
      await loadBackendUser(sessionData.session);
    } catch (error) {
      setSession(null);
      setUser(null);

      console.error("Username login failed:", error);

      if (error instanceof Error) {
        throw error;
      }

      throw new Error("Login failed. Please try again.");
    } finally {
      setLoading(false);
    }
  };

  // Username-only registration through FastAPI.
  // Public registrations are always assigned the student role.
  const signUp = async (
    fullName: string,
    username: string,
    password: string
  ): Promise<void> => {
    if (!supabase || !isSupabaseConfigured) {
      throw new Error(
        "Authentication is not configured. Check frontend/.env."
      );
    }

    const normalizedName = (fullName ?? "").trim();
    const normalizedUsername = (username ?? "").trim().toLowerCase();
    const normalizedPassword = password ?? "";

    if (normalizedName.length < 2) {
      throw new Error("Please enter your full name.");
    }

    if (normalizedName.length > 100) {
      throw new Error("Full name cannot exceed 100 characters.");
    }

    if (!isValidUsername(normalizedUsername)) {
      throw new Error(
        "Username must be 3–20 characters and contain only letters, numbers, and underscores."
      );
    }

    if (normalizedPassword.length < 8) {
      throw new Error(
        "Password must be at least 8 characters long."
      );
    }

    try {
      const { data } = await apiClient.post<{
        message: string;
        username: string;
        user_id: string;
      }>("/api/auth/register", {
        full_name: normalizedName,
        username: normalizedUsername,
        password: normalizedPassword,
      });

      if (!data?.user_id) {
        throw new Error(
          "Registration server did not return a valid account."
        );
      }
    } catch (error: any) {
      console.error("Username registration failed:", error);

      const message =
        error?.response?.data?.detail ||
        error?.message ||
        "Registration failed. Please try again.";

      throw new Error(message);
    }
  };

  // Logout.
  const signOut = async (): Promise<void> => {
    if (supabase) {
      const { error } = await supabase.auth.signOut();

      if (error) {
        throw new Error(error.message);
      }
    }

    setSession(null);
    setUser(null);
  };

  // Refresh authenticated backend profile.
  const refreshUser = async (): Promise<void> => {
    await loadBackendUser(session);
  };

  return (
    <AuthContext.Provider
      value={{
        session,
        user,
        loading,
        configured: isSupabaseConfigured,
        signIn,
        signUp,
        signOut,
        refreshUser,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
};

export function useAuth(): AuthContextValue {
  const context = useContext(AuthContext);

  if (!context) {
    throw new Error(
      "useAuth must be used inside AuthProvider"
    );
  }

  return context;
}
