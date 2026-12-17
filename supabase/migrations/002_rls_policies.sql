-- AI Project Guidance System - Row Level Security (RLS) Policies & Storage Setup
-- All policies use DROP POLICY IF EXISTS so sequential or repeated application is safe.

-- Helper functions with SECURITY DEFINER to prevent recursive RLS checks
CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
    SELECT role FROM public.profiles WHERE id = auth.uid();
$$;

CREATE OR REPLACE FUNCTION public.is_faculty()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
    SELECT EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND role IN ('faculty', 'admin')
    );
$$;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
    SELECT EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND role = 'admin'
    );
$$;

CREATE OR REPLACE FUNCTION public.is_assigned_faculty(p_project_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.faculty_assignments fa
        WHERE fa.project_id = p_project_id
          AND fa.faculty_id = auth.uid()
          AND fa.status IN ('active', 'completed')
    );
$$;

CREATE OR REPLACE FUNCTION public.is_assigned_student(p_student_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.faculty_assignments fa
        WHERE fa.student_id = p_student_id
          AND fa.faculty_id = auth.uid()
          AND fa.status IN ('active', 'completed')
    );
$$;

CREATE OR REPLACE FUNCTION public.is_project_owner(p_project_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.projects p
        WHERE p.id = p_project_id
          AND p.student_id = auth.uid()
    );
$$;

-- Prevent non-admin users from altering role through direct Supabase client updates
CREATE OR REPLACE FUNCTION public.prevent_role_escalation()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
BEGIN
    IF NEW.role IS DISTINCT FROM OLD.role AND auth.uid() IS NOT NULL THEN
        IF NOT public.is_admin() THEN
            RAISE EXCEPTION 'Changing user role is not permitted.';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_prevent_role_escalation ON public.profiles;
CREATE TRIGGER trg_prevent_role_escalation
    BEFORE UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION public.prevent_role_escalation();

-- Prevent direct student updates to protected workflow/computed fields on projects
CREATE OR REPLACE FUNCTION public.protect_project_sensitive_fields()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
BEGIN
    IF auth.uid() IS NOT NULL AND NOT public.is_admin() THEN
        IF NEW.id IS DISTINCT FROM OLD.id
           OR NEW.student_id IS DISTINCT FROM OLD.student_id
           OR NEW.created_at IS DISTINCT FROM OLD.created_at
           OR NEW.status IS DISTINCT FROM OLD.status
           OR NEW.progress_percentage IS DISTINCT FROM OLD.progress_percentage
           OR NEW.risk_level IS DISTINCT FROM OLD.risk_level
           OR NEW.plan_approval_status IS DISTINCT FROM OLD.plan_approval_status
        THEN
            RAISE EXCEPTION 'Direct modification of protected project status, progress, risk, approval, or ownership fields is not permitted.';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_protect_project_sensitive_fields ON public.projects;
CREATE TRIGGER trg_protect_project_sensitive_fields
    BEFORE UPDATE ON public.projects
    FOR EACH ROW EXECUTE FUNCTION public.protect_project_sensitive_fields();

-- Enable RLS on all 17 tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_skills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.skill_assessments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_blueprints ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_scope ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.technology_recommendations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_milestones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_risks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.weekly_checkins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentor_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentor_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.faculty_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.faculty_reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_progress_history ENABLE ROW LEVEL SECURITY;

