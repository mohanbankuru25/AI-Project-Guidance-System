import React, { useCallback, useEffect, useState } from "react";
import { useParams } from "react-router-dom";
import { Loader2, Sparkles } from "lucide-react";
import { AlertBanner } from "../../components/AlertBanner";
import { LoadingSpinner } from "../../components/LoadingSpinner";
import { ProgressBar } from "../../components/ProgressBar";
import { StatusBadge } from "../../components/StatusBadge";
import { DashboardLayout } from "../../layouts/DashboardLayout";
import { apiClient, extractApiError } from "../../services/api";
import type {
  FacultyReview,
  Profile,
  ProgressMetrics,
  Project,
  ProjectHealthSummary,
  ProjectMilestone,
  ProjectRisk,
  ProjectScope,
  WeeklyCheckin,
} from "../../types";

interface FacultyProjectView {
  project: Project;
  student: Profile;
  scope: ProjectScope | null;
  milestones: ProjectMilestone[];
  risks: ProjectRisk[];
  checkins: WeeklyCheckin[];
  reviews: FacultyReview[];
  progress: ProgressMetrics;
}

export const FacultyProjectDetailPage: React.FC = () => {
  const { projectId } = useParams<{ projectId: string }>();
  const [view, setView] = useState<FacultyProjectView | null>(null);
  const [healthSummary, setHealthSummary] = useState<ProjectHealthSummary | null>(null);
  const [loading, setLoading] = useState(true);
  const [generatingHealth, setGeneratingHealth] = useState(false);
  const [submittingReview, setSubmittingReview] = useState(false);
  const [decision, setDecision] = useState<"commented" | "approved" | "changes_requested">("approved");
  const [comment, setComment] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  const loadView = useCallback(async () => {
    if (!projectId) return;
    try {
      const { data } = await apiClient.get<FacultyProjectView>(`/api/faculty/projects/${projectId}`);
      setView(data);
      const latestHealth = data.reviews.find((r) => r.ai_health_summary)?.ai_health_summary || null;
      if (latestHealth) setHealthSummary(latestHealth);
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setLoading(false);
    }
  }, [projectId]);

  useEffect(() => {
    loadView();
  }, [loadView]);

  const handleGenerateHealth = async () => {
    if (!projectId) return;
    setError(null);
    setGeneratingHealth(true);
    try {
      const { data } = await apiClient.post<{ health_summary: ProjectHealthSummary }>(
        `/api/faculty/projects/${projectId}/health-summary`
      );
      setHealthSummary(data.health_summary);
      await loadView();
      setNotice("AI Project Health Summary generated from live database records.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setGeneratingHealth(false);
    }
  };

  const handleReviewSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!projectId || !comment.trim()) return;
    setError(null);
    setSubmittingReview(true);
    try {
      await apiClient.post(`/api/faculty/projects/${projectId}/reviews`, {
        review_type: decision === "commented" ? "feedback" : decision === "approved" ? "approval" : "change_request",
        decision,
        comment: comment.trim(),
      });
      setComment("");
      await loadView();
      setNotice("Faculty review recorded.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setSubmittingReview(false);
    }
  };

  if (loading) {
    return (
      <DashboardLayout title="Project Monitoring">
        <LoadingSpinner label="Loading student project data..." />
      </DashboardLayout>
    );
  }

  if (!view) {
    return (
      <DashboardLayout title="Project Monitoring">
        <AlertBanner variant="error" message={error || "Unable to load project."} />
      </DashboardLayout>
    );
  }

  const { project, student, scope, milestones, risks, checkins, reviews, progress } = view;

  return (
    <DashboardLayout title={`Monitor: ${project.title}`}>
      <div className="space-y-6">
        {error && <AlertBanner variant="error" message={error} />}
        {notice && <AlertBanner variant="success" message={notice} />}

        {/* Header */}
        <div className="rounded-2xl border border-brand-border bg-white p-6">
          <div className="flex flex-col justify-between gap-4 lg:flex-row lg:items-center">
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <span className="text-xs font-bold text-brand-primary">
                  Student: {student.full_name} ({student.department || "Academic"})
                </span>
                <StatusBadge value={project.status} />
                <StatusBadge value={`Risk: ${project.risk_level}`} />
                <StatusBadge value={`Plan: ${project.plan_approval_status}`} />
              </div>
              <h2 className="mt-2 text-xl font-bold text-brand-navy">{project.title}</h2>
              <p className="mt-1 text-sm text-brand-muted">{project.description}</p>
            </div>
            <div className="min-w-[230px] space-y-2">
              <ProgressBar
                percentage={progress.progress_percentage}
                label={`${progress.completed_tasks}/${progress.total_tasks} Tasks Completed`}
              />
              <button
                type="button"
                onClick={handleGenerateHealth}
                disabled={generatingHealth}
                className="flex w-full items-center justify-center gap-2 rounded-xl bg-brand-navy px-4 py-2 text-xs font-semibold text-white hover:bg-brand-primary disabled:opacity-60"
              >
                {generatingHealth ? (
                  <Loader2 className="h-3.5 w-3.5 animate-spin" />
                ) : (
                  <Sparkles className="h-3.5 w-3.5" />
                )}
                Generate AI Health Summary
              </button>
            </div>
          </div>
        </div>

        {/* AI Health Summary */}
        {healthSummary && (
          <div className="rounded-2xl border border-indigo-200 bg-indigo-50/60 p-6 space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <h3 className="text-base font-bold text-brand-navy">AI Project Health Summary</h3>
              <StatusBadge value={healthSummary.overall_status} />
            </div>
            <p className="text-sm text-brand-text">{healthSummary.executive_summary}</p>
            <div className="grid gap-4 md:grid-cols-3">
              <div className="rounded-xl bg-white p-4">
                <p className="text-xs font-bold uppercase text-brand-muted">Milestone Status</p>
                <p className="mt-1 text-sm font-semibold text-brand-navy">
                  {healthSummary.completed_milestones} completed · {healthSummary.pending_milestones} pending
                </p>
                <p className="mt-1 text-xs text-brand-muted">
                  Progress: {healthSummary.progress_percentage}%
                </p>
              </div>
              <div className="rounded-xl bg-white p-4">
                <p className="text-xs font-bold uppercase text-brand-muted">Delay Analysis</p>
                <p className="mt-1 text-xs leading-relaxed text-brand-text">
                  {healthSummary.delay_analysis}
                </p>
              </div>
              <div className="rounded-xl bg-white p-4">
                <p className="text-xs font-bold uppercase text-brand-primary">
                  Recommended Faculty Actions
                </p>
                <ul className="mt-1 list-disc pl-4 text-xs text-brand-text">
                  {healthSummary.recommended_faculty_actions.map((act) => (
                    <li key={act}>{act}</li>
                  ))}
                </ul>
              </div>
            </div>
          </div>
        )}

        <div className="grid gap-6 lg:grid-cols-2">
          {/* Scope & Milestones */}
          <div className="space-y-6">
            {scope && (
              <div className="rounded-2xl border border-brand-border bg-white p-6 space-y-3">
                <h3 className="text-base font-bold text-brand-navy">Project Scope</h3>
                <p className="text-xs text-brand-text">{scope.problem_statement}</p>
                <div>
                  <p className="text-xs font-bold uppercase text-brand-primary">Objectives</p>
                  <ul className="mt-1 list-disc pl-4 text-xs text-brand-muted">
                    {scope.objectives.map((o) => (
                      <li key={o}>{o}</li>
                    ))}
                  </ul>
                </div>
              </div>
            )}

            <div className="rounded-2xl border border-brand-border bg-white p-6 space-y-3">
              <h3 className="text-base font-bold text-brand-navy">Milestones ({milestones.length})</h3>
              {milestones.map((m) => (
                <div key={m.id} className="rounded-xl border border-brand-border bg-brand-bg p-3.5">
                  <div className="flex items-center justify-between">
                    <span className="text-xs font-bold text-brand-primary">Week {m.week_number}</span>
                    <StatusBadge value={m.status} />
                  </div>
                  <p className="mt-1 text-sm font-semibold text-brand-navy">{m.title}</p>
                  <p className="mt-1 text-xs text-brand-muted">
                    Tasks: {m.tasks.filter((t) => t.is_completed).length}/{m.tasks.length} done
                  </p>
                </div>
              ))}
            </div>
          </div>

          {/* Risks, Check-ins & Review Form */}
          <div className="space-y-6">
            <form
              onSubmit={handleReviewSubmit}
              className="rounded-2xl border border-brand-border bg-white p-6 space-y-4"
            >
              <h3 className="text-base font-bold text-brand-navy">
                Faculty Feedback &amp; Plan Decision
              </h3>
              <div>
                <label className="mb-1 block text-xs font-semibold text-brand-navy">Decision</label>
                <select
                  value={decision}
                  onChange={(e) =>
                    setDecision(e.target.value as "commented" | "approved" | "changes_requested")
                  }
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                >
                  <option value="approved">Approve Project Plan</option>
                  <option value="changes_requested">Request Plan Changes</option>
                  <option value="commented">Add Feedback Comment</option>
                </select>
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold text-brand-navy">Comment</label>
                <textarea
                  rows={3}
                  value={comment}
                  onChange={(e) => setComment(e.target.value)}
                  placeholder="Provide constructive academic guidance or requested revisions..."
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                  required
                />
              </div>
              <button
                type="submit"
                disabled={submittingReview}
                className="inline-flex items-center gap-2 rounded-xl bg-brand-navy px-5 py-2.5 text-sm font-semibold text-white hover:bg-brand-primary disabled:opacity-60"
              >
                {submittingReview && <Loader2 className="h-4 w-4 animate-spin" />}
                Submit Review
              </button>
            </form>

            <div className="rounded-2xl border border-brand-border bg-white p-6 space-y-3">
              <h3 className="text-base font-bold text-brand-navy">
                Identified Risks ({risks.length})
              </h3>
              {risks.map((r) => (
                <div key={r.id} className="rounded-xl border border-brand-border bg-brand-bg p-3.5">
                  <div className="flex items-center justify-between">
                    <span className="text-xs font-bold text-brand-primary">{r.category}</span>
                    <StatusBadge value={r.risk_level} />
                  </div>
                  <p className="mt-1 text-xs font-medium text-brand-navy">{r.risk_description}</p>
                  <p className="mt-1 text-xs text-brand-muted">Action: {r.recommended_action}</p>
                </div>
              ))}
            </div>

            <div className="rounded-2xl border border-brand-border bg-white p-6 space-y-3">
              <h3 className="text-base font-bold text-brand-navy">
                Weekly Check-ins ({checkins.length})
              </h3>
              {checkins.length === 0 ? (
                <p className="text-xs text-brand-muted">No weekly check-ins submitted yet.</p>
              ) : (
                checkins.map((c) => (
                  <div key={c.id} className="rounded-xl border border-brand-border bg-brand-bg p-3.5">
                    <div className="flex items-center justify-between">
                      <span className="text-xs font-bold text-brand-primary">Week {c.week_number}</span>
                      {c.is_delayed && <StatusBadge value="delayed" />}
                    </div>
                    <p className="mt-1 text-xs text-brand-text">{c.tasks_completed}</p>
                  </div>
                ))
              )}
            </div>

            {reviews.length > 0 && (
              <div className="rounded-2xl border border-brand-border bg-white p-6 space-y-3">
                <h3 className="text-base font-bold text-brand-navy">Review History</h3>
                {reviews.map((rev) => (
                  <div key={rev.id} className="rounded-xl border border-brand-border bg-brand-bg p-3.5">
                    <StatusBadge value={rev.decision} />
                    <p className="mt-2 text-xs text-brand-text">{rev.comment}</p>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
      </div>
    </DashboardLayout>
  );
};
