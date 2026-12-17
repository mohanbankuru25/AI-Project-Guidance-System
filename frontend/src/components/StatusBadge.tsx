import React from "react";

const TONE_MAP: Record<string, string> = {
  completed: "bg-emerald-100 text-emerald-800 border-emerald-200",
  approved: "bg-emerald-100 text-emerald-800 border-emerald-200",
  on_track: "bg-emerald-100 text-emerald-800 border-emerald-200",
  "on track": "bg-emerald-100 text-emerald-800 border-emerald-200",
  low: "bg-emerald-100 text-emerald-800 border-emerald-200",
  resolved: "bg-emerald-100 text-emerald-800 border-emerald-200",
  in_progress: "bg-blue-100 text-blue-800 border-blue-200",
  planned: "bg-indigo-100 text-indigo-800 border-indigo-200",
  submitted: "bg-slate-100 text-slate-700 border-slate-200",
  pending: "bg-slate-100 text-slate-700 border-slate-200",
  medium: "bg-amber-100 text-amber-800 border-amber-200",
  mitigating: "bg-amber-100 text-amber-800 border-amber-200",
  "needs attention": "bg-amber-100 text-amber-800 border-amber-200",
  changes_requested: "bg-amber-100 text-amber-800 border-amber-200",
  delayed: "bg-red-100 text-red-800 border-red-200",
  high: "bg-red-100 text-red-800 border-red-200",
  critical: "bg-red-200 text-red-900 border-red-300",
  "at risk": "bg-red-100 text-red-800 border-red-200",
  open: "bg-red-100 text-red-800 border-red-200",
};

export const StatusBadge: React.FC<{ value: string }> = ({ value }) => {
  const key = (value || "pending").toLowerCase();
  const classes = TONE_MAP[key] || "bg-slate-100 text-slate-700 border-slate-200";
  const label = value.replace(/_/g, " ").replace(/\b\w/g, (c) => c.toUpperCase());

  return (
    <span className={`inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-semibold ${classes}`}>
      {label}
    </span>
  );
};
