import React from "react";
import { Inbox } from "lucide-react";

export const EmptyState: React.FC<{
  title: string;
  description: string;
  action?: React.ReactNode;
}> = ({ title, description, action }) => (
  <div className="flex flex-col items-center justify-center rounded-2xl border border-dashed border-brand-border bg-white px-6 py-12 text-center">
    <div className="mb-3 flex h-12 w-12 items-center justify-center rounded-xl bg-brand-paleBlue text-brand-primary">
      <Inbox className="h-6 w-6" />
    </div>
    <h3 className="text-base font-semibold text-brand-navy">{title}</h3>
    <p className="mt-1 max-w-md text-sm text-brand-muted">{description}</p>
    {action && <div className="mt-5">{action}</div>}
  </div>
);
