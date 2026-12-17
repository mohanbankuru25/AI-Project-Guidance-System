import React, { useState } from "react";
import { NavLink, useNavigate } from "react-router-dom";
import {
  ClipboardCheck,
  FileText,
  FolderPlus,
  GraduationCap,
  LayoutDashboard,
  LogOut,
  Menu,
  MessageSquare,
  UserCheck,
  UserCircle,
  Users,
  X,
} from "lucide-react";
import { useAuth } from "../contexts/AuthContext";

interface NavItem {
  to: string;
  label: string;
  icon: React.FC<{ className?: string }>;
  end?: boolean;
}

const STUDENT_NAV: NavItem[] = [
  { to: "/student", label: "Dashboard", icon: LayoutDashboard, end: true },
  { to: "/student/profile", label: "My Profile", icon: UserCircle },
  { to: "/student/assessment", label: "Skill Assessment", icon: ClipboardCheck },
  { to: "/student/submit-project", label: "New Project", icon: FolderPlus },
  { to: "/student/mentor", label: "AI Mentor Chat", icon: MessageSquare },
  { to: "/student/documents", label: "Documents", icon: FileText },
];

const FACULTY_NAV: NavItem[] = [
  { to: "/faculty", label: "Faculty Overview", icon: LayoutDashboard, end: true },
  { to: "/faculty/profile", label: "My Profile", icon: UserCheck },
];

const ADMIN_NAV: NavItem[] = [
  { to: "/admin", label: "Admin Governance", icon: Users, end: true },
  { to: "/faculty", label: "Faculty View", icon: LayoutDashboard, end: true },
  { to: "/admin/profile", label: "My Profile", icon: UserCheck },
];

export const DashboardLayout: React.FC<{
  title: string;
  children: React.ReactNode;
}> = ({ title, children }) => {
  const { user, signOut } = useAuth();
  const navigate = useNavigate();
  const [drawerOpen, setDrawerOpen] = useState(false);

  const navItems =
    user?.role === "admin"
      ? ADMIN_NAV
      : user?.role === "faculty"
      ? FACULTY_NAV
      : STUDENT_NAV;

  const handleSignOut = async () => {
    await signOut();
    navigate("/login");
  };

  const sidebarContent = (
    <div className="flex h-full flex-col bg-white border-r border-brand-border">
      <div className="flex items-center gap-3 px-5 py-6">
        <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-gradient-to-br from-brand-primary to-brand-blue text-white">
          <GraduationCap className="h-6 w-6" />
        </div>
        <div>
          <p className="text-base font-bold text-brand-navy leading-tight">ProjectMentor AI</p>
          <p className="text-xs text-brand-muted capitalize">{user?.role || "student"} workspace</p>
        </div>
      </div>

      <div className="px-5 pb-2">
        <p className="text-[11px] font-bold uppercase tracking-wider text-brand-muted">
          Workspace
        </p>
      </div>

      <nav className="flex-1 space-y-1 px-3">
        {navItems.map((item) => {
          const Icon = item.icon;
          return (
            <NavLink
              key={item.to}
              to={item.to}
              end={item.end}
              onClick={() => setDrawerOpen(false)}
              className={({ isActive }) =>
                `flex items-center gap-3 rounded-xl px-3.5 py-2.5 text-sm transition-colors ${
                  isActive
                    ? "bg-brand-primaryLight font-semibold text-brand-primary"
                    : "text-brand-text hover:bg-slate-50"
                }`
              }
            >
              <Icon className="h-4 w-4 shrink-0" />
              <span>{item.label}</span>
            </NavLink>
          );
        })}
      </nav>

      <div className="border-t border-brand-border p-4">
        <div className="mb-3 rounded-xl bg-brand-paleBlue p-3">
          <p className="truncate text-sm font-semibold text-brand-navy">{user?.full_name}</p>
          <p className="truncate text-xs text-brand-muted">{user?.email}</p>
        </div>
        <button
          type="button"
          onClick={handleSignOut}
          className="flex w-full items-center justify-center gap-2 rounded-xl border border-brand-border bg-white px-3 py-2 text-sm font-medium text-brand-navy hover:bg-slate-50"
        >
          <LogOut className="h-4 w-4" />
          Sign Out
        </button>
      </div>
    </div>
  );

  return (
    <div className="flex min-h-screen bg-brand-bg">
      {/* Desktop sidebar */}
      <aside className="hidden w-64 shrink-0 lg:block">{sidebarContent}</aside>

      {/* Mobile drawer */}
      {drawerOpen && (
        <div className="fixed inset-0 z-50 flex lg:hidden">
          <div className="fixed inset-0 bg-slate-900/40" onClick={() => setDrawerOpen(false)} />
          <div className="relative z-10 w-64 max-w-[80vw]">
            <button
              type="button"
              onClick={() => setDrawerOpen(false)}
              className="absolute right-3 top-4 rounded-lg p-1.5 text-brand-muted hover:bg-slate-100"
              aria-label="Close menu"
            >
              <X className="h-5 w-5" />
            </button>
            {sidebarContent}
          </div>
        </div>
      )}

      {/* Main area */}
      <div className="flex min-w-0 flex-1 flex-col">
        <header className="flex h-16 items-center justify-between border-b border-brand-border bg-white px-4 sm:px-6">
          <div className="flex items-center gap-3">
            <button
              type="button"
              onClick={() => setDrawerOpen(true)}
              className="rounded-lg p-2 text-brand-navy hover:bg-slate-100 lg:hidden"
              aria-label="Open menu"
            >
              <Menu className="h-5 w-5" />
            </button>
            <h1 className="text-lg font-bold text-brand-navy sm:text-xl">{title}</h1>
          </div>
          <div className="flex items-center gap-3">
            <span className="hidden rounded-full bg-brand-paleBlue px-3 py-1 text-xs font-semibold text-brand-primary sm:inline-block capitalize">
              {user?.role}
            </span>
          </div>
        </header>

        <main className="mx-auto w-full max-w-7xl flex-1 p-4 sm:p-6">{children}</main>
      </div>
    </div>
  );
};
