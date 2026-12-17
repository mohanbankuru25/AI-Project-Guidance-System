import React, { useCallback, useEffect, useState } from "react";
import { useParams } from "react-router-dom";
import {
  AlertTriangle,
  Calendar,
  CheckCircle2,
  Circle,
  Clock,
  FileText,
  Layers,
  Loader2,
  MessageSquare,
  Plus,
  RefreshCw,
  ShieldAlert,
  Sparkles,
} from "lucide-react";
import { AlertBanner } from "../../components/AlertBanner";
import { LoadingSpinner } from "../../components/LoadingSpinner";
import { ProgressBar } from "../../components/ProgressBar";
import { StatusBadge } from "../../components/StatusBadge";
import { DashboardLayout } from "../../layouts/DashboardLayout";
import { apiClient, extractApiError } from "../../services/api";
import type { ProjectBundle, ProjectMilestone, ProjectRisk, ProjectTask } from "../../types";
import { DocumentsPanel } from "./DocumentsPanel";
import { MentorChatPanel } from "./MentorChatPanel";

type TabId =
  | "blueprint"
  | "scope"
  | "timeline"
  | "risks"
  | "checkins"
  | "mentor"
  | "documents";

const TABS: Array<{ id: TabId; label: string; icon: React.FC<{ className?: string }> }> = [
  { id: "blueprint", label: "Feasibility & Blueprint", icon: Sparkles },
  { id: "scope", label: "Scope & Tech Stack", icon: Layers },
  { id: "timeline", label: "Milestones & Tasks", icon: Calendar },
  { id: "risks", label: "Risk Analysis", icon: ShieldAlert },
  { id: "checkins", label: "Weekly Check-ins", icon: Clock },
  { id: "mentor", label: "AI Mentor", icon: MessageSquare },
  { id: "documents", label: "Documents", icon: FileText },
];

