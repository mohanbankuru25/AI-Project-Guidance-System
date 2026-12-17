
import React, { useState } from "react";
import { Link, useNavigate } from "react-router-dom";
import { GraduationCap, Loader2 } from "lucide-react";

import { AlertBanner } from "../../components/AlertBanner";
import { useAuth } from "../../contexts/AuthContext";

export const RegisterPage: React.FC = () => {
  const { signUp, configured } = useAuth();
  const navigate = useNavigate();

  const [fullName, setFullName] = useState("");
  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");
  const [acceptedTerms, setAcceptedTerms] = useState(false);

  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    setError(null);
    setSuccess(null);

    if (!configured) {
      setError("Authentication is not configured. Please check frontend/.env.");
      return;
    }

    if (fullName.trim().length < 2) {
      setError("Please enter your full name.");
      return;
    }

    const normalizedUsername = username.trim().toLowerCase();

    if (!/^[a-z0-9_]{3,20}$/.test(normalizedUsername)) {
      setError(
        "Username must be 3–20 characters and contain only letters, numbers, and underscores."
      );
      return;
    }

    if (password.length < 8) {
      setError("Password must be at least 8 characters long.");
      return;
    }

    if (password !== confirmPassword) {
      setError("Passwords do not match.");
      return;
    }

    if (!acceptedTerms) {
      setError("Please accept the academic usage terms to continue.");
      return;
    }

    setSubmitting(true);

    try {
      await signUp(
        fullName.trim(),
        normalizedUsername,
        password
      );

      setSuccess(
        "Your account has been created successfully. Please sign in."
      );

      navigate("/login", {
        replace: true,
        state: {
          registrationSuccess: true,
          username: normalizedUsername,
        },
      });
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : "Registration failed. Please try again."
      );
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-brand-bg px-4 py-10">
      <div className="w-full max-w-md rounded-2xl border border-brand-border bg-white p-8 shadow-sm">

        <div className="mb-6 flex items-center gap-3">
          <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-brand-primary text-white">
            <GraduationCap className="h-6 w-6" />
          </div>

          <div>
            <h1 className="text-xl font-bold text-brand-navy">
              Create Student Account
            </h1>

            <p className="text-xs text-brand-muted">
              Register using your username and password.
              Faculty and Admin roles are assigned by an administrator.
            </p>
          </div>
        </div>

        {!configured && (
          <div className="mb-4">
            <AlertBanner
              variant="warning"
              title="Authentication Configuration Required"
              message="Check VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY in frontend/.env."
            />
          </div>
        )}

        {error && (
          <div className="mb-4">
            <AlertBanner
              variant="error"
              message={error}
            />
          </div>
        )}

        {success && (
          <div className="mb-4">
            <AlertBanner
              variant="success"
              message={success}
            />
          </div>
        )}

        <form onSubmit={handleSubmit} className="space-y-4">

          <div>
            <label className="mb-1.5 block text-sm font-semibold text-brand-navy">
              Full Name
            </label>

            <input
              type="text"
              value={fullName}
              onChange={(e) => setFullName(e.target.value)}
              placeholder="Aarav Sharma"
              autoComplete="name"
              maxLength={100}
              className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
              required
            />
          </div>

          <div>
            <label className="mb-1.5 block text-sm font-semibold text-brand-navy">
              Username
            </label>

            <input
              type="text"
              value={username}
              onChange={(e) => setUsername(e.target.value)}
              placeholder="aarav123"
              minLength={3}
              maxLength={20}
              autoComplete="username"
              className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
              required
            />

            <p className="mt-1 text-xs text-brand-muted">
              3–20 characters. Letters, numbers and underscores only.
            </p>
          </div>

          <div>
            <label className="mb-1.5 block text-sm font-semibold text-brand-navy">
              Password
            </label>

            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="Minimum 8 characters"
              minLength={8}
              maxLength={128}
              autoComplete="new-password"
              className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
              required
            />
          </div>

          <div>
            <label className="mb-1.5 block text-sm font-semibold text-brand-navy">
              Confirm Password
            </label>

            <input
              type="password"
              value={confirmPassword}
              onChange={(e) => setConfirmPassword(e.target.value)}
              placeholder="Repeat password"
              autoComplete="new-password"
              className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
              required
            />
          </div>

          <label className="flex items-start gap-2.5 text-xs text-brand-muted">
            <input
              type="checkbox"
              checked={acceptedTerms}
              onChange={(e) => setAcceptedTerms(e.target.checked)}
              className="mt-0.5 rounded border-brand-border"
              required
            />

            <span>
              I agree to use ProjectMentor AI responsibly for academic
              project planning and guidance.
            </span>
          </label>

          <button
            type="submit"
            disabled={submitting || !configured}
            className="flex w-full items-center justify-center gap-2 rounded-xl bg-brand-navy px-4 py-3 text-sm font-semibold text-white hover:bg-brand-primary disabled:opacity-60"
          >
            {submitting && (
              <Loader2 className="h-4 w-4 animate-spin" />
            )}

            {submitting
              ? "Creating account..."
              : "Create Student Account"}
          </button>
        </form>

        <p className="mt-6 text-center text-sm text-brand-muted">
          Already registered?{" "}
          <Link
            to="/login"
            className="font-semibold text-brand-primary hover:underline"
          >
            Sign in
          </Link>
        </p>

      </div>
    </div>
  );
};
