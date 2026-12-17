import React, { useCallback, useEffect, useState } from "react";
import { Loader2, ShieldCheck, Trash2, UserPlus } from "lucide-react";
import { AlertBanner } from "../../components/AlertBanner";
import { LoadingSpinner } from "../../components/LoadingSpinner";
import { StatusBadge } from "../../components/StatusBadge";
import { DashboardLayout } from "../../layouts/DashboardLayout";
import { apiClient, extractApiError } from "../../services/api";
import type { Profile, Project } from "../../types";

interface AdminOverviewResponse {
  users: Profile[];
  projects: Array<Project & { student_name: string; student_email: string }>;
  assignments: Array<{
    id: string;
    faculty_id: string;
    student_id: string;
    project_id: string;
    faculty_name: string;
    student_name: string;
    status: string;
  }>;
}

export const AdminDashboard: React.FC = () => {
  const [data, setData] = useState<AdminOverviewResponse | null>(null);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState<string | null>(null);
  const [selectedFaculty, setSelectedFaculty] = useState("");
  const [selectedProject, setSelectedProject] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  const loadOverview = useCallback(async () => {
    try {
      const { data: res } = await apiClient.get<AdminOverviewResponse>("/api/admin/overview");
      setData(res);
      const facultyList = (res.users || []).filter((u) => u.role === "faculty" || u.role === "admin");
      if (facultyList.length > 0 && !selectedFaculty) setSelectedFaculty(facultyList[0].id);
      if ((res.projects || []).length > 0 && !selectedProject) setSelectedProject(res.projects[0].id);
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setLoading(false);
    }
  }, [selectedFaculty, selectedProject]);

  useEffect(() => {
    loadOverview();
  }, [loadOverview]);

  const handleRoleChange = async (userId: string, role: "student" | "faculty" | "admin") => {
    setError(null);
    setNotice(null);
    setBusy(`role-${userId}`);
    try {
      await apiClient.patch(`/api/admin/users/${userId}/role`, { role });
      await loadOverview();
      setNotice("User role updated.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusy(null);
    }
  };

  const handleAssign = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedFaculty || !selectedProject) return;
    setError(null);
    setNotice(null);
    setBusy("assign");
    try {
      await apiClient.post("/api/admin/assignments", {
        faculty_id: selectedFaculty,
        project_id: selectedProject,
      });
      await loadOverview();
      setNotice("Faculty supervisor assigned to project.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusy(null);
    }
  };

  const handleRemoveAssignment = async (assignmentId: string) => {
    setError(null);
    setNotice(null);
    setBusy(`del-${assignmentId}`);
    try {
      await apiClient.delete(`/api/admin/assignments/${assignmentId}`);
      await loadOverview();
      setNotice("Assignment removed.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusy(null);
    }
  };

  if (loading) {
    return (
      <DashboardLayout title="Admin Governance">
        <LoadingSpinner label="Loading platform users and assignments..." />
      </DashboardLayout>
    );
  }

  const users = data?.users || [];
  const projects = data?.projects || [];
  const assignments = data?.assignments || [];
  const facultyUsers = users.filter((u) => u.role === "faculty" || u.role === "admin");

  return (
    <DashboardLayout title="Admin Governance">
      <div className="space-y-6">
        {error && <AlertBanner variant="error" message={error} />}
        {notice && <AlertBanner variant="success" message={notice} />}

        <div className="rounded-2xl border border-brand-border bg-gradient-to-r from-brand-paleBlue to-indigo-50 p-6">
          <div className="flex items-center gap-2 text-brand-primary">
            <ShieldCheck className="h-5 w-5" />
            <span className="text-xs font-bold uppercase tracking-wider">Administrator Controls</span>
          </div>
          <h2 className="mt-1 text-xl font-bold text-brand-navy">
            Role Provisioning &amp; Faculty Assignment Management
          </h2>
          <p className="mt-1 text-sm text-brand-muted">
            All new registrations default to Student. Promote verified faculty accounts and assign them to student projects here.
          </p>
        </div>

        {/* Assign Faculty Form */}
        <form
          onSubmit={handleAssign}
          className="rounded-2xl border border-brand-border bg-white p-6 space-y-4"
        >
          <h3 className="text-base font-bold text-brand-navy">Assign Faculty Supervisor to Project</h3>
          <div className="grid gap-3 md:grid-cols-3">
            <select
              value={selectedFaculty}
              onChange={(e) => setSelectedFaculty(e.target.value)}
              className="rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm"
            >
              {facultyUsers.map((f) => (
                <option key={f.id} value={f.id}>
                  {f.full_name} ({f.role})
                </option>
              ))}
            </select>

            <select
              value={selectedProject}
              onChange={(e) => setSelectedProject(e.target.value)}
              className="rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm"
            >
              {projects.map((p) => (
                <option key={p.id} value={p.id}>
                  {p.title} — {p.student_name}
                </option>
              ))}
            </select>

            <button
              type="submit"
              disabled={busy === "assign" || !selectedFaculty || !selectedProject}
              className="inline-flex items-center justify-center gap-2 rounded-xl bg-brand-navy px-4 py-2.5 text-sm font-semibold text-white hover:bg-brand-primary disabled:opacity-50"
            >
              {busy === "assign" ? <Loader2 className="h-4 w-4 animate-spin" /> : <UserPlus className="h-4 w-4" />}
              Assign Supervisor
            </button>
          </div>
        </form>

        {/* Active Assignments */}
        <div className="rounded-2xl border border-brand-border bg-white p-6">
          <h3 className="mb-4 text-base font-bold text-brand-navy">
            Active Faculty Assignments ({assignments.length})
          </h3>
          <div className="space-y-2">
            {assignments.map((a) => {
              const proj = projects.find((p) => p.id === a.project_id);
              return (
                <div
                  key={a.id}
                  className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-brand-border bg-brand-bg px-4 py-3 text-sm"
                >
                  <div>
                    <p className="font-semibold text-brand-navy">{proj?.title || a.project_id}</p>
                    <p className="text-xs text-brand-muted">
                      Faculty: <span className="font-semibold">{a.faculty_name}</span> · Student:{" "}
                      <span className="font-semibold">{a.student_name}</span>
                    </p>
                  </div>
                  <button
                    type="button"
                    disabled={busy === `del-${a.id}`}
                    onClick={() => handleRemoveAssignment(a.id)}
                    className="inline-flex items-center gap-1 rounded-lg border border-red-200 bg-red-50 px-3 py-1.5 text-xs font-semibold text-red-700 hover:bg-red-100"
                  >
                    <Trash2 className="h-3.5 w-3.5" />
                    Remove
                  </button>
                </div>
              );
            })}
          </div>
        </div>

        {/* Users Role Table */}
        <div className="overflow-hidden rounded-2xl border border-brand-border bg-white">
          <div className="border-b border-brand-border px-6 py-4">
            <h3 className="text-base font-bold text-brand-navy">User Accounts ({users.length})</h3>
          </div>
          <div className="overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead className="border-b border-brand-border bg-slate-50 text-xs font-bold uppercase text-brand-muted">
                <tr>
                  <th className="px-5 py-3">Name</th>
                  <th className="px-5 py-3">Email</th>
                  <th className="px-5 py-3">Current Role</th>
                  <th className="px-5 py-3">Change Role</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-brand-border">
                {users.map((u) => (
                  <tr key={u.id}>
                    <td className="px-5 py-3 font-semibold text-brand-navy">{u.full_name}</td>
                    <td className="px-5 py-3 text-brand-muted">{u.email}</td>
                    <td className="px-5 py-3">
                      <StatusBadge value={u.role} />
                    </td>
                    <td className="px-5 py-3">
                      <select
                        value={u.role}
                        disabled={busy === `role-${u.id}`}
                        onChange={(e) =>
                          handleRoleChange(u.id, e.target.value as "student" | "faculty" | "admin")
                        }
                        className="rounded-lg border border-brand-border bg-brand-bg px-2.5 py-1.5 text-xs font-semibold"
                      >
                        <option value="student">Student</option>
                        <option value="faculty">Faculty</option>
                        <option value="admin">Admin</option>
                      </select>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </DashboardLayout>
  );
};