export const ProjectWorkspacePage: React.FC = () => {
  const { projectId } = useParams<{ projectId: string }>();
  const [bundle, setBundle] = useState<ProjectBundle | null>(null);
  const [activeTab, setActiveTab] = useState<TabId>("blueprint");
  const [loading, setLoading] = useState(true);
  const [busyAction, setBusyAction] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  // Add task form state
  const [newTaskMilestoneId, setNewTaskMilestoneId] = useState<string>("");
  const [newTaskTitle, setNewTaskTitle] = useState("");

  // Add milestone form state
  const [showAddMilestone, setShowAddMilestone] = useState(false);
  const [msWeek, setMsWeek] = useState(1);
  const [msTitle, setMsTitle] = useState("");
  const [msCriteria, setMsCriteria] = useState("");

  // Weekly check-in form state
  const [chkWeek, setChkWeek] = useState(1);
  const [chkCompleted, setChkCompleted] = useState("");
  const [chkProgress, setChkProgress] = useState("");
  const [chkChallenges, setChkChallenges] = useState("");
  const [chkPending, setChkPending] = useState("");
  const [chkHelp, setChkHelp] = useState("");
  const [chkDelayed, setChkDelayed] = useState(false);

  const loadProject = useCallback(async () => {
    if (!projectId) return;
    try {
      const { data } = await apiClient.get<ProjectBundle>(`/api/projects/${projectId}`);
      setBundle(data);
      if (data.milestones.length > 0 && !newTaskMilestoneId) {
        setNewTaskMilestoneId(data.milestones[0].id);
      }
      setChkWeek((data.checkins?.length || 0) + 1);
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setLoading(false);
    }
  }, [projectId, newTaskMilestoneId]);

  useEffect(() => {
    loadProject();
  }, [loadProject]);

  const regenerateBlueprint = async () => {
    if (!projectId) return;
    setError(null);
    setNotice(null);
    setBusyAction("blueprint");
    try {
      await apiClient.post(`/api/projects/${projectId}/blueprint/generate`);
      await loadProject();
      setNotice("AI project blueprint regenerated and saved.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusyAction(null);
    }
  };

  const toggleTask = async (task: ProjectTask) => {
    if (!projectId) return;
    setError(null);
    setBusyAction(`task-${task.id}`);
    try {
      await apiClient.patch(`/api/projects/${projectId}/tasks/${task.id}`, {
        is_completed: !task.is_completed,
      });
      await loadProject();
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusyAction(null);
    }
  };

  const markTaskDelayed = async (task: ProjectTask) => {
    if (!projectId) return;
    setError(null);
    setBusyAction(`task-${task.id}`);
    try {
      await apiClient.patch(`/api/projects/${projectId}/tasks/${task.id}`, {
        status: task.status === "delayed" ? "in_progress" : "delayed",
        is_completed: false,
      });
      await loadProject();
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusyAction(null);
    }
  };

  const handleAddTask = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!projectId || !newTaskMilestoneId || !newTaskTitle.trim()) return;
    setError(null);
    setBusyAction("add-task");
    try {
      await apiClient.post(
        `/api/projects/${projectId}/milestones/${newTaskMilestoneId}/tasks`,
        { title: newTaskTitle.trim(), estimated_hours: 3 }
      );
      setNewTaskTitle("");
      await loadProject();
      setNotice("Task added and project progress recalculated.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusyAction(null);
    }
  };

  const handleAddMilestone = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!projectId || !msTitle.trim() || !msCriteria.trim()) return;
    setError(null);
    setBusyAction("add-milestone");
    try {
      await apiClient.post(`/api/projects/${projectId}/milestones`, {
        week_number: msWeek,
        title: msTitle.trim(),
        completion_criteria: msCriteria.trim(),
        expected_deliverables: [],
      });
      setMsTitle("");
      setMsCriteria("");
      setShowAddMilestone(false);
      await loadProject();
      setNotice("Milestone added to your project timeline.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusyAction(null);
    }
  };

  const updateMilestoneStatus = async (
    milestone: ProjectMilestone,
    status: "pending" | "in_progress" | "completed" | "delayed"
  ) => {
    if (!projectId) return;
    setError(null);
    setBusyAction(`ms-${milestone.id}`);
    try {
      await apiClient.patch(`/api/projects/${projectId}/milestones/${milestone.id}`, {
        status,
      });
      await loadProject();
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusyAction(null);
    }
  };

  const runRiskReassessment = async () => {
    if (!projectId) return;
    setError(null);
    setNotice(null);
    setBusyAction("risks");
    try {
      await apiClient.post(`/api/projects/${projectId}/risks/assess`);
      await loadProject();
      setNotice("Gemini risk assessment updated.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusyAction(null);
    }
  };

  const updateRiskStatus = async (risk: ProjectRisk, status: "open" | "mitigating" | "resolved") => {
    if (!projectId) return;
    setError(null);
    try {
      await apiClient.patch(`/api/projects/${projectId}/risks/${risk.id}`, { status });
      await loadProject();
    } catch (err) {
      setError(extractApiError(err));
    }
  };

  const submitCheckin = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!projectId) return;
    setError(null);
    setNotice(null);
    setBusyAction("checkin");
    try {
      await apiClient.post(`/api/projects/${projectId}/checkins`, {
        week_number: chkWeek,
        tasks_completed: chkCompleted,
        current_progress: chkProgress,
        challenges_faced: chkChallenges,
        tasks_pending: chkPending,
        help_required: chkHelp,
        is_delayed: chkDelayed,
      });
      setChkCompleted("");
      setChkProgress("");
      setChkChallenges("");
      setChkPending("");
      setChkHelp("");
      setChkDelayed(false);
      await loadProject();
      setNotice("Weekly check-in submitted and analyzed by AI Mentor.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusyAction(null);
    }
  };

  const respondAdjustment = async (checkinId: string, decision: "approved" | "rejected") => {
    if (!projectId) return;
    setError(null);
    setNotice(null);
    setBusyAction(`adj-${checkinId}`);
    try {
      await apiClient.post(`/api/projects/${projectId}/checkins/${checkinId}/adjustment`, {
        decision,
      });
      await loadProject();
      setNotice(
        decision === "approved"
          ? "Plan adjustment approved and applied while preserving your original plan."
          : "Plan adjustment declined; original timeline retained."
      );
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusyAction(null);
    }
  };

  if (loading) {
    return (
      <DashboardLayout title="Project Workspace">
        <LoadingSpinner label="Loading project blueprint & progress..." />
      </DashboardLayout>
    );
  }

  if (!bundle) {
    return (
      <DashboardLayout title="Project Workspace">
        <AlertBanner variant="error" message={error || "Project could not be loaded."} />
      </DashboardLayout>
    );
  }

  const {
    project,
    blueprint,
    scope,
    technology_recommendations: tech,
    milestones,
    risks,
    checkins,
    faculty_reviews: reviews,
    progress,
    progress_history: history,
  } = bundle;

  return (
    <DashboardLayout title={project.title}>
      <div className="space-y-6">
        {error && <AlertBanner variant="error" message={error} />}
        {notice && <AlertBanner variant="success" message={notice} />}

        {/* Top Project Header Card */}
        <div className="rounded-2xl border border-brand-border bg-white p-6">
          <div className="flex flex-col justify-between gap-4 lg:flex-row lg:items-center">
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <span className="text-xs font-bold uppercase tracking-wider text-brand-primary">
                  {project.domain}
                </span>
                <StatusBadge value={project.status} />
                <StatusBadge value={`Risk: ${project.risk_level}`} />
                <StatusBadge value={`Plan: ${project.plan_approval_status}`} />
              </div>
              <h2 className="mt-2 text-xl font-bold text-brand-navy">{project.title}</h2>
              <p className="mt-1 text-sm text-brand-muted">{project.description}</p>
            </div>

            <div className="flex shrink-0 flex-col gap-2 sm:min-w-[240px]">
              <ProgressBar
                percentage={progress.progress_percentage}
                label={`${progress.completed_tasks}/${progress.total_tasks} Tasks Completed`}
              />
              <div className="flex items-center justify-between text-xs text-brand-muted">
                <span>
                  Milestones: {progress.completed_milestones}/{progress.total_milestones}
                </span>
                <span>Delayed tasks: {progress.delayed_tasks}</span>
              </div>
            </div>
          </div>

          {/* Tabs */}
          <div className="mt-6 flex flex-wrap gap-2 border-t border-brand-border pt-4">
            {TABS.map((tab) => {
              const Icon = tab.icon;
              const active = activeTab === tab.id;
              return (
                <button
                  key={tab.id}
                  type="button"
                  onClick={() => setActiveTab(tab.id)}
                  className={`inline-flex items-center gap-2 rounded-xl px-3.5 py-2 text-xs font-semibold transition ${
                    active
                      ? "bg-brand-navy text-white"
                      : "border border-brand-border bg-brand-bg text-brand-navy hover:bg-slate-100"
                  }`}
                >
                  <Icon className="h-3.5 w-3.5" />
                  {tab.label}
                </button>
              );
            })}
          </div>
        </div>

        {/* TAB 1: BLUEPRINT & FEASIBILITY */}
        {activeTab === "blueprint" && (
          <div className="space-y-6">
            {blueprint?.generation_status === "failed" && (
              <AlertBanner
                variant="error"
                title="AI Blueprint Generation Failed"
                message={
                  blueprint.generation_error ||
                  "Previous generation attempt failed. Click Retry AI Generation below."
                }
              />
            )}
            {!blueprint || blueprint.generation_status === "failed" ? (
              <div className="rounded-2xl border border-brand-border bg-white p-8 text-center">
                <p className="text-sm text-brand-muted">
                  {blueprint?.generation_status === "failed"
                    ? "You can retry Gemini blueprint generation without losing any completed tasks."
                    : "AI blueprint has not been generated for this project yet."}
                </p>
                <button
                  type="button"
                  onClick={regenerateBlueprint}
                  disabled={busyAction === "blueprint"}
                  className="mt-4 inline-flex items-center gap-2 rounded-xl bg-brand-navy px-5 py-2.5 text-sm font-semibold text-white hover:bg-brand-primary"
                >
                  {busyAction === "blueprint" ? (
                    <Loader2 className="h-4 w-4 animate-spin" />
                  ) : (
                    <Sparkles className="h-4 w-4" />
                  )}
                  {blueprint?.generation_status === "failed"
                    ? "Retry AI Blueprint Generation"
                    : "Generate AI Blueprint Now"}
                </button>
              </div>
            ) : (
              <>
                <div className="grid gap-6 lg:grid-cols-3">
                  <div className="rounded-2xl border border-brand-border bg-white p-6">
                    <div className="flex items-center justify-between">
                      <span className="text-xs font-bold uppercase text-brand-muted">
                        Feasibility Score
                      </span>
                      <StatusBadge value={blueprint.complexity_level} />
                    </div>
                    <p className="mt-3 text-4xl font-extrabold text-brand-navy">
                      {blueprint.feasibility_score}
                      <span className="text-lg font-normal text-brand-muted">/100</span>
                    </p>
                    <p className="mt-2 text-xs text-brand-muted">
                      Est. Time: {blueprint.estimated_development_time}
                    </p>
                    <p className="mt-3 text-xs leading-relaxed text-brand-text">
                      {blueprint.feasibility_explanation}
                    </p>
                    <button
                      type="button"
                      onClick={regenerateBlueprint}
                      disabled={busyAction === "blueprint"}
                      className="mt-4 inline-flex items-center gap-1.5 rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-xs font-semibold text-brand-navy hover:border-brand-primary"
                    >
                      <RefreshCw
                        className={`h-3.5 w-3.5 ${busyAction === "blueprint" ? "animate-spin" : ""}`}
                      />
                      Regenerate Blueprint
                    </button>
                  </div>

                  <div className="rounded-2xl border border-brand-border bg-white p-6 lg:col-span-2">
                    <h3 className="text-sm font-bold text-brand-navy">
                      Feasibility Rubric Breakdown (100 Points)
                    </h3>
                    <div className="mt-4 grid gap-4 sm:grid-cols-2">
                      <ProgressBar
                        percentage={(blueprint.feasibility_rubric.technical_clarity_score / 25) * 100}
                        label={`Technical Clarity (${blueprint.feasibility_rubric.technical_clarity_score}/25)`}
                      />
                      <ProgressBar
                        percentage={(blueprint.feasibility_rubric.skill_alignment_score / 25) * 100}
                        label={`Skill Alignment (${blueprint.feasibility_rubric.skill_alignment_score}/25)`}
                        colorClass="bg-brand-teal"
                      />
                      <ProgressBar
                        percentage={(blueprint.feasibility_rubric.timeline_realism_score / 25) * 100}
                        label={`Timeline Realism (${blueprint.feasibility_rubric.timeline_realism_score}/25)`}
                        colorClass="bg-brand-blue"
                      />
                      <ProgressBar
                        percentage={(blueprint.feasibility_rubric.resource_availability_score / 25) * 100}
                        label={`Resource Availability (${blueprint.feasibility_rubric.resource_availability_score}/25)`}
                        colorClass="bg-indigo-500"
                      />
                    </div>
                    <p className="mt-4 rounded-xl bg-brand-bg p-3 text-xs leading-relaxed text-brand-text">
                      <span className="font-semibold text-brand-navy">Rubric Notes: </span>
                      {blueprint.feasibility_rubric.scoring_notes}
                    </p>
                  </div>
                </div>

                <div className="grid gap-6 md:grid-cols-2">
                  <div className="rounded-2xl border border-brand-border bg-white p-6 space-y-4">
                    <h3 className="text-sm font-bold text-brand-navy">Skill Readiness Analysis</h3>
                    <div className="flex items-center gap-2">
                      <span className="text-xs text-brand-muted">Readiness:</span>
                      <StatusBadge value={blueprint.skill_analysis.student_readiness_level} />
                    </div>
                    <p className="text-sm text-brand-text">{blueprint.skill_analysis.summary}</p>
                    <div>
                      <p className="text-xs font-bold uppercase text-emerald-700">Matching Skills</p>
                      <div className="mt-1.5 flex flex-wrap gap-1.5">
                        {blueprint.skill_analysis.matching_skills.map((s) => (
                          <span
                            key={s}
                            className="rounded-full bg-emerald-50 px-2.5 py-1 text-xs font-medium text-emerald-800"
                          >
                            {s}
                          </span>
                        ))}
                      </div>
                    </div>
                    <div>
                      <p className="text-xs font-bold uppercase text-amber-700">Skill Gaps to Close</p>
                      <ul className="mt-1 list-disc pl-4 text-xs text-brand-muted">
                        {blueprint.skill_analysis.skill_gaps.map((g) => (
                          <li key={g}>{g}</li>
                        ))}
                      </ul>
                    </div>
                  </div>

                  <div className="rounded-2xl border border-brand-border bg-white p-6 space-y-4">
                    <h3 className="text-sm font-bold text-brand-navy">
                      Strengths, Limitations &amp; Recommendations
                    </h3>
                    <div>
                      <p className="text-xs font-bold uppercase text-emerald-700">Strengths</p>
                      <ul className="mt-1 list-disc pl-4 text-xs text-brand-text">
                        {blueprint.strengths.map((s) => (
                          <li key={s}>{s}</li>
                        ))}
                      </ul>
                    </div>
                    <div>
                      <p className="text-xs font-bold uppercase text-amber-700">
                        Limitations &amp; Challenges
                      </p>
                      <ul className="mt-1 list-disc pl-4 text-xs text-brand-muted">
                        {[...blueprint.limitations, ...blueprint.potential_challenges].map((c) => (
                          <li key={c}>{c}</li>
                        ))}
                      </ul>
                    </div>
                    <div>
                      <p className="text-xs font-bold uppercase text-brand-primary">Recommendations</p>
                      <ul className="mt-1 list-disc pl-4 text-xs text-brand-text">
                        {blueprint.recommendations.map((r) => (
                          <li key={r}>{r}</li>
                        ))}
                      </ul>
                    </div>
                  </div>
                </div>

                {reviews.length > 0 && (
                  <div className="rounded-2xl border border-brand-border bg-white p-6">
                    <h3 className="text-sm font-bold text-brand-navy">Faculty Reviews &amp; Feedback</h3>
                    <div className="mt-3 space-y-3">
                      {reviews.map((rev) => (
                        <div key={rev.id} className="rounded-xl border border-brand-border bg-brand-bg p-4">
                          <div className="flex items-center justify-between">
                            <StatusBadge value={rev.decision} />
                            <span className="text-xs text-brand-muted capitalize">
                              {rev.review_type.replace("_", " ")}
                            </span>
                          </div>
                          <p className="mt-2 text-sm text-brand-text">{rev.comment}</p>
                        </div>
                      ))}
                    </div>
                  </div>
                )}
              </>
            )}
          </div>
        )}

        {/* TAB 2: SCOPE & TECH STACK */}
        {activeTab === "scope" && (
          <div className="space-y-6">
            {scope && (
              <div className="rounded-2xl border border-brand-border bg-white p-6 space-y-5">
                <h3 className="text-base font-bold text-brand-navy">Project Scope Definition</h3>
                <div>
                  <p className="text-xs font-bold uppercase text-brand-muted">Problem Statement</p>
                  <p className="mt-1 text-sm leading-relaxed text-brand-text">
                    {scope.problem_statement}
                  </p>
                </div>

                <div className="grid gap-5 md:grid-cols-2">
                  <div>
                    <p className="text-xs font-bold uppercase text-brand-primary">Objectives</p>
                    <ul className="mt-2 list-disc space-y-1 pl-4 text-sm text-brand-text">
                      {scope.objectives.map((o) => (
                        <li key={o}>{o}</li>
                      ))}
                    </ul>
                  </div>
                  <div>
                    <p className="text-xs font-bold uppercase text-brand-primary">
                      Expected Deliverables
                    </p>
                    <ul className="mt-2 list-disc space-y-1 pl-4 text-sm text-brand-text">
                      {scope.expected_deliverables.map((d) => (
                        <li key={d}>{d}</li>
                      ))}
                    </ul>
                  </div>
                  <div>
                    <p className="text-xs font-bold uppercase text-brand-navy">
                      Functional Requirements
                    </p>
                    <ul className="mt-2 list-disc space-y-1 pl-4 text-xs text-brand-text">
                      {scope.functional_requirements.map((f) => (
                        <li key={f}>{f}</li>
                      ))}
                    </ul>
                  </div>
                  <div>
                    <p className="text-xs font-bold uppercase text-brand-navy">
                      Non-Functional Requirements
                    </p>
                    <ul className="mt-2 list-disc space-y-1 pl-4 text-xs text-brand-text">
                      {scope.non_functional_requirements.map((nf) => (
                        <li key={nf}>{nf}</li>
                      ))}
                    </ul>
                  </div>
                </div>

                <div>
                  <p className="text-xs font-bold uppercase text-brand-navy">Main System Modules</p>
                  <div className="mt-2 grid gap-3 sm:grid-cols-2">
                    {scope.main_modules.map((mod) => (
                      <div
                        key={mod.name}
                        className="rounded-xl border border-brand-border bg-brand-bg p-4"
                      >
                        <p className="text-sm font-bold text-brand-navy">{mod.name}</p>
                        <p className="mt-1 text-xs text-brand-muted">{mod.description}</p>
                      </div>
                    ))}
                  </div>
                </div>

                <div className="grid gap-5 md:grid-cols-2">
                  <div>
                    <p className="text-xs font-bold uppercase text-amber-700">Project Limitations</p>
                    <ul className="mt-1 list-disc pl-4 text-xs text-brand-muted">
                      {scope.project_limitations.map((l) => (
                        <li key={l}>{l}</li>
                      ))}
                    </ul>
                  </div>
                  <div>
                    <p className="text-xs font-bold uppercase text-emerald-700">
                      Future Enhancements
                    </p>
                    <ul className="mt-1 list-disc pl-4 text-xs text-brand-muted">
                      {scope.future_enhancements.map((fe) => (
                        <li key={fe}>{fe}</li>
                      ))}
                    </ul>
                  </div>
                </div>
              </div>
            )}

            {tech && (
              <div className="rounded-2xl border border-brand-border bg-white p-6 space-y-4">
                <h3 className="text-base font-bold text-brand-navy">
                  Recommended Technology Stack
                </h3>
                <p className="text-sm text-brand-text">{tech.overall_rationale}</p>

                <div className="grid gap-4 md:grid-cols-2">
                  {[
                    { title: "Frontend", items: tech.frontend },
                    { title: "Backend", items: tech.backend },
                    { title: "Database", items: tech.database },
                    { title: "AI / ML", items: tech.ai_ml },
                    { title: "Deployment", items: tech.deployment },
                  ]
                    .filter((g) => g.items && g.items.length > 0)
                    .map((group) => (
                      <div
                        key={group.title}
                        className="rounded-xl border border-brand-border bg-brand-bg p-4 space-y-3"
                      >
                        <p className="text-xs font-bold uppercase tracking-wider text-brand-primary">
                          {group.title}
                        </p>
                        {group.items.map((item) => (
                          <div key={item.name} className="space-y-1">
                            <div className="flex items-center justify-between">
                              <span className="text-sm font-bold text-brand-navy">{item.name}</span>
                              <span className="text-[11px] font-medium text-brand-muted">
                                Learn: {item.time_to_learn}
                              </span>
                            </div>
                            <p className="text-xs text-brand-text">{item.reason}</p>
                            <p className="text-xs text-brand-muted">
                              <span className="font-semibold">Skill Fit:</span>{" "}
                              {item.fit_with_student_skills}
                            </p>
                          </div>
                        ))}
                      </div>
                    ))}
                </div>
              </div>
            )}
          </div>
        )}

        {/* TAB 3: TIMELINE, MILESTONES & TASKS */}
        {activeTab === "timeline" && (
          <div className="space-y-6">
            <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-brand-border bg-white p-5">
              <div>
                <h3 className="text-base font-bold text-brand-navy">
                  Week-wise Milestones &amp; Tasks
                </h3>
                <p className="text-xs text-brand-muted">
                  Check off completed tasks to automatically update your project progress percentage.
                </p>
              </div>
              <button
                type="button"
                onClick={() => setShowAddMilestone((v) => !v)}
                className="inline-flex items-center gap-1.5 rounded-xl bg-brand-navy px-4 py-2 text-xs font-semibold text-white hover:bg-brand-primary"
              >
                <Plus className="h-3.5 w-3.5" />
                Add Milestone
              </button>
            </div>

            {showAddMilestone && (
              <form
                onSubmit={handleAddMilestone}
                className="rounded-2xl border border-brand-border bg-white p-5 space-y-4"
              >
                <h4 className="text-sm font-bold text-brand-navy">New Milestone</h4>
                <div className="grid gap-3 sm:grid-cols-3">
                  <input
                    type="number"
                    min={1}
                    max={52}
                    value={msWeek}
                    onChange={(e) => setMsWeek(Number(e.target.value))}
                    placeholder="Week #"
                    className="rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                    required
                  />
                  <input
                    type="text"
                    value={msTitle}
                    onChange={(e) => setMsTitle(e.target.value)}
                    placeholder="Milestone title"
                    className="rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm sm:col-span-2"
                    required
                  />
                </div>
                <input
                  type="text"
                  value={msCriteria}
                  onChange={(e) => setMsCriteria(e.target.value)}
                  placeholder="Completion criteria"
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                  required
                />
                <button
                  type="submit"
                  disabled={busyAction === "add-milestone"}
                  className="rounded-xl bg-brand-primary px-4 py-2 text-xs font-semibold text-white"
                >
                  Save Milestone
                </button>
              </form>
            )}

            {/* Quick Add Task */}
            {milestones.length > 0 && (
              <form
                onSubmit={handleAddTask}
                className="flex flex-wrap items-center gap-3 rounded-2xl border border-brand-border bg-white p-4"
              >
                <select
                  value={newTaskMilestoneId}
                  onChange={(e) => setNewTaskMilestoneId(e.target.value)}
                  className="rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-xs font-medium"
                >
                  {milestones.map((m) => (
                    <option key={m.id} value={m.id}>
                      Week {m.week_number}: {m.title}
                    </option>
                  ))}
                </select>
                <input
                  type="text"
                  value={newTaskTitle}
                  onChange={(e) => setNewTaskTitle(e.target.value)}
                  placeholder="Add a custom task to selected milestone..."
                  className="min-w-[200px] flex-1 rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                />
                <button
                  type="submit"
                  disabled={busyAction === "add-task" || !newTaskTitle.trim()}
                  className="rounded-xl bg-brand-navy px-4 py-2 text-xs font-semibold text-white hover:bg-brand-primary disabled:opacity-50"
                >
                  + Add Task
                </button>
              </form>
            )}

            <div className="space-y-4">
              {milestones.map((m) => (
                <div key={m.id} className="rounded-2xl border border-brand-border bg-white p-5">
                  <div className="flex flex-wrap items-start justify-between gap-3">
                    <div>
                      <div className="flex items-center gap-2">
                        <span className="rounded-lg bg-brand-paleBlue px-2.5 py-1 text-xs font-bold text-brand-primary">
                          Week {m.week_number}
                        </span>
                        <StatusBadge value={m.status} />
                        {m.is_revised && (
                          <span className="rounded-full bg-indigo-50 px-2.5 py-0.5 text-xs font-semibold text-indigo-700">
                            Revised Plan
                          </span>
                        )}
                      </div>
                      <h4 className="mt-2 text-base font-bold text-brand-navy">{m.title}</h4>
                      {m.description && (
                        <p className="mt-1 text-xs text-brand-muted">{m.description}</p>
                      )}
                    </div>

                    <div className="flex items-center gap-2">
                      <select
                        value={m.status}
                        disabled={busyAction === `ms-${m.id}`}
                        onChange={(e) =>
                          updateMilestoneStatus(
                            m,
                            e.target.value as "pending" | "in_progress" | "completed" | "delayed"
                          )
                        }
                        className="rounded-xl border border-brand-border bg-brand-bg px-2.5 py-1.5 text-xs font-semibold text-brand-navy"
                      >
                        <option value="pending">Pending</option>
                        <option value="in_progress">In Progress</option>
                        <option value="completed">Completed</option>
                        <option value="delayed">Delayed</option>
                      </select>
                    </div>
                  </div>

                  <div className="mt-4 space-y-2">
                    {m.tasks.map((task) => (
                      <div
                        key={task.id}
                        className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5"
                      >
                        <button
                          type="button"
                          onClick={() => toggleTask(task)}
                          disabled={busyAction === `task-${task.id}`}
                          className="flex flex-1 items-center gap-3 text-left"
                        >
                          {task.is_completed ? (
                            <CheckCircle2 className="h-5 w-5 shrink-0 text-emerald-600" />
                          ) : (
                            <Circle className="h-5 w-5 shrink-0 text-brand-muted" />
                          )}
                          <div>
                            <p
                              className={`text-sm font-medium ${
                                task.is_completed
                                  ? "text-brand-muted line-through"
                                  : "text-brand-navy"
                              }`}
                            >
                              {task.title}
                            </p>
                            {task.description && (
                              <p className="text-xs text-brand-muted">{task.description}</p>
                            )}
                          </div>
                        </button>

                        <div className="flex items-center gap-2">
                          <span className="text-xs text-brand-muted">{task.estimated_hours}h</span>
                          <StatusBadge value={task.status} />
                          {!task.is_completed && (
                            <button
                              type="button"
                              onClick={() => markTaskDelayed(task)}
                              className="rounded-lg border border-amber-200 bg-amber-50 px-2 py-1 text-[11px] font-semibold text-amber-800 hover:bg-amber-100"
                            >
                              {task.status === "delayed" ? "Clear Delay" : "Mark Delayed"}
                            </button>
                          )}
                        </div>
                      </div>
                    ))}
                  </div>

                  <div className="mt-4 grid gap-3 border-t border-brand-border pt-3 text-xs text-brand-muted sm:grid-cols-2">
                    <div>
                      <span className="font-semibold text-brand-navy">Deliverables: </span>
                      {m.expected_deliverables.join(", ") || "None listed"}
                    </div>
                    <div>
                      <span className="font-semibold text-brand-navy">Completion Criteria: </span>
                      {m.completion_criteria}
                    </div>
                  </div>
                </div>
              ))}
            </div>

            {history.length > 0 && (
              <div className="rounded-2xl border border-brand-border bg-white p-5">
                <h4 className="text-sm font-bold text-brand-navy">Progress History Snapshots</h4>
                <div className="mt-3 space-y-2">
                  {history.slice(-6).reverse().map((pt) => (
                    <div
                      key={pt.id}
                      className="flex items-center justify-between rounded-xl bg-brand-bg px-3.5 py-2 text-xs"
                    >
                      <span className="text-brand-text">
                        {pt.snapshot_note || "Progress snapshot"}
                      </span>
                      <span className="font-bold text-brand-navy">
                        {pt.progress_percentage}% ({pt.completed_tasks}/{pt.total_tasks} tasks)
                      </span>
                    </div>
                  ))}
                </div>
              </div>
            )}
          </div>
        )}

        {/* TAB 4: RISK ANALYSIS */}
        {activeTab === "risks" && (
          <div className="space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-brand-border bg-white p-5">
              <div>
                <h3 className="text-base font-bold text-brand-navy">AI Risk Assessment</h3>
                <p className="text-xs text-brand-muted">
                  Identify technical, skill, schedule, and resource risks with concrete mitigations.
                </p>
              </div>
              <button
                type="button"
                onClick={runRiskReassessment}
                disabled={busyAction === "risks"}
                className="inline-flex items-center gap-2 rounded-xl bg-brand-navy px-4 py-2 text-xs font-semibold text-white hover:bg-brand-primary disabled:opacity-60"
              >
                {busyAction === "risks" ? (
                  <Loader2 className="h-3.5 w-3.5 animate-spin" />
                ) : (
                  <AlertTriangle className="h-3.5 w-3.5" />
                )}
                Re-assess Risks with Gemini
              </button>
            </div>

            <div className="grid gap-4 md:grid-cols-2">
              {risks.map((risk) => (
                <div
                  key={risk.id}
                  className="rounded-2xl border border-brand-border bg-white p-5 space-y-3"
                >
                  <div className="flex items-start justify-between gap-2">
                    <div>
                      <span className="text-xs font-bold uppercase text-brand-primary">
                        {risk.category}
                      </span>
                      <div className="mt-1 flex flex-wrap gap-1.5">
                        <StatusBadge value={`Risk: ${risk.risk_level}`} />
                        <StatusBadge value={`Prob: ${risk.probability}`} />
                        <StatusBadge value={`Impact: ${risk.impact}`} />
                      </div>
                    </div>
                    <select
                      value={risk.status}
                      onChange={(e) =>
                        updateRiskStatus(
                          risk,
                          e.target.value as "open" | "mitigating" | "resolved"
                        )
                      }
                      className="rounded-lg border border-brand-border bg-brand-bg px-2.5 py-1 text-xs font-semibold"
                    >
                      <option value="open">Open</option>
                      <option value="mitigating">Mitigating</option>
                      <option value="resolved">Resolved</option>
                    </select>
                  </div>
                  <p className="text-sm font-semibold text-brand-navy">{risk.risk_description}</p>
                  <p className="text-xs text-brand-text">
                    <span className="font-semibold">Mitigation: </span>
                    {risk.mitigation_strategy}
                  </p>
                  <p className="text-xs text-brand-muted">
                    <span className="font-semibold text-brand-navy">Recommended Action: </span>
                    {risk.recommended_action}
                  </p>
                </div>
              ))}
            </div>
          </div>
        )}

        {/* TAB 5: WEEKLY CHECK-INS & AUTOMATIC PLAN ADJUSTMENTS */}
        {activeTab === "checkins" && (
          <div className="grid gap-6 lg:grid-cols-2">
            <form
              onSubmit={submitCheckin}
              className="rounded-2xl border border-brand-border bg-white p-6 space-y-4"
            >
              <h3 className="text-base font-bold text-brand-navy">Submit Weekly Check-in</h3>
              <p className="text-xs text-brand-muted">
                Gemini analyzes your update, provides tailored feedback, and proposes timeline
                adjustments for your approval if delays occur.
              </p>

              <div className="grid gap-3 sm:grid-cols-2">
                <div>
                  <label className="mb-1 block text-xs font-semibold text-brand-navy">
                    Week Number
                  </label>
                  <input
                    type="number"
                    min={1}
                    max={52}
                    value={chkWeek}
                    onChange={(e) => setChkWeek(Number(e.target.value))}
                    className="w-full rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                    required
                  />
                </div>
                <label className="flex items-center gap-2 pt-5 text-xs font-semibold text-amber-800">
                  <input
                    type="checkbox"
                    checked={chkDelayed}
                    onChange={(e) => setChkDelayed(e.target.checked)}
                  />
                  Experiencing delays or blockers
                </label>
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-brand-navy">
                  Tasks Completed
                </label>
                <textarea
                  rows={2}
                  value={chkCompleted}
                  onChange={(e) => setChkCompleted(e.target.value)}
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                  required
                />
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-brand-navy">
                  Current Progress Summary
                </label>
                <textarea
                  rows={2}
                  value={chkProgress}
                  onChange={(e) => setChkProgress(e.target.value)}
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                  required
                />
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-brand-navy">
                  Tasks Pending
                </label>
                <textarea
                  rows={2}
                  value={chkPending}
                  onChange={(e) => setChkPending(e.target.value)}
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                  required
                />
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-brand-navy">
                  Challenges Faced
                </label>
                <textarea
                  rows={2}
                  value={chkChallenges}
                  onChange={(e) => setChkChallenges(e.target.value)}
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                />
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-brand-navy">
                  Help Required
                </label>
                <input
                  type="text"
                  value={chkHelp}
                  onChange={(e) => setChkHelp(e.target.value)}
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-sm"
                />
              </div>

              <button
                type="submit"
                disabled={busyAction === "checkin"}
                className="flex w-full items-center justify-center gap-2 rounded-xl bg-brand-navy px-4 py-3 text-sm font-semibold text-white hover:bg-brand-primary disabled:opacity-60"
              >
                {busyAction === "checkin" && <Loader2 className="h-4 w-4 animate-spin" />}
                {busyAction === "checkin" ? "Analyzing with AI Mentor..." : "Submit Check-in"}
              </button>
            </form>

            <div className="space-y-4">
              <h3 className="text-base font-bold text-brand-navy">
                Check-in History &amp; Plan Adjustments ({checkins.length})
              </h3>
              {checkins.length === 0 ? (
                <div className="rounded-2xl border border-brand-border bg-white p-6 text-sm text-brand-muted">
                  No weekly check-ins submitted yet.
                </div>
              ) : (
                checkins.map((chk) => (
                  <div
                    key={chk.id}
                    className="rounded-2xl border border-brand-border bg-white p-5 space-y-3"
                  >
                    <div className="flex items-center justify-between">
                      <span className="rounded-lg bg-brand-paleBlue px-2.5 py-1 text-xs font-bold text-brand-primary">
                        Week {chk.week_number}
                      </span>
                      <div className="flex gap-2">
                        {chk.is_delayed && <StatusBadge value="delayed" />}
                        {chk.adjustment_status !== "none" && (
                          <StatusBadge value={chk.adjustment_status} />
                        )}
                      </div>
                    </div>

                    <p className="text-xs text-brand-text">
                      <span className="font-semibold">Completed: </span>
                      {chk.tasks_completed}
                    </p>
                    <p className="text-xs text-brand-muted">
                      <span className="font-semibold text-brand-navy">Pending: </span>
                      {chk.tasks_pending}
                    </p>

                    {chk.ai_feedback && (
                      <div className="rounded-xl bg-brand-bg p-3.5 space-y-2 text-xs">
                        <p className="font-bold text-brand-primary">AI Mentor Feedback</p>
                        <p className="text-brand-text">{chk.ai_feedback.feedback_summary}</p>
                        {chk.ai_feedback.actionable_next_steps?.length > 0 && (
                          <ul className="list-disc pl-4 text-brand-muted">
                            {chk.ai_feedback.actionable_next_steps.map((step) => (
                              <li key={step}>{step}</li>
                            ))}
                          </ul>
                        )}

                        {chk.ai_feedback.plan_adjustment?.adjustment_needed && (
                          <div className="mt-2 rounded-xl border border-amber-200 bg-amber-50 p-3 space-y-2">
                            <p className="font-bold text-amber-900">
                              Recommended Plan Adjustment
                            </p>
                            <p className="text-amber-900">
                              {chk.ai_feedback.plan_adjustment.impact_analysis}
                            </p>
                            <p className="text-amber-800">
                              {chk.ai_feedback.plan_adjustment.revised_timeline_summary}
                            </p>

                            {chk.adjustment_status === "pending_approval" && (
                              <div className="flex gap-2 pt-2">
                                <button
                                  type="button"
                                  disabled={busyAction === `adj-${chk.id}`}
                                  onClick={() => respondAdjustment(chk.id, "approved")}
                                  className="rounded-lg bg-emerald-700 px-3 py-1.5 text-xs font-semibold text-white hover:bg-emerald-800"
                                >
                                  Approve &amp; Apply Revision
                                </button>
                                <button
                                  type="button"
                                  disabled={busyAction === `adj-${chk.id}`}
                                  onClick={() => respondAdjustment(chk.id, "rejected")}
                                  className="rounded-lg border border-brand-border bg-white px-3 py-1.5 text-xs font-semibold text-brand-navy"
                                >
                                  Keep Original Plan
                                </button>
                              </div>
                            )}
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                ))
              )}
            </div>
          </div>
        )}

        {/* TAB 6: AI MENTOR CHAT */}
        {activeTab === "mentor" && (
          <MentorChatPanel projectId={project.id} projectTitle={project.title} />
        )}

        {/* TAB 7: DOCUMENTS */}
        {activeTab === "documents" && <DocumentsPanel projectId={project.id} />}
      </div>
    </DashboardLayout>
  );
};
