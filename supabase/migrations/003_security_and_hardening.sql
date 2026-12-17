-- AI Project Guidance System - Migration 003: Security Hardening & Data Integrity
-- Fully idempotent migration safe to apply after 001+002 or rerun without destroying existing data.

-- ============================================================================
-- 1. ROLE HARDENING & PROFILE UPDATE PROTECTION
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
DECLARE
    user_name text;
BEGIN
    user_name := COALESCE(
        NULLIF(trim(NEW.raw_user_meta_data->>'full_name'), ''),
        split_part(COALESCE(NEW.email, 'User'), '@', 1)
    );

    INSERT INTO public.profiles (id, full_name, email, role)
    VALUES (NEW.id, user_name, COALESCE(NEW.email, ''), 'student')
    ON CONFLICT (id) DO NOTHING;

    RETURN NEW;
END;
$$;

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

-- ============================================================================
-- 2. RESTRICT DIRECT STUDENT UPDATES TO SENSITIVE PROJECT FIELDS
-- ============================================================================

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

-- ============================================================================
-- 3. SKILL, ASSESSMENT, AI-RECORD & FACULTY REVIEW INTEGRITY POLICIES
-- ============================================================================

DROP POLICY IF EXISTS "student_skills_insert_own" ON public.student_skills;
CREATE POLICY "student_skills_insert_own"
    ON public.student_skills FOR INSERT
    WITH CHECK (user_id = auth.uid() AND public.current_user_role() = 'student');

DROP POLICY IF EXISTS "student_skills_update_own" ON public.student_skills;
CREATE POLICY "student_skills_update_own"
    ON public.student_skills FOR UPDATE
    USING (user_id = auth.uid() AND public.current_user_role() = 'student')
    WITH CHECK (user_id = auth.uid() AND public.current_user_role() = 'student');

-- AI-generated/computed tables: remove any direct student write policies from older migrations
DROP POLICY IF EXISTS "skill_assessments_insert_own" ON public.skill_assessments;
DROP POLICY IF EXISTS "project_blueprints_modify_owner" ON public.project_blueprints;
DROP POLICY IF EXISTS "project_scope_modify_owner" ON public.project_scope;
DROP POLICY IF EXISTS "tech_recommendations_modify_owner" ON public.technology_recommendations;
DROP POLICY IF EXISTS "project_risks_modify_owner" ON public.project_risks;
DROP POLICY IF EXISTS "project_documents_modify_owner" ON public.project_documents;
DROP POLICY IF EXISTS "progress_history_insert_owner" ON public.project_progress_history;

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

-- Ensure faculty_reviews.milestone_id (when provided) belongs to faculty_reviews.project_id
CREATE OR REPLACE FUNCTION public.verify_faculty_review_milestone_project()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
DECLARE
    milestone_project_id uuid;
BEGIN
    IF NEW.milestone_id IS NOT NULL THEN
        SELECT pm.project_id INTO milestone_project_id
        FROM public.project_milestones pm
        WHERE pm.id = NEW.milestone_id;

        IF milestone_project_id IS NULL OR milestone_project_id IS DISTINCT FROM NEW.project_id THEN
            RAISE EXCEPTION 'Referenced milestone (%) does not belong to project (%).', NEW.milestone_id, NEW.project_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_verify_faculty_review_milestone_project ON public.faculty_reviews;
CREATE TRIGGER trg_verify_faculty_review_milestone_project
    BEFORE INSERT OR UPDATE ON public.faculty_reviews
    FOR EACH ROW EXECUTE FUNCTION public.verify_faculty_review_milestone_project();

-- ============================================================================
-- 4. ADMIN-ONLY FACULTY ASSIGNMENTS & CONSISTENT PROJECT RLS POLICIES
--    (mentor_conversations & mentor_messages remain strictly student-owner only)
-- ============================================================================

DROP POLICY IF EXISTS "faculty_assignments_select_involved" ON public.faculty_assignments;
DROP POLICY IF EXISTS "faculty_assignments_select_involved_or_admin" ON public.faculty_assignments;
DROP POLICY IF EXISTS "faculty_assignments_insert_faculty" ON public.faculty_assignments;
DROP POLICY IF EXISTS "faculty_assignments_update_faculty" ON public.faculty_assignments;
DROP POLICY IF EXISTS "faculty_assignments_admin_insert" ON public.faculty_assignments;
DROP POLICY IF EXISTS "faculty_assignments_admin_update" ON public.faculty_assignments;
DROP POLICY IF EXISTS "faculty_assignments_admin_delete" ON public.faculty_assignments;

CREATE POLICY "faculty_assignments_select_involved_or_admin"
    ON public.faculty_assignments FOR SELECT
    USING (
        faculty_id = auth.uid()
        OR student_id = auth.uid()
        OR public.is_admin()
    );

CREATE POLICY "faculty_assignments_admin_insert"
    ON public.faculty_assignments FOR INSERT
    WITH CHECK (public.is_admin());

