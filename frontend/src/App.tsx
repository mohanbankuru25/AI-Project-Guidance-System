import React from "react";
import { BrowserRouter, Navigate, Route, Routes } from "react-router-dom";
import { ProtectedRoute } from "./components/ProtectedRoute";
import { AuthProvider } from "./contexts/AuthContext";
import { LandingPage } from "./pages/LandingPage";
import { AdminDashboard } from "./pages/admin/AdminDashboard";
import { LoginPage } from "./pages/auth/LoginPage";
import { RegisterPage } from "./pages/auth/RegisterPage";
import { FacultyDashboard } from "./pages/faculty/FacultyDashboard";
import { FacultyProjectDetailPage } from "./pages/faculty/FacultyProjectDetailPage";
import { DocumentsPage } from "./pages/student/DocumentsPage";
import { MentorChatPage } from "./pages/student/MentorChatPage";
import { ProfilePage } from "./pages/student/ProfilePage";
import { ProjectSubmitPage } from "./pages/student/ProjectSubmitPage";
import { ProjectWorkspacePage } from "./pages/student/ProjectWorkspacePage";
import { SkillAssessmentPage } from "./pages/student/SkillAssessmentPage";
import { StudentDashboard } from "./pages/student/StudentDashboard";

export const App: React.FC = () => {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Routes>
          <Route path="/" element={<LandingPage />} />
          <Route path="/login" element={<LoginPage />} />
          <Route path="/register" element={<RegisterPage />} />

          {/* Student routes */}
          <Route
            path="/student"
            element={
              <ProtectedRoute allowedRoles={["student"]}>
                <StudentDashboard />
              </ProtectedRoute>
            }
          />
          <Route
            path="/student/profile"
            element={
              <ProtectedRoute allowedRoles={["student"]}>
                <ProfilePage />
              </ProtectedRoute>
            }
          />
          <Route
            path="/student/assessment"
            element={
              <ProtectedRoute allowedRoles={["student"]}>
                <SkillAssessmentPage />
              </ProtectedRoute>
            }
          />
          <Route
            path="/student/submit-project"
            element={
              <ProtectedRoute allowedRoles={["student"]}>
                <ProjectSubmitPage />
              </ProtectedRoute>
            }
          />
          <Route
            path="/student/projects/:projectId"
            element={
              <ProtectedRoute allowedRoles={["student"]}>
                <ProjectWorkspacePage />
              </ProtectedRoute>
            }
          />
          <Route
            path="/student/mentor"
            element={
              <ProtectedRoute allowedRoles={["student"]}>
                <MentorChatPage />
              </ProtectedRoute>
            }
          />
          <Route
            path="/student/documents"
            element={
              <ProtectedRoute allowedRoles={["student"]}>
                <DocumentsPage />
              </ProtectedRoute>
            }
          />

          {/* Faculty routes */}
          <Route
            path="/faculty"
            element={
              <ProtectedRoute allowedRoles={["faculty", "admin"]}>
                <FacultyDashboard />
              </ProtectedRoute>
            }
          />
          <Route
            path="/faculty/projects/:projectId"
            element={
              <ProtectedRoute allowedRoles={["faculty", "admin"]}>
                <FacultyProjectDetailPage />
              </ProtectedRoute>
            }
          />
          <Route
            path="/faculty/profile"
            element={
              <ProtectedRoute allowedRoles={["faculty", "admin"]}>
                <ProfilePage />
              </ProtectedRoute>
            }
          />

          {/* Admin routes */}
          <Route
            path="/admin"
            element={
              <ProtectedRoute allowedRoles={["admin"]}>
                <AdminDashboard />
              </ProtectedRoute>
            }
          />
          <Route
            path="/admin/profile"
            element={
              <ProtectedRoute allowedRoles={["admin"]}>
                <ProfilePage />
              </ProtectedRoute>
            }
          />

          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
};

export default App;
