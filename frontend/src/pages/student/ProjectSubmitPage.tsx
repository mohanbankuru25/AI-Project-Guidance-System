import React, { useState } from "react";
import { useNavigate } from "react-router-dom";
import { Loader2, Sparkles } from "lucide-react";
import { AlertBanner } from "../../components/AlertBanner";
import { DashboardLayout } from "../../layouts/DashboardLayout";
import { apiClient, extractApiError } from "../../services/api";

const DOMAINS = [
  "Artificial Intelligence",
  "Machine Learning",
  "Web Development",
  "Mobile Application",
  "Healthcare Technology",
  "Data Science",
  "Cybersecurity",
  "Internet of Things (IoT)",
  "Cloud & DevOps",
  "EdTech",
];

const TECH_PRESETS = [
  "Python",
  "FastAPI",
  "React",
  "TypeScript",
  "Supabase",
  "PostgreSQL",
  "Tailwind CSS",
  "TensorFlow",
  "PyTorch",
  "Docker",
];

export const ProjectSubmitPage: React.FC = () => {
  const navigate = useNavigate();

  const [title, setTitle] = useState("");
  const [description, setDescription] = useState("");
  const [problemStatement, setProblemStatement] = useState("");
  const [domain, setDomain] = useState(DOMAINS[0]);
  const [selectedTechs, setSelectedTechs] = useState<string[]>(["Python", "React"]);
  const [customTech, setCustomTech] = useState("");
  const [durationWeeks, setDurationWeeks] = useState(8);
  const [expectedOutcomes, setExpectedOutcomes] = useState("");
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const toggleTech = (tech: string) => {
    setSelectedTechs((prev) =>
      prev.includes(tech) ? prev.filter((t) => t !== tech) : [...prev, tech]
    );
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);

    const extra = customTech
      .split(",")
      .map((s) => s.trim())
      .filter(Boolean);
    const preferredTechnologies = Array.from(new Set([...selectedTechs, ...extra]));

    setSubmitting(true);
    try {
      const { data } = await apiClient.post<{ project: { id: string } }>("/api/projects", {
        title: title.trim(),
        description: description.trim(),
        problem_statement: problemStatement.trim() || description.trim(),
        domain,
        preferred_technologies: preferredTechnologies,
        duration_weeks: durationWeeks,
        expected_outcomes: expectedOutcomes.trim(),
        trigger_ai_workflow: true,
      });
      navigate(`/student/projects/${data.project.id}`, { replace: true });
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <DashboardLayout title="Submit New Project Idea">
      <div className="mx-auto max-w-3xl">
        <form onSubmit={handleSubmit} className="space-y-6">
          {error && <AlertBanner variant="error" message={error} />}

          <div className="rounded-2xl border border-brand-border bg-white p-6 space-y-5">
            <div>
              <h2 className="text-base font-bold text-brand-navy">Project Proposal Details</h2>
              <p className="mt-1 text-xs text-brand-muted">
                Submitting triggers the coordinated Gemini workflow: Skill Analysis, Feasibility Scoring,
                Scope Definition, Technology Recommendation, Week-wise Timeline, and Risk Assessment.
              </p>
            </div>

            <div>
              <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                Project Title
              </label>
              <input
                type="text"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder="e.g., AI-Assisted Early Plant Disease Diagnosis Platform"
                className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                required
                minLength={3}
              />
            </div>

            <div className="grid gap-4 sm:grid-cols-2">
              <div>
                <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                  Project Domain
                </label>
                <select
                  value={domain}
                  onChange={(e) => setDomain(e.target.value)}
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                >
                  {DOMAINS.map((d) => (
                    <option key={d} value={d}>
                      {d}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                  Project Duration (Weeks)
                </label>
                <input
                  type="number"
                  min={1}
                  max={52}
                  value={durationWeeks}
                  onChange={(e) => setDurationWeeks(Number(e.target.value))}
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  required
                />
              </div>
            </div>

            <div>
              <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                Project Description
              </label>
              <textarea
                rows={4}
                value={description}
                onChange={(e) => setDescription(e.target.value)}
                placeholder="Describe what your project does, target users, and core capabilities..."
                className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                required
                minLength={15}
              />
            </div>

            <div>
              <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                Problem Statement
              </label>
              <textarea
                rows={3}
                value={problemStatement}
                onChange={(e) => setProblemStatement(e.target.value)}
                placeholder="What specific problem does this project solve?"
                className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
              />
            </div>

            <div>
              <label className="mb-2 block text-xs font-semibold text-brand-navy">
                Preferred Technologies
              </label>
              <div className="flex flex-wrap gap-2">
                {TECH_PRESETS.map((tech) => {
                  const active = selectedTechs.includes(tech);
                  return (
                    <button
                      key={tech}
                      type="button"
                      onClick={() => toggleTech(tech)}
                      className={`rounded-full border px-3 py-1.5 text-xs font-semibold transition ${
                        active
                          ? "border-brand-primary bg-brand-primaryLight text-brand-primary"
                          : "border-brand-border bg-brand-bg text-brand-muted hover:bg-slate-100"
                      }`}
                    >
                      {tech}
                    </button>
                  );
                })}
              </div>
              <input
                type="text"
                value={customTech}
                onChange={(e) => setCustomTech(e.target.value)}
                placeholder="Additional technologies (comma-separated, e.g., OpenCV, Redis)"
                className="mt-3 w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
              />
            </div>

            <div>
              <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                Expected Outcomes
              </label>
              <textarea
                rows={3}
                value={expectedOutcomes}
                onChange={(e) => setExpectedOutcomes(e.target.value)}
                placeholder="List concrete deliverables, accuracy targets, or system outcomes..."
                className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                required
                minLength={10}
              />
            </div>
          </div>

          <button
            type="submit"
            disabled={submitting}
            className="flex w-full items-center justify-center gap-2 rounded-xl bg-brand-navy px-6 py-3.5 text-sm font-semibold text-white hover:bg-brand-primary disabled:opacity-60"
          >
            {submitting ? (
              <>
                <Loader2 className="h-4 w-4 animate-spin" />
                Running Gemini Multi-Agent Planning Pipeline...
              </>
            ) : (
              <>
                <Sparkles className="h-4 w-4" />
                Submit Project & Generate AI Blueprint
              </>
            )}
          </button>
        </form>
      </div>
    </DashboardLayout>
  );
};