CREATE POLICY "faculty_assignments_admin_update"
    ON public.faculty_assignments FOR UPDATE
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

CREATE POLICY "faculty_assignments_admin_delete"
    ON public.faculty_assignments FOR DELETE
    USING (public.is_admin());

DROP POLICY IF EXISTS "profiles_select_own_or_assigned_faculty" ON public.profiles;
DROP POLICY IF EXISTS "profiles_select_own_or_assigned_faculty_or_admin" ON public.profiles;
CREATE POLICY "profiles_select_own_or_assigned_faculty_or_admin"
    ON public.profiles FOR SELECT
    USING (
        id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_student(id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "student_skills_select_own_or_assigned_faculty" ON public.student_skills;
DROP POLICY IF EXISTS "student_skills_select_own_or_assigned_faculty_or_admin" ON public.student_skills;
CREATE POLICY "student_skills_select_own_or_assigned_faculty_or_admin"
    ON public.student_skills FOR SELECT
    USING (
        user_id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_student(user_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "skill_assessments_select_own_or_assigned_faculty" ON public.skill_assessments;
DROP POLICY IF EXISTS "skill_assessments_select_own_or_assigned_faculty_or_admin" ON public.skill_assessments;
CREATE POLICY "skill_assessments_select_own_or_assigned_faculty_or_admin"
    ON public.skill_assessments FOR SELECT
    USING (
        user_id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_student(user_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "projects_select_own_or_assigned_faculty" ON public.projects;
DROP POLICY IF EXISTS "projects_select_own_or_assigned_faculty_or_admin" ON public.projects;
CREATE POLICY "projects_select_own_or_assigned_faculty_or_admin"
    ON public.projects FOR SELECT
    USING (
        student_id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_faculty(id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_blueprints_select_owner_or_assigned_faculty" ON public.project_blueprints;
DROP POLICY IF EXISTS "project_blueprints_select_owner_or_assigned_faculty_or_admin" ON public.project_blueprints;
CREATE POLICY "project_blueprints_select_owner_or_assigned_faculty_or_admin"
    ON public.project_blueprints FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_scope_select_owner_or_assigned_faculty" ON public.project_scope;
DROP POLICY IF EXISTS "project_scope_select_owner_or_assigned_faculty_or_admin" ON public.project_scope;
CREATE POLICY "project_scope_select_owner_or_assigned_faculty_or_admin"
    ON public.project_scope FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "tech_recommendations_select_owner_or_assigned_faculty" ON public.technology_recommendations;
DROP POLICY IF EXISTS "tech_recommendations_select_owner_or_assigned_faculty_or_admin" ON public.technology_recommendations;
CREATE POLICY "tech_recommendations_select_owner_or_assigned_faculty_or_admin"
    ON public.technology_recommendations FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_milestones_select_owner_or_assigned_faculty" ON public.project_milestones;
DROP POLICY IF EXISTS "project_milestones_select_owner_or_assigned_faculty_or_admin" ON public.project_milestones;
CREATE POLICY "project_milestones_select_owner_or_assigned_faculty_or_admin"
    ON public.project_milestones FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_tasks_select_owner_or_assigned_faculty" ON public.project_tasks;
DROP POLICY IF EXISTS "project_tasks_select_owner_or_assigned_faculty_or_admin" ON public.project_tasks;
CREATE POLICY "project_tasks_select_owner_or_assigned_faculty_or_admin"
    ON public.project_tasks FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_risks_select_owner_or_assigned_faculty" ON public.project_risks;
DROP POLICY IF EXISTS "project_risks_select_owner_or_assigned_faculty_or_admin" ON public.project_risks;
CREATE POLICY "project_risks_select_owner_or_assigned_faculty_or_admin"
    ON public.project_risks FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "weekly_checkins_select_owner_or_assigned_faculty" ON public.weekly_checkins;
DROP POLICY IF EXISTS "weekly_checkins_select_owner_or_assigned_faculty_or_admin" ON public.weekly_checkins;
CREATE POLICY "weekly_checkins_select_owner_or_assigned_faculty_or_admin"
    ON public.weekly_checkins FOR SELECT
    USING (
        student_id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

DROP POLICY IF EXISTS "project_documents_select_owner_or_assigned_faculty" ON public.project_documents;
DROP POLICY IF EXISTS "project_documents_select_owner_or_assigned_faculty_or_admin" ON public.project_documents;
CREATE POLICY "project_documents_select_owner_or_assigned_faculty_or_admin"
    ON public.project_documents FOR SELECT
    USING (
        student_id = auth.uid()
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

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
DROP POLICY IF EXISTS "faculty_reviews_update_own_faculty_or_admin" ON public.faculty_reviews;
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

DROP POLICY IF EXISTS "progress_history_select_owner_or_assigned_faculty" ON public.project_progress_history;
DROP POLICY IF EXISTS "progress_history_select_owner_or_assigned_faculty_or_admin" ON public.project_progress_history;
CREATE POLICY "progress_history_select_owner_or_assigned_faculty_or_admin"
    ON public.project_progress_history FOR SELECT
    USING (
        public.is_project_owner(project_id)
        OR (public.is_faculty() AND public.is_assigned_faculty(project_id))
        OR public.is_admin()
    );

-- ============================================================================
-- 5. STORAGE PATH, FILENAME & DOCUMENT-TYPE VALIDATION (EXACT CANONICAL UUID)
--    Matches backend path: {student_id}/{project_id}/{document_type}.{pdf|docx|md}
-- ============================================================================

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

-- ============================================================================
-- 6. AI GENERATION TRACKING & MODEL METADATA COLUMNS
-- ============================================================================

ALTER TABLE public.project_blueprints
    ADD COLUMN IF NOT EXISTS generation_status text NOT NULL DEFAULT 'completed'
        CHECK (generation_status IN ('pending', 'generating', 'completed', 'failed')),
    ADD COLUMN IF NOT EXISTS generation_error text,
    ADD COLUMN IF NOT EXISTS last_generated_at timestamptz DEFAULT now();

ALTER TABLE public.faculty_reviews
    ADD COLUMN IF NOT EXISTS ai_model text;

-- ============================================================================
-- 7. WEEKLY CHECK-IN OWNERSHIP INTEGRITY & SAFE UNIQUENESS
-- ============================================================================

DROP INDEX IF EXISTS public.uq_project_milestones_project_week;
CREATE INDEX IF NOT EXISTS idx_project_milestones_week
    ON public.project_milestones(project_id, week_number);

CREATE OR REPLACE FUNCTION public.verify_weekly_checkin_project_owner()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
DECLARE
    project_owner_id uuid;
BEGIN
    SELECT p.student_id INTO project_owner_id
    FROM public.projects p
    WHERE p.id = NEW.project_id;

    IF project_owner_id IS NULL THEN
        RAISE EXCEPTION 'Referenced project (%) does not exist.', NEW.project_id;
    END IF;

    IF NEW.student_id IS DISTINCT FROM project_owner_id THEN
        RAISE EXCEPTION 'Weekly check-in student_id (%) does not match project owner (%).', NEW.student_id, project_owner_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_verify_weekly_checkin_project_owner ON public.weekly_checkins;
CREATE TRIGGER trg_verify_weekly_checkin_project_owner
    BEFORE INSERT OR UPDATE ON public.weekly_checkins
    FOR EACH ROW EXECUTE FUNCTION public.verify_weekly_checkin_project_owner();

DO $$
DECLARE
    mismatch_count integer;
    dup_count integer;
BEGIN
    SELECT COUNT(*) INTO mismatch_count
    FROM public.weekly_checkins wc
    JOIN public.projects p ON p.id = wc.project_id
    WHERE wc.student_id IS DISTINCT FROM p.student_id;

    IF mismatch_count > 0 THEN
        RAISE EXCEPTION
            'Cannot apply weekly_checkins integrity hardening: % row(s) have student_id != projects.student_id. Reconcile mismatched ownership rows without data loss before retrying.',
            mismatch_count;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_indexes
        WHERE schemaname = 'public'
          AND indexname = 'uq_weekly_checkins_project_student_week'
    ) THEN
        SELECT COUNT(*) INTO dup_count
        FROM (
            SELECT project_id, student_id, week_number
            FROM public.weekly_checkins
            GROUP BY project_id, student_id, week_number
            HAVING COUNT(*) > 1
        ) duplicates;

        IF dup_count > 0 THEN
            RAISE EXCEPTION
                'Cannot create uq_weekly_checkins_project_student_week: % duplicate (project_id, student_id, week_number) group(s) exist in public.weekly_checkins. Resolve duplicates without data loss before retrying.',
                dup_count;
        END IF;

        CREATE UNIQUE INDEX uq_weekly_checkins_project_student_week
            ON public.weekly_checkins(project_id, student_id, week_number);
    END IF;
END;
$$;

-- ============================================================================
-- 8. LEAST-PRIVILEGE EXECUTE & TABLE PERMISSIONS
-- ============================================================================

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon;

REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.prevent_role_escalation() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.protect_project_sensitive_fields() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.verify_faculty_review_milestone_project() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.verify_weekly_checkin_project_owner() FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION public.current_user_role() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_faculty() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_admin() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_assigned_faculty(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_assigned_student(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_project_owner(uuid) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.current_user_role() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_faculty() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_assigned_faculty(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_assigned_student(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_project_owner(uuid) TO authenticated, service_role;

CREATE INDEX IF NOT EXISTS idx_faculty_assignments_faculty_status
    ON public.faculty_assignments(faculty_id, status);

CREATE INDEX IF NOT EXISTS idx_project_tasks_project_status
    ON public.project_tasks(project_id, status);
