import React from "react";
import { AlertCircle, CheckCircle2, Info } from "lucide-react";

interface AlertBannerProps {
  variant?: "error" | "success" | "info" | "warning";
  title?: string;
  message: string;
}

const STYLES: Record<string, string> = {
  error: "border-red-200 bg-red-50 text-red-800",
  success: "border-emerald-200 bg-emerald-50 text-emerald-800",
  info: "border-blue-200 bg-blue-50 text-brand-navy",
  warning: "border-amber-200 bg-amber-50 text-amber-900",
};

export const AlertBanner: React.FC<AlertBannerProps> = ({
  variant = "info",
  title,
  message,
}) => {
  const Icon = variant === "success" ? CheckCircle2 : variant === "info" ? Info : AlertCircle;
  return (
    <div className={`flex items-start gap-3 rounded-xl border px-4 py-3 text-sm ${STYLES[variant]}`}>
      <Icon className="mt-0.5 h-4 w-4 shrink-0" />
      <div>
        {title && <p className="font-semibold">{title}</p>}
        <p className="leading-relaxed">{message}</p>
      </div>
    </div>
  );
};
