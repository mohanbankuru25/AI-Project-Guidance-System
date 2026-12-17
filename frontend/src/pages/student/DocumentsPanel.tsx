import React, { useEffect, useState } from "react";
import { Download, FileText, Loader2, Sparkles } from "lucide-react";
import { AlertBanner } from "../../components/AlertBanner";
import { LoadingSpinner } from "../../components/LoadingSpinner";
import { apiClient, downloadAuthenticatedFile, extractApiError } from "../../services/api";
import type { ProjectDocument } from "../../types";

const DOCUMENT_TYPES = [
  { value: "synopsis", label: "Project Synopsis" },
  { value: "problem_statement", label: "Problem Statement" },
  { value: "objectives", label: "Project Objectives" },
  { value: "methodology", label: "Methodology & Architecture" },
  { value: "technology_documentation", label: "Technology Documentation" },
  { value: "weekly_progress_report", label: "Weekly Progress Report" },
  { value: "final_progress_report", label: "Final Progress Report" },
];

export const DocumentsPanel: React.FC<{ projectId: string }> = ({ projectId }) => {
  const [documents, setDocuments] = useState<ProjectDocument[]>([]);
  const [selectedType, setSelectedType] = useState("synopsis");
  const [weekNumber, setWeekNumber] = useState<number>(1);
  const [loading, setLoading] = useState(true);
  const [generating, setGenerating] = useState(false);
  const [activeDoc, setActiveDoc] = useState<ProjectDocument | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    setLoading(true);
    apiClient
      .get<{ documents: ProjectDocument[] }>(`/api/projects/${projectId}/documents`)
      .then(({ data }) => {
        if (!active) return;
        const docs = data.documents || [];
        setDocuments(docs);
        setActiveDoc(docs[0] || null);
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
  }, [projectId]);

  const handleGenerate = async () => {
    setError(null);
    setGenerating(true);
    try {
      const { data } = await apiClient.post<{ document: ProjectDocument }>(
        `/api/projects/${projectId}/documents/generate`,
        {
          document_type: selectedType,
          week_number: selectedType === "weekly_progress_report" ? weekNumber : undefined,
        }
      );
      setDocuments((prev) => [data.document, ...prev]);
      setActiveDoc(data.document);
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setGenerating(false);
    }
  };

  const handleDownload = async (doc: ProjectDocument, format: "pdf" | "docx" | "md") => {
    try {
      const slug = doc.document_type.replace(/_/g, "-");
      await downloadAuthenticatedFile(
        `/api/projects/${projectId}/documents/${doc.id}/download?format=${format}`,
        `${slug}.${format}`
      );
    } catch (err) {
      setError(extractApiError(err));
    }
  };

  if (loading) return <LoadingSpinner label="Loading project documents..." />;

  return (
    <div className="space-y-6">
      {error && <AlertBanner variant="error" message={error} />}

      <div className="rounded-2xl border border-brand-border bg-white p-6">
        <h3 className="text-base font-bold text-brand-navy">Generate Academic Documentation</h3>
        <p className="mt-1 text-xs text-brand-muted">
          Generated strictly from verified project data, milestones, tasks, and check-ins in Supabase.
        </p>

        <div className="mt-4 flex flex-wrap items-end gap-3">
          <div className="min-w-[220px] flex-1">
            <label className="mb-1 block text-xs font-semibold text-brand-navy">
              Document Type
            </label>
            <select
              value={selectedType}
              onChange={(e) => setSelectedType(e.target.value)}
              className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
            >
              {DOCUMENT_TYPES.map((dt) => (
                <option key={dt.value} value={dt.value}>
                  {dt.label}
                </option>
              ))}
            </select>
          </div>

          {selectedType === "weekly_progress_report" && (
            <div className="w-32">
              <label className="mb-1 block text-xs font-semibold text-brand-navy">Week #</label>
              <input
                type="number"
                min={1}
                max={52}
                value={weekNumber}
                onChange={(e) => setWeekNumber(Number(e.target.value))}
                className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
              />
            </div>
          )}

          <button
            type="button"
            onClick={handleGenerate}
            disabled={generating}
            className="inline-flex items-center gap-2 rounded-xl bg-brand-navy px-5 py-2.5 text-sm font-semibold text-white hover:bg-brand-primary disabled:opacity-60"
          >
            {generating ? (
              <Loader2 className="h-4 w-4 animate-spin" />
            ) : (
              <Sparkles className="h-4 w-4" />
            )}
            {generating ? "Generating..." : "Generate Document"}
          </button>
        </div>
      </div>

      <div className="grid gap-6 lg:grid-cols-3">
        <div className="rounded-2xl border border-brand-border bg-white p-4">
          <h4 className="mb-3 text-xs font-bold uppercase tracking-wider text-brand-muted">
            Generated Documents ({documents.length})
          </h4>
          {documents.length === 0 ? (
            <p className="text-sm text-brand-muted">No documents generated yet.</p>
          ) : (
            <div className="space-y-2">
              {documents.map((doc) => (
                <button
                  key={doc.id}
                  type="button"
                  onClick={() => setActiveDoc(doc)}
                  className={`flex w-full items-start gap-2.5 rounded-xl border p-3 text-left text-sm transition ${
                    activeDoc?.id === doc.id
                      ? "border-brand-primary bg-brand-primaryLight/40"
                      : "border-brand-border bg-brand-bg hover:bg-slate-100"
                  }`}
                >
                  <FileText className="mt-0.5 h-4 w-4 shrink-0 text-brand-primary" />
                  <div className="min-w-0">
                    <p className="truncate font-semibold text-brand-navy">{doc.title}</p>
                    <p className="text-xs text-brand-muted capitalize">
                      {doc.document_type.replace(/_/g, " ")}
                    </p>
                  </div>
                </button>
              ))}
            </div>
          )}
        </div>

        <div className="rounded-2xl border border-brand-border bg-white p-6 lg:col-span-2">
          {!activeDoc ? (
            <p className="text-sm text-brand-muted">
              Select or generate a document to preview and download it as PDF, DOCX, or Markdown.
            </p>
          ) : (
            <div>
              <div className="flex flex-wrap items-center justify-between gap-3 border-b border-brand-border pb-4">
                <div>
                  <h4 className="text-lg font-bold text-brand-navy">{activeDoc.title}</h4>
                  <p className="text-xs text-brand-muted capitalize">
                    {activeDoc.document_type.replace(/_/g, " ")}
                  </p>
                </div>
                <div className="flex flex-wrap gap-2">
                  {(["pdf", "docx", "md"] as const).map((fmt) => (
                    <button
                      key={fmt}
                      type="button"
                      onClick={() => handleDownload(activeDoc, fmt)}
                      className="inline-flex items-center gap-1.5 rounded-xl border border-brand-border bg-brand-bg px-3 py-1.5 text-xs font-semibold uppercase text-brand-navy hover:border-brand-primary"
                    >
                      <Download className="h-3.5 w-3.5" />
                      {fmt}
                    </button>
                  ))}
                </div>
              </div>

              <div className="mt-5 space-y-5">
                {(activeDoc.structured_sections?.sections || []).length > 0 ? (
                  activeDoc.structured_sections.sections.map((sec) => (
                    <div key={sec.heading}>
                      <h5 className="text-sm font-bold text-brand-navy">{sec.heading}</h5>
                      <p className="mt-1.5 whitespace-pre-wrap text-sm leading-relaxed text-brand-text">
                        {sec.body}
                      </p>
                    </div>
                  ))
                ) : (
                  <pre className="whitespace-pre-wrap text-sm leading-relaxed text-brand-text">
                    {activeDoc.content_markdown}
                  </pre>
                )}
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
