import React, { useEffect, useState } from "react";
import { Award, Loader2 } from "lucide-react";
import { AlertBanner } from "../../components/AlertBanner";
import { LoadingSpinner } from "../../components/LoadingSpinner";
import { ProgressBar } from "../../components/ProgressBar";
import { StatusBadge } from "../../components/StatusBadge";
import { DashboardLayout } from "../../layouts/DashboardLayout";
import { apiClient, extractApiError } from "../../services/api";
import type { AssessmentQuestion, SkillAssessment } from "../../types";

export const SkillAssessmentPage: React.FC = () => {
  const [questions, setQuestions] = useState<AssessmentQuestion[]>([]);
  const [history, setHistory] = useState<SkillAssessment[]>([]);
  const [answers, setAnswers] = useState<Record<string, { answer: string; self_rating: number }>>({});
  const [weeklyHours, setWeeklyHours] = useState(12);
  const [learningStyle, setLearningStyle] = useState("hands-on");
  const [loading, setLoading] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    Promise.all([
      apiClient.get<{ questions: AssessmentQuestion[] }>("/api/assessments/questions"),
      apiClient.get<{ assessments: SkillAssessment[] }>("/api/assessments"),
    ])
      .then(([qRes, hRes]) => {
        if (!active) return;
        const qs = qRes.data.questions || [];
        setQuestions(qs);
        const init: Record<string, { answer: string; self_rating: number }> = {};
        qs.forEach((q) => {
          init[q.question_id] = { answer: "", self_rating: 3 };
        });
        setAnswers(init);
        setHistory(hRes.data.assessments || []);
      })
      .catch((err) => {
        if (active) setError(extractApiError(err));
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, []);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setSuccess(null);

    const formatted = questions.map((q) => ({
      question_id: q.question_id,
      category: q.category,
      question: q.question,
      answer: (answers[q.question_id]?.answer || "").trim(),
      self_rating: answers[q.question_id]?.self_rating || 3,
    }));

    if (formatted.some((a) => a.answer.length < 10)) {
      setError("Please provide thoughtful answers (at least 10 characters each) for accurate AI evaluation.");
      return;
    }

    setSubmitting(true);
    try {
      const { data } = await apiClient.post<{ assessment: SkillAssessment }>("/api/assessments", {
        answers: formatted,
        weekly_available_hours: weeklyHours,
        preferred_learning_style: learningStyle,
      });
      setHistory((prev) => [data.assessment, ...prev]);
      setSuccess("Skill assessment evaluated by Gemini and saved to Supabase.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <DashboardLayout title="Student Skill Assessment">
      {loading ? (
        <LoadingSpinner label="Loading assessment..." />
      ) : (
        <div className="grid gap-6 lg:grid-cols-3">
          <form onSubmit={handleSubmit} className="space-y-5 lg:col-span-2">
            {error && <AlertBanner variant="error" message={error} />}
            {success && <AlertBanner variant="success" message={success} />}

            <div className="rounded-2xl border border-brand-border bg-white p-6">
              <h2 className="text-base font-bold text-brand-navy">Technical & Subject Readiness Check</h2>
              <p className="mt-1 text-xs text-brand-muted">
                Your responses help Gemini calibrate feasibility, technology choices, and learning guidance.
              </p>

              <div className="mt-5 grid gap-4 sm:grid-cols-2">
                <div>
                  <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                    Weekly Hours Available for Project
                  </label>
                  <input
                    type="number"
                    min={1}
                    max={60}
                    value={weeklyHours}
                    onChange={(e) => setWeeklyHours(Number(e.target.value))}
                    className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  />
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                    Preferred Learning Style
                  </label>
                  <select
                    value={learningStyle}
                    onChange={(e) => setLearningStyle(e.target.value)}
                    className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  >
                    <option value="hands-on">Hands-on / Project-based</option>
                    <option value="documentation">Official Documentation & Guides</option>
                    <option value="video-tutorials">Structured Video Walkthroughs</option>
                    <option value="balanced">Balanced</option>
                  </select>
                </div>
              </div>
            </div>

            {questions.map((q, idx) => (
              <div key={q.question_id} className="rounded-2xl border border-brand-border bg-white p-6">
                <div className="flex items-start justify-between gap-3">
                  <div>
                    <span className="text-[11px] font-bold uppercase tracking-wider text-brand-primary">
                      Question {idx + 1} · {q.category.replace("_", " ")}
                    </span>
                    <p className="mt-1 text-sm font-semibold text-brand-navy">{q.question}</p>
                  </div>
                </div>

                <textarea
                  rows={3}
                  value={answers[q.question_id]?.answer || ""}
                  onChange={(e) =>
                    setAnswers((prev) => ({
                      ...prev,
                      [q.question_id]: {
                        ...prev[q.question_id],
                        answer: e.target.value,
                      },
                    }))
                  }
                  placeholder="Write your answer clearly..."
                  className="mt-3 w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  required
                />

                <div className="mt-3 flex items-center justify-between">
                  <span className="text-xs font-medium text-brand-muted">
                    Self-Confidence Rating (1 = Beginner, 5 = Confident)
                  </span>
                  <div className="flex gap-1.5">
                    {[1, 2, 3, 4, 5].map((rating) => (
                      <button
                        key={rating}
                        type="button"
                        onClick={() =>
                          setAnswers((prev) => ({
                            ...prev,
                            [q.question_id]: {
                              ...prev[q.question_id],
                              self_rating: rating,
                            },
                          }))
                        }
                        className={`h-8 w-8 rounded-lg text-xs font-bold transition ${
                          answers[q.question_id]?.self_rating === rating
                            ? "bg-brand-primary text-white"
                            : "border border-brand-border bg-brand-bg text-brand-navy hover:bg-slate-100"
                        }`}
                      >
                        {rating}
                      </button>
                    ))}
                  </div>
                </div>
              </div>
            ))}

            <button
              type="submit"
              disabled={submitting}
              className="flex w-full items-center justify-center gap-2 rounded-xl bg-brand-navy px-6 py-3 text-sm font-semibold text-white hover:bg-brand-primary disabled:opacity-60"
            >
              {submitting && <Loader2 className="h-4 w-4 animate-spin" />}
              {submitting ? "Evaluating with Gemini AI..." : "Submit Skill Assessment"}
            </button>
          </form>

          {/* Assessment Results Sidebar */}
          <div className="space-y-4">
            <div className="rounded-2xl border border-brand-border bg-white p-6">
              <div className="flex items-center gap-2 text-brand-navy">
                <Award className="h-5 w-5 text-brand-primary" />
                <h3 className="text-base font-bold">Assessment History</h3>
              </div>

              {history.length === 0 ? (
                <p className="mt-3 text-sm text-brand-muted">
                  No skill assessments completed yet. Submit the form to receive your evaluation.
                </p>
              ) : (
                <div className="mt-4 space-y-5">
                  {history.map((item) => (
                    <div
                      key={item.id}
                      className="rounded-xl border border-brand-border bg-brand-bg p-4 space-y-3"
                    >
                      <div className="flex items-center justify-between">
                        <span className="text-lg font-bold text-brand-navy">
                          {item.overall_score}/100
                        </span>
                        <StatusBadge value={item.experience_level} />
                      </div>
                      <ProgressBar
                        percentage={item.technical_knowledge_score}
                        label="Technical Knowledge"
                      />
                      <ProgressBar
                        percentage={item.programming_skill_score}
                        label="Programming Skills"
                        colorClass="bg-brand-teal"
                      />
                      <ProgressBar
                        percentage={item.subject_knowledge_score}
                        label="Subject Knowledge"
                        colorClass="bg-brand-blue"
                      />
                      {item.ai_summary && (
                        <p className="text-xs leading-relaxed text-brand-text">{item.ai_summary}</p>
                      )}
                      {item.strengths.length > 0 && (
                        <div>
                          <p className="text-[11px] font-bold uppercase text-emerald-700">Strengths</p>
                          <ul className="mt-1 list-disc pl-4 text-xs text-brand-muted">
                            {item.strengths.map((s) => (
                              <li key={s}>{s}</li>
                            ))}
                          </ul>
                        </div>
                      )}
                      {item.learning_requirements.length > 0 && (
                        <div>
                          <p className="text-[11px] font-bold uppercase text-amber-700">
                            Learning Requirements
                          </p>
                          <ul className="mt-1 list-disc pl-4 text-xs text-brand-muted">
                            {item.learning_requirements.map((l) => (
                              <li key={l}>{l}</li>
                            ))}
                          </ul>
                        </div>
                      )}
                    </div>
                  ))}
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </DashboardLayout>
  );
};
