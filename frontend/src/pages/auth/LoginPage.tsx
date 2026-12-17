
import React, { useState, useEffect } from "react";
import { Link, useNavigate } from "react-router-dom";
import { GraduationCap, Loader2 } from "lucide-react";

import { AlertBanner } from "../../components/AlertBanner";
import { useAuth } from "../../contexts/AuthContext";

export const LoginPage: React.FC = () => {
  const { signIn, configured, user, loading } = useAuth();
  const navigate = useNavigate();

  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  // Redirect according to the authenticated backend role.
  useEffect(() => {
    if (!user) return;

    switch (user.role) {
      case "admin":
        navigate("/admin", { replace: true });
        break;

      case "faculty":
        navigate("/faculty", { replace: true });
        break;

      case "student":
        navigate("/student", { replace: true });
        break;

      default:
        setError(
          "Your account has an invalid role. Contact the administrator."
        );
    }
  }, [user, navigate]);

  const handleSubmit = async (
    e: React.FormEvent<HTMLFormElement>
  ) => {
    e.preventDefault();
    setError(null);

    const normalizedUsername = username.trim().toLowerCase();

    if (!normalizedUsername || !password) {
      setError("Please enter your username and password.");
      return;
    }

    if (!/^[a-z0-9_]{3,20}$/.test(normalizedUsername)) {
      setError(
        "Username must contain 3–20 letters, numbers, or underscores."
      );
      return;
    }

    if (loading || submitting) return;

    setSubmitting(true);

    try {
      await signIn(normalizedUsername, password);
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : "Unable to sign in. Please try again."
      );
    } finally {
      setSubmitting(false);
    }
  };

  const isBusy = submitting || loading;

  return (
    <div className="flex min-h-screen items-center justify-center bg-brand-bg px-4 py-10">
      <div className="w-full max-w-md rounded-2xl border border-brand-border bg-white p-8 shadow-sm">

        {/* Application heading */}
        <div className="mb-6 flex items-center gap-3">
          <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-brand-primary text-white">
            <GraduationCap className="h-6 w-6" />
          </div>

          <div>
            <h1 className="text-xl font-bold text-brand-navy">
              Sign in to ProjectMentor AI
            </h1>

            <p className="text-xs text-brand-muted">
              Secure username authentication
            </p>
          </div>
        </div>

        {/* Configuration warning */}
        {!configured && (
          <div className="mb-4">
            <AlertBanner
              variant="warning"
              title="Supabase Configuration Required"
              message="Set VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY in frontend/.env."
            />
          </div>
        )}

        {/* Login error */}
        {error && (
          <div className="mb-4">
            <AlertBanner
              variant="error"
              message={error}
            />
          </div>
        )}

        {/* Login form */}
        <form onSubmit={handleSubmit} className="space-y-4">

          <div>
            <label
              htmlFor="username"
              className="mb-1.5 block text-sm font-semibold text-brand-navy"
            >
              Username
            </label>

            <input
              id="username"
              type="text"
              value={username}
              onChange={(e) => setUsername(e.target.value)}
              placeholder="Enter your username"
              autoComplete="username"
              autoCapitalize="none"
              spellCheck={false}
              className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
              required
              disabled={isBusy}
            />
          </div>

          <div>
            <label
              htmlFor="password"
              className="mb-1.5 block text-sm font-semibold text-brand-navy"
            >
              Password
            </label>

            <input
              id="password"
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="Enter your password"
              autoComplete="current-password"
              className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
              required
              disabled={isBusy}
            />
          </div>

          <button
            type="submit"
            disabled={isBusy || !configured}
            className="flex w-full items-center justify-center gap-2 rounded-xl bg-brand-navy px-4 py-3 text-sm font-semibold text-white hover:bg-brand-primary disabled:cursor-not-allowed disabled:opacity-60"
          >
            {isBusy && (
              <Loader2 className="h-4 w-4 animate-spin" />
            )}

            {isBusy ? "Signing in..." : "Sign In"}
          </button>
        </form>

        {/* Registration link */}
        <p className="mt-6 text-center text-sm text-brand-muted">
          New to ProjectMentor AI?{" "}
          <Link
            to="/register"
            className="font-semibold text-brand-primary hover:underline"
          >
            Create an account
          </Link>
        </p>
      </div>
    </div>
  );
};
