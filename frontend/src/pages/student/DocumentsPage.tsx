import React, { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { AlertBanner } from "../../components/AlertBanner";
import { EmptyState } from "../../components/EmptyState";
import { LoadingSpinner } from "../../components/LoadingSpinner";
import { DashboardLayout } from "../../layouts/DashboardLayout";
import { apiClient, extractApiError } from "../../services/api";
import type { Project } from "../../types";
import { DocumentsPanel } from "./DocumentsPanel";

export const DocumentsPage: React.FC = () => {
  const [projects, setProjects] = useState<Project[]>([]);
  const [selectedId, setSelectedId] = useState<string>("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    apiClient
      .get<{ projects: Project[] }>("/api/projects")
      .then(({ data }) => {
        const list = data.projects || [];
        setProjects(list);
        if (list.length > 0) setSelectedId(list[0].id);
      })
      .catch((err) => setError(extractApiError(err)))
      .finally(() => setLoading(false));
  }, []);

  return (
    <DashboardLayout title="Project Documents & Reports">
      {loading ? (
        <LoadingSpinner label="Loading your projects..." />
      ) : error ? (
        <AlertBanner variant="error" message={error} />
      ) : projects.length === 0 ? (
        <EmptyState
          title="No projects available"
          description="Create a project first to generate synopsis, methodology, and progress reports."
          action={
            <Link
              to="/student/submit-project"
              className="rounded-xl bg-brand-navy px-4 py-2.5 text-sm font-semibold text-white"
            >
              Submit Project
            </Link>
          }
        />
      ) : (
        <div className="space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-brand-border bg-white p-4">
            <label className="text-sm font-semibold text-brand-navy">Select Project:</label>
            <select
              value={selectedId}
              onChange={(e) => setSelectedId(e.target.value)}
              className="min-w-[260px] rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2 text-sm font-medium"
            >
              {projects.map((p) => (
                <option key={p.id} value={p.id}>
                  {p.title}
                </option>
              ))}
            </select>
          </div>
          {selectedId && <DocumentsPanel projectId={selectedId} />}
        </div>
      )}
    </DashboardLayout>
  );
};
