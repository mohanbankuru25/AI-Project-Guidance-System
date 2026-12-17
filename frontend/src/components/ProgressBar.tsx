import React from "react";

export const ProgressBar: React.FC<{
  percentage: number;
  label?: string;
  colorClass?: string;
}> = ({ percentage, label, colorClass = "bg-brand-primary" }) => {
  const clamped = Math.max(0, Math.min(100, Math.round(percentage)));
  return (
    <div className="w-full">
      {label !== undefined && (
        <div className="mb-1.5 flex items-center justify-between text-xs font-medium">
          <span className="text-brand-muted">{label}</span>
          <span className="font-semibold text-brand-navy">{clamped}%</span>
        </div>
      )}
      <div className="h-2.5 w-full overflow-hidden rounded-full bg-slate-100">
        <div
          className={`h-full rounded-full transition-all duration-300 ${colorClass}`}
          style={{ width: `${clamped}%` }}
        />
      </div>
    </div>
  );
};
