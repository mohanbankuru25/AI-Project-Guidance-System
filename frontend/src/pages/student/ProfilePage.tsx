import React, { useEffect, useState } from "react";
import { Loader2, Save } from "lucide-react";
import { AlertBanner } from "../../components/AlertBanner";
import { LoadingSpinner } from "../../components/LoadingSpinner";
import { DashboardLayout } from "../../layouts/DashboardLayout";
import { apiClient, extractApiError } from "../../services/api";
import { useAuth } from "../../contexts/AuthContext";
import type { Profile } from "../../types";

function splitCsv(value: string): string[] {
  return value
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean);
}

export const ProfilePage: React.FC = () => {
  const { refreshUser } = useAuth();
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  const [fullName, setFullName] = useState("");
  const [email, setEmail] = useState("");
  const [role, setRole] = useState("student");
  const [collegeName, setCollegeName] = useState("");
  const [department, setDepartment] = useState("");
  const [degree, setDegree] = useState("");
  const [yearOfStudy, setYearOfStudy] = useState("Final Year");
  const [previousExperience, setPreviousExperience] = useState("");
  const [preferredDomain, setPreferredDomain] = useState("Artificial Intelligence");
  const [bio, setBio] = useState("");
  const [technicalSkills, setTechnicalSkills] = useState("");
  const [programmingLanguages, setProgrammingLanguages] = useState("");
  const [areasOfInterest, setAreasOfInterest] = useState("");
  const [toolsAndFrameworks, setToolsAndFrameworks] = useState("");
  const [experienceLevel, setExperienceLevel] = useState<"beginner" | "intermediate" | "advanced">("beginner");

  useEffect(() => {
    let active = true;
    apiClient
      .get<Profile>("/api/profiles/me")
      .then(({ data }) => {
        if (!active) return;
        setFullName(data.full_name || "");
        setEmail(data.email || "");
        setRole(data.role || "student");
        setCollegeName(data.college_name || "");
        setDepartment(data.department || "");
        setDegree(data.degree || "");
        setYearOfStudy(data.year_of_study || "Final Year");
        setPreviousExperience(data.previous_project_experience || "");
        setPreferredDomain(data.preferred_project_domain || "Artificial Intelligence");
        setBio(data.bio || "");
        setTechnicalSkills((data.technical_skills || []).join(", "));
        setProgrammingLanguages((data.programming_languages || []).join(", "));
        setAreasOfInterest((data.areas_of_interest || []).join(", "));
        setToolsAndFrameworks((data.tools_and_frameworks || []).join(", "));
        setExperienceLevel(data.experience_level || "beginner");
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
    setSaving(true);
    try {
      await apiClient.put("/api/profiles/me", {
        full_name: fullName,
        college_name: collegeName,
        department,
        degree,
        year_of_study: yearOfStudy,
        previous_project_experience: previousExperience,
        preferred_project_domain: preferredDomain,
        bio,
        technical_skills: splitCsv(technicalSkills),
        programming_languages: splitCsv(programmingLanguages),
        areas_of_interest: splitCsv(areasOfInterest),
        tools_and_frameworks: splitCsv(toolsAndFrameworks),
        experience_level: experienceLevel,
      });
      await refreshUser();
      setSuccess("Profile and skills saved to Supabase.");
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setSaving(false);
    }
  };

  return (
    <DashboardLayout title="Academic Profile & Skills">
      {loading ? (
        <LoadingSpinner label="Loading profile..." />
      ) : (
        <form onSubmit={handleSubmit} className="space-y-6">
          {error && <AlertBanner variant="error" message={error} />}
          {success && <AlertBanner variant="success" message={success} />}

          <div className="rounded-2xl border border-brand-border bg-white p-6">
            <h2 className="text-base font-bold text-brand-navy">Personal & Academic Details</h2>
            <p className="mt-1 text-xs text-brand-muted">
              Used to personalize project feasibility, technology recommendations, and mentoring.
            </p>

            <div className="mt-5 grid gap-4 sm:grid-cols-2">
              <div>
                <label className="mb-1.5 block text-xs font-semibold text-brand-navy">Full Name</label>
                <input
                  type="text"
                  value={fullName}
                  onChange={(e) => setFullName(e.target.value)}
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  required
                />
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold text-brand-navy">Email</label>
                <input
                  type="email"
                  value={email}
                  disabled
                  className="w-full rounded-xl border border-brand-border bg-slate-100 px-3.5 py-2.5 text-sm text-brand-muted"
                />
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold text-brand-navy">College Name</label>
                <input
                  type="text"
                  value={collegeName}
                  onChange={(e) => setCollegeName(e.target.value)}
                  placeholder="e.g., National Institute of Technology"
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  required
                />
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold text-brand-navy">Department</label>
                <input
                  type="text"
                  value={department}
                  onChange={(e) => setDepartment(e.target.value)}
                  placeholder="e.g., Computer Science & Engineering"
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  required
                />
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                  {role === "faculty" ? "Academic Title / Qualification" : "Degree"}
                </label>
                <input
                  type="text"
                  value={degree}
                  onChange={(e) => setDegree(e.target.value)}
                  placeholder={role === "faculty" ? "e.g., Ph.D., Associate Professor" : "e.g., B.Tech / MCA"}
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  required
                />
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                  {role === "faculty" ? "Years of Teaching Experience" : "Year of Study"}
                </label>
                <input
                  type="text"
                  value={yearOfStudy}
                  onChange={(e) => setYearOfStudy(e.target.value)}
                  placeholder={role === "faculty" ? "e.g., 8 years" : "e.g., 4th Year / Semester 7"}
                  className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  required
                />
              </div>
            </div>
          </div>

          {role === "student" && (
            <div className="rounded-2xl border border-brand-border bg-white p-6">
              <h2 className="text-base font-bold text-brand-navy">Technical Skills & Experience</h2>
              <p className="mt-1 text-xs text-brand-muted">
                Enter comma-separated values so AI agents can tailor stack and timeline recommendations.
              </p>

              <div className="mt-5 grid gap-4 sm:grid-cols-2">
                <div>
                  <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                    Programming Languages
                  </label>
                  <input
                    type="text"
                    value={programmingLanguages}
                    onChange={(e) => setProgrammingLanguages(e.target.value)}
                    placeholder="Python, TypeScript, Java, SQL"
                    className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  />
                </div>

                <div>
                  <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                    Technical Skills
                  </label>
                  <input
                    type="text"
                    value={technicalSkills}
                    onChange={(e) => setTechnicalSkills(e.target.value)}
                    placeholder="REST APIs, Database Design, Machine Learning"
                    className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  />
                </div>

                <div>
                  <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                    Tools & Frameworks
                  </label>
                  <input
                    type="text"
                    value={toolsAndFrameworks}
                    onChange={(e) => setToolsAndFrameworks(e.target.value)}
                    placeholder="React, FastAPI, Git, PostgreSQL"
                    className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  />
                </div>

                <div>
                  <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                    Areas of Interest
                  </label>
                  <input
                    type="text"
                    value={areasOfInterest}
                    onChange={(e) => setAreasOfInterest(e.target.value)}
                    placeholder="Generative AI, Healthcare Tech, Web Systems"
                    className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  />
                </div>

                <div>
                  <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                    Preferred Project Domain
                  </label>
                  <input
                    type="text"
                    value={preferredDomain}
                    onChange={(e) => setPreferredDomain(e.target.value)}
                    className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  />
                </div>

                <div>
                  <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                    Self-Assessed Experience Level
                  </label>
                  <select
                    value={experienceLevel}
                    onChange={(e) =>
                      setExperienceLevel(e.target.value as "beginner" | "intermediate" | "advanced")
                    }
                    className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  >
                    <option value="beginner">Beginner</option>
                    <option value="intermediate">Intermediate</option>
                    <option value="advanced">Advanced</option>
                  </select>
                </div>

                <div className="sm:col-span-2">
                  <label className="mb-1.5 block text-xs font-semibold text-brand-navy">
                    Previous Project Experience
                  </label>
                  <textarea
                    rows={3}
                    value={previousExperience}
                    onChange={(e) => setPreviousExperience(e.target.value)}
                    placeholder="Summarize past academic, hackathon, or internship projects..."
                    className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
                  />
                </div>
              </div>
            </div>
          )}

          <div className="rounded-2xl border border-brand-border bg-white p-6">
            <label className="mb-1.5 block text-xs font-semibold text-brand-navy">Academic Bio</label>
            <textarea
              rows={2}
              value={bio}
              onChange={(e) => setBio(e.target.value)}
              placeholder="Short introduction..."
              className="w-full rounded-xl border border-brand-border bg-brand-bg px-3.5 py-2.5 text-sm outline-none focus:border-brand-primary"
            />
          </div>

          <div className="flex justify-end">
            <button
              type="submit"
              disabled={saving}
              className="inline-flex items-center gap-2 rounded-xl bg-brand-navy px-6 py-3 text-sm font-semibold text-white hover:bg-brand-primary disabled:opacity-60"
            >
              {saving ? <Loader2 className="h-4 w-4 animate-spin" /> : <Save className="h-4 w-4" />}
              {saving ? "Saving..." : "Save Profile"}
            </button>
          </div>
        </form>
      )}
    </DashboardLayout>
  );
};