-- 1. profiles
DROP POLICY IF EXISTS "profiles_select_own_or_assigned_faculty" ON public.profiles;
DROP POLICY IF EXISTS "profiles_select_own_or_assigned_faculty_or_admin" ON public.profiles;
CREATE POLICY "profiles_select_own_or_assigned_faculty_or_admin"
    ON public.profiles FOR SELECT
    USING (
        id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_student(id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "profiles_insert_own" ON public.profiles;
CREATE POLICY "profiles_insert_own"
    ON public.profiles FOR INSERT
    WITH CHECK (id = auth.uid() AND role = 'student');

DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
CREATE POLICY "profiles_update_own"
    ON public.profiles FOR UPDATE
    USING (id = auth.uid())
    WITH CHECK (id = auth.uid() AND role = public.current_user_role());

DROP POLICY IF EXISTS "profiles_admin_update" ON public.profiles;
CREATE POLICY "profiles_admin_update"
    ON public.profiles FOR UPDATE
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- 2. student_skills (students manage their own skills; assigned faculty & admin can view)
DROP POLICY IF EXISTS "student_skills_select_own_or_assigned_faculty" ON public.student_skills;
DROP POLICY IF EXISTS "student_skills_select_own_or_assigned_faculty_or_admin" ON public.student_skills;
CREATE POLICY "student_skills_select_own_or_assigned_faculty_or_admin"
    ON public.student_skills FOR SELECT
    USING (
        user_id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_student(user_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "student_skills_insert_own" ON public.student_skills;
CREATE POLICY "student_skills_insert_own"
    ON public.student_skills FOR INSERT
    WITH CHECK (user_id = auth.uid() AND public.current_user_role() = 'student');

DROP POLICY IF EXISTS "student_skills_update_own" ON public.student_skills;
CREATE POLICY "student_skills_update_own"
    ON public.student_skills FOR UPDATE
    USING (user_id = auth.uid() AND public.current_user_role() = 'student')
    WITH CHECK (user_id = auth.uid() AND public.current_user_role() = 'student');

-- 3. skill_assessments (AI-evaluated records: SELECT for owner/assigned faculty/admin; backend inserts via service_role)
DROP POLICY IF EXISTS "skill_assessments_select_own_or_assigned_faculty" ON public.skill_assessments;
DROP POLICY IF EXISTS "skill_assessments_select_own_or_assigned_faculty_or_admin" ON public.skill_assessments;
CREATE POLICY "skill_assessments_select_own_or_assigned_faculty_or_admin"
    ON public.skill_assessments FOR SELECT
    USING (
        user_id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_student(user_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "skill_assessments_insert_own" ON public.skill_assessments;

-- 4. projects
DROP POLICY IF EXISTS "projects_select_own_or_assigned_faculty" ON public.projects;
DROP POLICY IF EXISTS "projects_select_own_or_assigned_faculty_or_admin" ON public.projects;
CREATE POLICY "projects_select_own_or_assigned_faculty_or_admin"
    ON public.projects FOR SELECT
    USING (
        student_id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_faculty(id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "projects_insert_own" ON public.projects;
CREATE POLICY "projects_insert_own"
    ON public.projects FOR INSERT
    WITH CHECK (
        student_id = auth.uid()
        AND public.current_user_role() = 'student'
        AND status IN ('draft', 'submitted')
        AND progress_percentage = 0
        AND risk_level = 'low'
        AND plan_approval_status = 'pending'
    );

DROP POLICY IF EXISTS "projects_update_own" ON public.projects;
CREATE POLICY "projects_update_own"
    ON public.projects FOR UPDATE
    USING (student_id = auth.uid())
    WITH CHECK (student_id = auth.uid());

DROP POLICY IF EXISTS "projects_admin_update" ON public.projects;
CREATE POLICY "projects_admin_update"
    ON public.projects FOR UPDATE
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "projects_delete_own" ON public.projects;
CREATE POLICY "projects_delete_own"
    ON public.projects FOR DELETE
    USING (student_id = auth.uid());

-- 5. project_blueprints (AI-generated: SELECT only via RLS; backend service_role writes)
DROP POLICY IF EXISTS "project_blueprints_select_owner_or_assigned_faculty" ON public.project_blueprints;
DROP POLICY IF EXISTS "project_blueprints_select_owner_or_assigned_faculty_or_admin" ON public.project_blueprints;
CREATE POLICY "project_blueprints_select_owner_or_assigned_faculty_or_admin"
    ON public.project_blueprints FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_blueprints_modify_owner" ON public.project_blueprints;

-- 6. project_scope (AI-generated: SELECT only via RLS; backend service_role writes)
DROP POLICY IF EXISTS "project_scope_select_owner_or_assigned_faculty" ON public.project_scope;
DROP POLICY IF EXISTS "project_scope_select_owner_or_assigned_faculty_or_admin" ON public.project_scope;
CREATE POLICY "project_scope_select_owner_or_assigned_faculty_or_admin"
    ON public.project_scope FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_scope_modify_owner" ON public.project_scope;

-- 7. technology_recommendations (AI-generated: SELECT only via RLS; backend service_role writes)
DROP POLICY IF EXISTS "tech_recommendations_select_owner_or_assigned_faculty" ON public.technology_recommendations;
DROP POLICY IF EXISTS "tech_recommendations_select_owner_or_assigned_faculty_or_admin" ON public.technology_recommendations;
CREATE POLICY "tech_recommendations_select_owner_or_assigned_faculty_or_admin"
    ON public.technology_recommendations FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "tech_recommendations_modify_owner" ON public.technology_recommendations;

-- 8. project_milestones (owners can manage custom milestones; assigned faculty & admin can read)
DROP POLICY IF EXISTS "project_milestones_select_owner_or_assigned_faculty" ON public.project_milestones;
DROP POLICY IF EXISTS "project_milestones_select_owner_or_assigned_faculty_or_admin" ON public.project_milestones;
CREATE POLICY "project_milestones_select_owner_or_assigned_faculty_or_admin"
    ON public.project_milestones FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_milestones_modify_owner" ON public.project_milestones;
CREATE POLICY "project_milestones_modify_owner"
    ON public.project_milestones FOR ALL
    USING (public.is_project_owner(project_id))
    WITH CHECK (public.is_project_owner(project_id));

-- 9. project_tasks (owners can manage tasks; assigned faculty & admin can read)
DROP POLICY IF EXISTS "project_tasks_select_owner_or_assigned_faculty" ON public.project_tasks;
DROP POLICY IF EXISTS "project_tasks_select_owner_or_assigned_faculty_or_admin" ON public.project_tasks;
CREATE POLICY "project_tasks_select_owner_or_assigned_faculty_or_admin"
    ON public.project_tasks FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_tasks_modify_owner" ON public.project_tasks;
CREATE POLICY "project_tasks_modify_owner"
    ON public.project_tasks FOR ALL
    USING (public.is_project_owner(project_id))
    WITH CHECK (public.is_project_owner(project_id));

-- 10. project_risks (AI-assessed: SELECT only via RLS; backend service_role writes/updates)
DROP POLICY IF EXISTS "project_risks_select_owner_or_assigned_faculty" ON public.project_risks;
DROP POLICY IF EXISTS "project_risks_select_owner_or_assigned_faculty_or_admin" ON public.project_risks;
CREATE POLICY "project_risks_select_owner_or_assigned_faculty_or_admin"
    ON public.project_risks FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_risks_modify_owner" ON public.project_risks;

-- 11. weekly_checkins (students cannot forge ai_feedback or adjustment approval directly)
DROP POLICY IF EXISTS "weekly_checkins_select_owner_or_assigned_faculty" ON public.weekly_checkins;
DROP POLICY IF EXISTS "weekly_checkins_select_owner_or_assigned_faculty_or_admin" ON public.weekly_checkins;
CREATE POLICY "weekly_checkins_select_owner_or_assigned_faculty_or_admin"
    ON public.weekly_checkins FOR SELECT
    USING (
        student_id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "weekly_checkins_insert_owner" ON public.weekly_checkins;
CREATE POLICY "weekly_checkins_insert_owner"
    ON public.weekly_checkins FOR INSERT
    WITH CHECK (
        student_id = auth.uid()
        AND public.is_project_owner(project_id)
        AND ai_feedback = '{}'::jsonb
        AND pending_plan_adjustment IS NULL
        AND adjustment_status = 'none'
    );

DROP POLICY IF EXISTS "weekly_checkins_update_owner" ON public.weekly_checkins;

-- 12. mentor_conversations (strictly private to owning student; never readable by other students, faculty, or admins)
DROP POLICY IF EXISTS "mentor_conversations_owner_only" ON public.mentor_conversations;
CREATE POLICY "mentor_conversations_owner_only"
    ON public.mentor_conversations FOR ALL
    USING (student_id = auth.uid() AND public.is_project_owner(project_id))
    WITH CHECK (student_id = auth.uid() AND public.is_project_owner(project_id));

-- 13. mentor_messages (strictly private to owning student)
DROP POLICY IF EXISTS "mentor_messages_owner_only" ON public.mentor_messages;
CREATE POLICY "mentor_messages_owner_only"
    ON public.mentor_messages FOR ALL
    USING (student_id = auth.uid() AND public.is_project_owner(project_id))
    WITH CHECK (student_id = auth.uid() AND public.is_project_owner(project_id));

-- 14. project_documents (AI-generated: SELECT only via RLS; backend service_role writes)
DROP POLICY IF EXISTS "project_documents_select_owner_or_assigned_faculty" ON public.project_documents;
DROP POLICY IF EXISTS "project_documents_select_owner_or_assigned_faculty_or_admin" ON public.project_documents;
CREATE POLICY "project_documents_select_owner_or_assigned_faculty_or_admin"
    ON public.project_documents FOR SELECT
    USING (
        student_id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_documents_modify_owner" ON public.project_documents;

-- 15. faculty_assignments (admin-managed mutations; involved users & admin can select)
DROP POLICY IF EXISTS "faculty_assignments_select_involved" ON public.faculty_assignments;
DROP POLICY IF EXISTS "faculty_assignments_select_involved_or_admin" ON public.faculty_assignments;
CREATE POLICY "faculty_assignments_select_involved_or_admin"
    ON public.faculty_assignments FOR SELECT
    USING (
        faculty_id = auth.uid()
        OR student_id = auth.uid()
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "faculty_assignments_admin_insert" ON public.faculty_assignments;
CREATE POLICY "faculty_assignments_admin_insert"
    ON public.faculty_assignments FOR INSERT
    WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "faculty_assignments_admin_update" ON public.faculty_assignments;
CREATE POLICY "faculty_assignments_admin_update"
    ON public.faculty_assignments FOR UPDATE
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "faculty_assignments_admin_delete" ON public.faculty_assignments;
CREATE POLICY "faculty_assignments_admin_delete"
    ON public.faculty_assignments FOR DELETE
    USING (public.is_admin());

-- 16. faculty_reviews (faculty must remain assigned to project to insert or update; admins explicitly permitted)
DROP POLICY IF EXISTS "faculty_reviews_select_owner_or_assigned_faculty" ON public.faculty_reviews;
DROP POLICY IF EXISTS "faculty_reviews_select_owner_or_assigned_faculty_or_admin" ON public.faculty_reviews;
CREATE POLICY "faculty_reviews_select_owner_or_assigned_faculty_or_admin"
    ON public.faculty_reviews FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "faculty_reviews_insert_assigned_faculty" ON public.faculty_reviews;
DROP POLICY IF EXISTS "faculty_reviews_insert_assigned_faculty_or_admin" ON public.faculty_reviews;
CREATE POLICY "faculty_reviews_insert_assigned_faculty_or_admin"
    ON public.faculty_reviews FOR INSERT
    WITH CHECK (
        faculty_id = auth.uid()
        AND (
            public.is_admin()
            OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        )
    );

DROP POLICY IF EXISTS "faculty_reviews_update_own_faculty" ON public.faculty_reviews;
DROP POLICY IF EXISTS "faculty_reviews_update_assigned_faculty_or_admin" ON public.faculty_reviews;
CREATE POLICY "faculty_reviews_update_assigned_faculty_or_admin"
    ON public.faculty_reviews FOR UPDATE
    USING (
        public.is_admin()
        OR (
            faculty_id = auth.uid()
            AND public.is_faculty()
            AND public.is_assigned_faculty(project_id)
        )
    )
    WITH CHECK (
        public.is_admin()
        OR (
            faculty_id = auth.uid()
            AND public.is_faculty()
            AND public.is_assigned_faculty(project_id)
        )
    );

-- 17. project_progress_history (system-computed snapshots: SELECT only via RLS; backend service_role writes)
DROP POLICY IF EXISTS "progress_history_select_owner_or_assigned_faculty" ON public.project_progress_history;
DROP POLICY IF EXISTS "progress_history_select_owner_or_assigned_faculty_or_admin" ON public.project_progress_history;
CREATE POLICY "progress_history_select_owner_or_assigned_faculty_or_admin"
    ON public.project_progress_history FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "progress_history_insert_owner" ON public.project_progress_history;

-- Storage bucket & policies matching backend path: {student_id}/{project_id}/{document_type}.{pdf|docx|md}
INSERT INTO storage.buckets (id, name, public)
VALUES ('project-documents', 'project-documents', false)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "storage_project_docs_owner_or_faculty_read" ON storage.objects;
DROP POLICY IF EXISTS "storage_project_docs_owner_or_faculty_or_admin_read" ON storage.objects;
CREATE POLICY "storage_project_docs_owner_or_faculty_or_admin_read"
    ON storage.objects FOR SELECT
    USING (
        bucket_id = 'project-documents'
        AND name ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/(synopsis|problem_statement|objectives|methodology|technology_documentation|weekly_progress_report|final_progress_report)\.(pdf|docx|md)$'
        AND (
            (
                auth.uid()::text = (storage.foldername(name))[1]
                AND public.is_project_owner(((storage.foldername(name))[2])::uuid)
            )
            OR (
                public.is_faculty()
                AND public.is_assigned_faculty(((storage.foldername(name))[2])::uuid)
            )
            OR public.is_admin()
        )
    );

DROP POLICY IF EXISTS "storage_project_docs_owner_write" ON storage.objects;
CREATE POLICY "storage_project_docs_owner_write"
    ON storage.objects FOR INSERT
    WITH CHECK (
        bucket_id = 'project-documents'
        AND name ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/(synopsis|problem_statement|objectives|methodology|technology_documentation|weekly_progress_report|final_progress_report)\.(pdf|docx|md)$'
        AND auth.uid()::text = (storage.foldername(name))[1]
        AND public.is_project_owner(((storage.foldername(name))[2])::uuid)
    );

DROP POLICY IF EXISTS "storage_project_docs_owner_update" ON storage.objects;
CREATE POLICY "storage_project_docs_owner_update"
    ON storage.objects FOR UPDATE
    USING (
        bucket_id = 'project-documents'
        AND name ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/(synopsis|problem_statement|objectives|methodology|technology_documentation|weekly_progress_report|final_progress_report)\.(pdf|docx|md)$'
        AND auth.uid()::text = (storage.foldername(name))[1]
        AND public.is_project_owner(((storage.foldername(name))[2])::uuid)
    )
    WITH CHECK (
        bucket_id = 'project-documents'
        AND name ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/(synopsis|problem_statement|objectives|methodology|technology_documentation|weekly_progress_report|final_progress_report)\.(pdf|docx|md)$'
        AND auth.uid()::text = (storage.foldername(name))[1]
        AND public.is_project_owner(((storage.foldername(name))[2])::uuid)
    );

DROP POLICY IF EXISTS "storage_project_docs_owner_delete" ON storage.objects;
CREATE POLICY "storage_project_docs_owner_delete"
    ON storage.objects FOR DELETE
    USING (
        bucket_id = 'project-documents'
        AND name ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/(synopsis|problem_statement|objectives|methodology|technology_documentation|weekly_progress_report|final_progress_report)\.(pdf|docx|md)$'
        AND auth.uid()::text = (storage.foldername(name))[1]
        AND public.is_project_owner(((storage.foldername(name))[2])::uuid)
    );
