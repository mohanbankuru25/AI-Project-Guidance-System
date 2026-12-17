import React from "react";
import { Link } from "react-router-dom";
import {
  ArrowRight,
  Bot,
  CheckCircle2,
  ClipboardCheck,
  FileText,
  GraduationCap,
  ShieldAlert,
  Users,
} from "lucide-react";
import { useAuth } from "../contexts/AuthContext";

export const LandingPage: React.FC = () => {
  const { user } = useAuth();
  const dashboardPath =
    user?.role === "admin"
      ? "/admin"
      : user?.role === "faculty"
      ? "/faculty"
      : "/student";

  return (
    <div className="min-h-screen bg-brand-bg text-brand-text">
      <header className="border-b border-brand-border bg-white">
        <div className="mx-auto flex max-w-7xl items-center justify-between px-4 py-4 sm:px-6">
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-gradient-to-br from-brand-primary to-brand-blue text-white">
              <GraduationCap className="h-6 w-6" />
            </div>
            <span className="text-lg font-bold text-brand-navy">ProjectMentor AI</span>
          </div>
          <div className="flex items-center gap-3">
            {user ? (
              <Link
                to={dashboardPath}
                className="inline-flex items-center gap-2 rounded-xl bg-brand-navy px-4 py-2 text-sm font-semibold text-white hover:bg-brand-primary"
              >
                Go to Dashboard <ArrowRight className="h-4 w-4" />
              </Link>
            ) : (
              <>
                <Link
                  to="/login"
                  className="rounded-xl border border-brand-border bg-white px-4 py-2 text-sm font-semibold text-brand-navy hover:bg-slate-50"
                >
                  Sign In
                </Link>
                <Link
                  to="/register"
                  className="rounded-xl bg-brand-navy px-4 py-2 text-sm font-semibold text-white hover:bg-brand-primary"
                >
                  Get Started
                </Link>
              </>
            )}
          </div>
        </div>
      </header>

      <section className="mx-auto max-w-7xl px-4 py-14 sm:px-6 lg:py-20">
        <div className="rounded-3xl border border-brand-border bg-gradient-to-br from-brand-paleBlue via-white to-indigo-50 p-8 sm:p-12">
          <div className="max-w-3xl">
            <span className="inline-block rounded-full bg-brand-primaryLight px-3 py-1 text-xs font-bold uppercase tracking-wider text-brand-primary">
              Academic Project Guidance Platform
            </span>
            <h1 className="mt-4 text-3xl font-extrabold tracking-tight text-brand-navy sm:text-5xl">
              From Student Idea to Verified Academic Project Delivery
            </h1>
            <p className="mt-4 text-base leading-relaxed text-brand-muted sm:text-lg">
              ProjectMentor AI combines Google Gemini multi-agent planning, Supabase security,
              weekly mentorship check-ins, real task-based progress tracking, and faculty
              project health reviews in one unified academic workspace.
            </p>
            <div className="mt-8 flex flex-wrap gap-4">
              <Link
                to={user ? dashboardPath : "/register"}
                className="inline-flex items-center gap-2 rounded-xl bg-brand-navy px-6 py-3 text-sm font-semibold text-white hover:bg-brand-primary"
              >
                {user ? "Open Workspace" : "Create Student or Faculty Account"}
                <ArrowRight className="h-4 w-4" />
              </Link>
              <Link
                to="/login"
                className="inline-flex items-center gap-2 rounded-xl border border-brand-border bg-white px-6 py-3 text-sm font-semibold text-brand-navy hover:bg-slate-50"
              >
                Sign In to Existing Account
              </Link>
            </div>
          </div>
        </div>

        <div className="mt-12 grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
          {[
            {
              icon: ClipboardCheck,
              title: "Onboarding & Skill Assessment",
              desc: "Capture student academic profile, technical skills, and Gemini-evaluated readiness before project planning.",
            },
            {
              icon: Bot,
              title: "Multi-Agent Gemini Blueprint",
              desc: "Rubric-backed Feasibility Analysis, formal Scope Definition, tailored Tech Stack, and Week-wise Timeline.",
            },
            {
              icon: ShieldAlert,
              title: "Risk Assessment & Plan Adjustments",
              desc: "Proactive technical/schedule risk analysis, weekly check-ins, and student-approved timeline revisions.",
            },
            {
              icon: CheckCircle2,
              title: "Real Progress Tracking",
              desc: "Progress percentages calculated strictly from completed database tasks and milestones, with history snapshots.",
            },
            {
              icon: FileText,
              title: "Synopsis & Report Generation",
              desc: "Generate grounded project synopsis, methodology, and progress reports downloadable in PDF, DOCX, and Markdown.",
            },
            {
              icon: Users,
              title: "Faculty Monitoring & AI Health",
              desc: "Role-isolated faculty dashboard with live project metrics, reviews, plan approvals, and AI health summaries.",
            },
          ].map((feat) => {
            const Icon = feat.icon;
            return (
              <div
                key={feat.title}
                className="rounded-2xl border border-brand-border bg-white p-6"
              >
                <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-brand-paleBlue text-brand-primary">
                  <Icon className="h-5 w-5" />
                </div>
                <h2 className="mt-4 text-base font-bold text-brand-navy">{feat.title}</h2>
                <p className="mt-2 text-sm leading-relaxed text-brand-muted">{feat.desc}</p>
              </div>
            );
          })}
        </div>
      </section>
    </div>
  );
};
