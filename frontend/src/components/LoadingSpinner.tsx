import React from "react";
import { Loader2 } from "lucide-react";

export const LoadingSpinner: React.FC<{ label?: string; fullScreen?: boolean }> = ({
  label = "Loading...",
  fullScreen = false,
}) => {
  const inner = (
    <div className="flex flex-col items-center justify-center gap-3 py-10 text-brand-muted">
      <Loader2 className="h-7 w-7 animate-spin text-brand-primary" />
      <p className="text-sm font-medium">{label}</p>
    </div>
  );

  if (fullScreen) {
    return <div className="flex min-h-screen items-center justify-center bg-brand-bg">{inner}</div>;
  }
  return inner;
};
