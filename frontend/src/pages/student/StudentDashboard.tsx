import React, { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import {
  ArrowRight,
  CheckCircle2,
  ClipboardCheck,
  FolderKanban,
  FolderPlus,
  ShieldAlert,
  UserCircle,
} from "lucide-react";
import { AlertBanner } from "../../components/AlertBanner";
import { EmptyState } from "../../components/EmptyState";
import { LoadingSpinner } from "../../components/LoadingSpinner";
import { ProgressBar } from "../../components/ProgressBar";
import { StatusBadge } from "../../components/StatusBadge";
import { DashboardLayout } from "../../layouts/DashboardLayout";
import { apiClient, extractApiError } from "../../services/api";
import type { Profile, Project, SkillAssessment } from "../../types";

export const StudentDashboard: React.FC = () => {
  const [profile, setProfile] = useState<Profile | null>(null);
  const [projects, setProjects] = useState<Project[]>([]);
  const [assessments, setAssessments] = useState<SkillAssessment[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    const load = async () => {
      try {
        const [profRes, projRes, assessRes] = await Promise.all([
          apiClient.get<Profile>("/api/profiles/me"),
          apiClient.get<{ projects: Project[] }>("/api/projects"),
          apiClient.get<{ assessments: SkillAssessment[] }>("/api/assessments"),
        ]);
        if (!active) return;
        setProfile(profRes.data);
        setProjects(projRes.data.projects || []);
        setAssessments(assessRes.data.assessments || []);
      } catch (err) {
        if (active) setError(extractApiError(err));
      } finally {
        if (active) setLoading(false);
      }
    };
    load();
    return () => {
      active = false;
    };
  }, []);

  if (loading) {
    return (
      <DashboardLayout title="Student Dashboard">
        <LoadingSpinner label="Loading your academic workspace..." />
      </DashboardLayout>
    );
  }

  const activeCount = projects.filter((p) => p.status !== "completed" && p.status !== "archived").length;
  const completedCount = projects.filter((p) => p.status === "completed").length;
  const atRiskCount = projects.filter(
    (p) => p.status === "delayed" || ["high", "critical"].includes((p.risk_level || "").toLowerCase())
  ).length;
  const latestAssessment = assessments[0] || null;

  return (
    <DashboardLayout title="Student Dashboard">
      {error && (
        <div className="mb-6">
          <AlertBanner variant="error" message={error} />
        </div>
      )}

      {/* Welcome banner */}
      <div className="rounded-2xl border border-brand-border bg-gradient-to-r from-brand-paleBlue to-indigo-50 p-6 sm:p-8">
        <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
          <div>
            <p className="text-xs font-bold uppercase tracking-wider text-brand-primary">
              Student Project Workspace
            </p>
            <h2 className="mt-1 text-2xl font-bold text-brand-navy">
              Welcome back, {profile?.full_name || "Student"}
            </h2>
            <p className="mt-1 text-sm text-brand-muted">
              Complete your onboarding profile, assess your skills, and manage your Gemini-guided projects.
            </p>
          </div>
          <Link
            to="/student/submit-project"
            className="inline-flex items-center gap-2 self-start rounded-xl bg-brand-navy px-5 py-3 text-sm font-semibold text-white hover:bg-brand-primary"
          >
            <FolderPlus className="h-4 w-4" />
            Submit New Project
          </Link>
        </div>
      </div>

      {/* Onboarding steps */}
      {(!profile?.profile_completed || !latestAssessment) && (
        <div className="mt-6 grid gap-4 sm:grid-cols-2">
          <Link
            to="/student/profile"
            className="flex items-center justify-between rounded-2xl border border-brand-border bg-white p-5 hover:border-brand-primary"
          >
            <div className="flex items-center gap-3.5">
              <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-brand-paleBlue text-brand-primary">
                <UserCircle className="h-5 w-5" />
              </div>
              <div>
                <p className="text-sm font-bold text-brand-navy">
                  1. Complete Academic Profile
                </p>
                <p className="text-xs text-brand-muted">
                  {profile?.profile_completed
                    ? "Profile completed — click to update"
                    : "Add college, department, skills & languages"}
                </p>
              </div>
            </div>
            {profile?.profile_completed ? (
              <CheckCircle2 className="h-5 w-5 text-emerald-600" />
            ) : (
              <ArrowRight className="h-4 w-4 text-brand-primary" />
            )}
          </Link>

          <Link
            to="/student/assessment"
            className="flex items-center justify-between rounded-2xl border border-brand-border bg-white p-5 hover:border-brand-primary"
          >
            <div className="flex items-center gap-3.5">
              <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-brand-paleBlue text-brand-primary">
                <ClipboardCheck className="h-5 w-5" />
              </div>
              <div>
                <p className="text-sm font-bold text-brand-navy">
                  2. Take Skill Assessment
                </p>
                <p className="text-xs text-brand-muted">
                  {latestAssessment
                    ? `Latest score: ${latestAssessment.overall_score}/100 (${latestAssessment.experience_level})`
                    : "Evaluate technical & programming readiness with AI"}
                </p>
              </div>
            </div>
            {latestAssessment ? (
              <CheckCircle2 className="h-5 w-5 text-emerald-600" />
            ) : (
              <ArrowRight className="h-4 w-4 text-brand-primary" />
            )}
          </Link>
        </div>
      )}

      {/* KPI cards */}
      <div className="mt-6 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        {[
          {
            label: "Total Projects",
            value: projects.length,
            sub: "Submitted in workspace",
            icon: FolderKanban,
            color: "text-brand-blue bg-blue-50",
          },
          {
            label: "Active Projects",
            value: activeCount,
            sub: "In progress or planned",
            icon: ClipboardCheck,
            color: "text-brand-teal bg-teal-50",
          },
          {
            label: "Completed Projects",
            value: completedCount,
            sub: "100% tasks done",
            icon: CheckCircle2,
            color: "text-emerald-700 bg-emerald-50",
          },
          {
            label: "At-Risk / Delayed",
            value: atRiskCount,
            sub: "Requires attention",
            icon: ShieldAlert,
            color: "text-amber-700 bg-amber-50",
          },
        ].map((stat) => {
          const Icon = stat.icon;
          return (
            <div key={stat.label} className="rounded-2xl border border-brand-border bg-white p-5">
              <div className="flex items-center justify-between">
                <p className="text-xs font-semibold text-brand-muted">{stat.label}</p>
                <div className={`rounded-xl p-2 ${stat.color}`}>
                  <Icon className="h-4 w-4" />
                </div>
              </div>
              <p className="mt-3 text-3xl font-bold text-brand-navy">{stat.value}</p>
              <p className="mt-1 text-xs text-brand-muted">{stat.sub}</p>
            </div>
          );
        })}
      </div>

      {/* Projects List */}
      <div className="mt-8">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <h3 className="text-lg font-bold text-brand-navy">My Projects</h3>
            <p className="text-xs text-brand-muted">
              Click any project to open its AI Blueprint, Milestones, Mentor Chat, and Reports.
            </p>
          </div>
          <Link
            to="/student/submit-project"
            className="text-sm font-semibold text-brand-primary hover:underline"
          >
            + New Project
          </Link>
        </div>

        {projects.length === 0 ? (
          <EmptyState
            title="No projects submitted yet"
            description="Submit your first academic project idea to generate a personalized Gemini feasibility report, scope, tech stack, and weekly milestone plan."
            action={
              <Link
                to="/student/submit-project"
                className="inline-flex items-center gap-2 rounded-xl bg-brand-navy px-4 py-2.5 text-sm font-semibold text-white hover:bg-brand-primary"
              >
                <FolderPlus className="h-4 w-4" />
                Submit Project Idea
              </Link>
            }
          />
        ) : (
          <div className="grid gap-4 md:grid-cols-2">
            {projects.map((project) => (
              <Link
                key={project.id}
                to={`/student/projects/${project.id}`}
                className="group rounded-2xl border border-brand-border bg-white p-6 transition hover:border-brand-primary"
              >
                <div className="flex items-start justify-between gap-3">
                  <div>
                    <span className="text-xs font-semibold text-brand-primary">{project.domain}</span>
                    <h4 className="mt-1 text-base font-bold text-brand-navy group-hover:text-brand-primary">
                      {project.title}
                    </h4>
                  </div>
                  <div className="flex flex-wrap gap-1.5">
                    <StatusBadge value={project.status} />
                    <StatusBadge value={project.risk_level} />
                  </div>
                </div>

                <p className="mt-2 line-clamp-2 text-sm text-brand-muted">{project.description}</p>

                <div className="mt-4">
                  <ProgressBar
                    percentage={project.progress_percentage || 0}
                    label="Task Completion Progress"
                  />
                </div>

                <div className="mt-4 flex items-center justify-between border-t border-brand-border pt-3 text-xs text-brand-muted">
                  <span>Duration: {project.duration_weeks} weeks</span>
                  <span className="inline-flex items-center gap-1 font-semibold text-brand-primary">
                    Open Workspace <ArrowRight className="h-3.5 w-3.5" />
                  </span>
                </div>
              </Link>
            ))}
          </div>
        )}
      </div>
    </DashboardLayout>
  );
};
