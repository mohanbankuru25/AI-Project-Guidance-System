import React, { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import {
  AlertTriangle,
  ArrowRight,
  CheckCircle2,
  Clock,
  FolderKanban,
  ShieldAlert,
  Users,
} from "lucide-react";
import { AlertBanner } from "../../components/AlertBanner";
import { EmptyState } from "../../components/EmptyState";
import { LoadingSpinner } from "../../components/LoadingSpinner";
import { ProgressBar } from "../../components/ProgressBar";
import { StatusBadge } from "../../components/StatusBadge";
import { DashboardLayout } from "../../layouts/DashboardLayout";
import { apiClient, extractApiError } from "../../services/api";
import type { ProgressMetrics, Project } from "../../types";

interface FacultyDashboardResponse {
  summary: {
    total_assigned_students: number;
    total_active_projects: number;
    completed_projects: number;
    projects_in_progress: number;
    delayed_projects: number;
    high_risk_projects: number;
  };
  assigned_projects: Array<{
    assignment_id: string;
    project: Project;
    student: {
      id: string;
      full_name: string;
      email: string;
      department?: string | null;
      year_of_study?: string | null;
    };
    progress: ProgressMetrics;
    open_high_risks: number;
  }>;
}

export const FacultyDashboard: React.FC = () => {
  const [data, setData] = useState<FacultyDashboardResponse | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    apiClient
      .get<FacultyDashboardResponse>("/api/faculty/dashboard")
      .then((res) => setData(res.data))
      .catch((err) => setError(extractApiError(err)))
      .finally(() => setLoading(false));
  }, []);

  if (loading) {
    return (
      <DashboardLayout title="Faculty Dashboard">
        <LoadingSpinner label="Loading assigned students and projects..." />
      </DashboardLayout>
    );
  }

  const summary = data?.summary;
  const rows = data?.assigned_projects || [];

  return (
    <DashboardLayout title="Faculty Dashboard">
      {error && (
        <div className="mb-6">
          <AlertBanner variant="error" message={error} />
        </div>
      )}

      <div className="rounded-2xl border border-brand-border bg-gradient-to-r from-brand-paleBlue to-indigo-50 p-6 sm:p-8">
        <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
          <div>
            <p className="text-xs font-bold uppercase tracking-wider text-brand-primary">
              Faculty Supervision Portal
            </p>
            <h2 className="mt-1 text-2xl font-bold text-brand-navy">
              Live Student &amp; Project Monitoring
            </h2>
            <p className="mt-1 text-sm text-brand-muted">
              Review your assigned student projects, monitor milestone completion, assess delays, and generate AI project health summaries.
            </p>
          </div>
        </div>
      </div>

      {summary && (
        <div className="mt-6 grid gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-6">
          {[
            { label: "Assigned Students", value: summary.total_assigned_students, icon: Users, tone: "bg-blue-50 text-brand-blue" },
            { label: "Active Projects", value: summary.total_active_projects, icon: FolderKanban, tone: "bg-indigo-50 text-brand-primary" },
            { label: "In Progress", value: summary.projects_in_progress, icon: Clock, tone: "bg-teal-50 text-brand-teal" },
            { label: "Completed", value: summary.completed_projects, icon: CheckCircle2, tone: "bg-emerald-50 text-emerald-700" },
            { label: "Delayed", value: summary.delayed_projects, icon: AlertTriangle, tone: "bg-amber-50 text-amber-700" },
            { label: "High Risk", value: summary.high_risk_projects, icon: ShieldAlert, tone: "bg-red-50 text-red-700" },
          ].map((card) => {
            const Icon = card.icon;
            return (
              <div key={card.label} className="rounded-2xl border border-brand-border bg-white p-4">
                <div className="flex items-center justify-between">
                  <span className="text-xs font-semibold text-brand-muted">{card.label}</span>
                  <div className={`rounded-lg p-1.5 ${card.tone}`}>
                    <Icon className="h-4 w-4" />
                  </div>
                </div>
                <p className="mt-3 text-2xl font-bold text-brand-navy">{card.value}</p>
              </div>
            );
          })}
        </div>
      )}

      <div className="mt-8">
        <h3 className="mb-4 text-lg font-bold text-brand-navy">Student-wise Progress</h3>

        {rows.length === 0 ? (
          <EmptyState
            title="No assigned projects yet"
            description="Projects assigned to you by your administrator will appear here for monitoring, feedback, and AI health summaries."
          />
        ) : (
          <div className="overflow-hidden rounded-2xl border border-brand-border bg-white">
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-brand-border bg-slate-50 text-xs font-bold uppercase text-brand-muted">
                  <tr>
                    <th className="px-5 py-3.5">Student</th>
                    <th className="px-5 py-3.5">Project</th>
                    <th className="px-5 py-3.5">Progress</th>
                    <th className="px-5 py-3.5">Status</th>
                    <th className="px-5 py-3.5">Risk</th>
                    <th className="px-5 py-3.5">Plan Review</th>
                    <th className="px-5 py-3.5"></th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-brand-border">
                  {rows.map((row) => (
                    <tr key={row.assignment_id} className="hover:bg-brand-bg/60">
                      <td className="px-5 py-4">
                        <p className="font-semibold text-brand-navy">{row.student.full_name}</p>
                        <p className="text-xs text-brand-muted">{row.student.department || row.student.email}</p>
                      </td>
                      <td className="px-5 py-4">
                        <p className="font-semibold text-brand-navy">{row.project.title}</p>
                        <p className="text-xs text-brand-muted">{row.project.domain}</p>
                      </td>
                      <td className="min-w-[180px] px-5 py-4">
                        <ProgressBar percentage={row.progress.progress_percentage} />
                        <p className="mt-1 text-[11px] text-brand-muted">
                          {row.progress.completed_tasks}/{row.progress.total_tasks} tasks
                        </p>
                      </td>
                      <td className="px-5 py-4">
                        <StatusBadge value={row.project.status} />
                      </td>
                      <td className="px-5 py-4">
                        <StatusBadge value={row.project.risk_level} />
                      </td>
                      <td className="px-5 py-4">
                        <StatusBadge value={row.project.plan_approval_status} />
                      </td>
                      <td className="px-5 py-4 text-right">
                        <Link
                          to={`/faculty/projects/${row.project.id}`}
                          className="inline-flex items-center gap-1 text-xs font-semibold text-brand-primary hover:underline"
                        >
                          Monitor <ArrowRight className="h-3.5 w-3.5" />
                        </Link>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}
      </div>
    </DashboardLayout>
  );
};
