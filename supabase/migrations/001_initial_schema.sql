-- AI Project Guidance System - Initial Supabase PostgreSQL Schema
-- Covers all 17 normalized tables with UUID PKs, FKs, composite ownership constraints,
-- value-range CHECKs, indexes, and timestamps.

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Trigger function to automatically update updated_at columns
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_catalog
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

-- 1. profiles
CREATE TABLE IF NOT EXISTS public.profiles (
    id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name text NOT NULL,
    email text NOT NULL UNIQUE,
    role text NOT NULL DEFAULT 'student' CHECK (role IN ('student', 'faculty', 'admin')),
    college_name text,
    department text,
    degree text,
    year_of_study text,
    previous_project_experience text,
    preferred_project_domain text,
    bio text,
    profile_completed boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_profiles_role ON public.profiles(role);
CREATE INDEX IF NOT EXISTS idx_profiles_email ON public.profiles(email);

-- 2. student_skills
CREATE TABLE IF NOT EXISTS public.student_skills (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL UNIQUE REFERENCES public.profiles(id) ON DELETE CASCADE,
    technical_skills text[] NOT NULL DEFAULT '{}',
    programming_languages text[] NOT NULL DEFAULT '{}',
    areas_of_interest text[] NOT NULL DEFAULT '{}',
    tools_and_frameworks text[] NOT NULL DEFAULT '{}',
    experience_level text NOT NULL DEFAULT 'beginner' CHECK (experience_level IN ('beginner', 'intermediate', 'advanced')),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_student_skills_user_id ON public.student_skills(user_id);

-- 3. skill_assessments
CREATE TABLE IF NOT EXISTS public.skill_assessments (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    responses jsonb NOT NULL DEFAULT '{}'::jsonb,
    technical_knowledge_score numeric(5,2) NOT NULL DEFAULT 0 CHECK (technical_knowledge_score BETWEEN 0 AND 100),
    programming_skill_score numeric(5,2) NOT NULL DEFAULT 0 CHECK (programming_skill_score BETWEEN 0 AND 100),
    subject_knowledge_score numeric(5,2) NOT NULL DEFAULT 0 CHECK (subject_knowledge_score BETWEEN 0 AND 100),
    overall_score numeric(5,2) NOT NULL DEFAULT 0 CHECK (overall_score BETWEEN 0 AND 100),
    experience_level text NOT NULL CHECK (experience_level IN ('beginner', 'intermediate', 'advanced')),
    strengths text[] NOT NULL DEFAULT '{}',
    learning_requirements text[] NOT NULL DEFAULT '{}',
    ai_summary text,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_skill_assessments_user_id ON public.skill_assessments(user_id);
CREATE INDEX IF NOT EXISTS idx_skill_assessments_created_at ON public.skill_assessments(created_at DESC);

-- 4. projects
CREATE TABLE IF NOT EXISTS public.projects (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title text NOT NULL,
    description text NOT NULL,
    problem_statement text,
    domain text NOT NULL,
    preferred_technologies text[] NOT NULL DEFAULT '{}',
    duration_weeks integer NOT NULL CHECK (duration_weeks BETWEEN 1 AND 52),
    expected_outcomes text NOT NULL,
    status text NOT NULL DEFAULT 'submitted' CHECK (status IN ('draft', 'submitted', 'planned', 'in_progress', 'delayed', 'completed', 'archived')),
    progress_percentage numeric(5,2) NOT NULL DEFAULT 0 CHECK (progress_percentage BETWEEN 0 AND 100),
    risk_level text NOT NULL DEFAULT 'low' CHECK (risk_level IN ('low', 'medium', 'high', 'critical')),
    plan_approval_status text NOT NULL DEFAULT 'pending' CHECK (plan_approval_status IN ('pending', 'approved', 'changes_requested')),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT uq_projects_id_student UNIQUE (id, student_id)
);

CREATE INDEX IF NOT EXISTS idx_projects_student_id ON public.projects(student_id);
CREATE INDEX IF NOT EXISTS idx_projects_status ON public.projects(status);
CREATE INDEX IF NOT EXISTS idx_projects_risk_level ON public.projects(risk_level);

-- 5. project_blueprints
CREATE TABLE IF NOT EXISTS public.project_blueprints (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL UNIQUE REFERENCES public.projects(id) ON DELETE CASCADE,
    skill_analysis jsonb NOT NULL DEFAULT '{}'::jsonb,
    feasibility_score numeric(5,2) NOT NULL CHECK (feasibility_score BETWEEN 0 AND 100),
    complexity_level text NOT NULL CHECK (complexity_level IN ('Low', 'Medium', 'High', 'Very High')),
    feasibility_rubric jsonb NOT NULL DEFAULT '{}'::jsonb,
    strengths text[] NOT NULL DEFAULT '{}',
    limitations text[] NOT NULL DEFAULT '{}',
    potential_challenges text[] NOT NULL DEFAULT '{}',
    recommendations text[] NOT NULL DEFAULT '{}',
    estimated_development_time text NOT NULL,
    resource_requirements text[] NOT NULL DEFAULT '{}',
    feasibility_explanation text NOT NULL,
    ai_model text NOT NULL,
    raw_workflow_metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_project_blueprints_project_id ON public.project_blueprints(project_id);

-- 6. project_scope
CREATE TABLE IF NOT EXISTS public.project_scope (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL UNIQUE REFERENCES public.projects(id) ON DELETE CASCADE,
    objectives text[] NOT NULL DEFAULT '{}',
    problem_statement text NOT NULL,
    functional_requirements text[] NOT NULL DEFAULT '{}',
    non_functional_requirements text[] NOT NULL DEFAULT '{}',
    main_modules jsonb NOT NULL DEFAULT '[]'::jsonb,
    expected_deliverables text[] NOT NULL DEFAULT '{}',
    project_limitations text[] NOT NULL DEFAULT '{}',
    future_enhancements text[] NOT NULL DEFAULT '{}',
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_project_scope_project_id ON public.project_scope(project_id);

-- 7. technology_recommendations
CREATE TABLE IF NOT EXISTS public.technology_recommendations (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL UNIQUE REFERENCES public.projects(id) ON DELETE CASCADE,
    frontend jsonb NOT NULL DEFAULT '[]'::jsonb,
    backend jsonb NOT NULL DEFAULT '[]'::jsonb,
    database jsonb NOT NULL DEFAULT '[]'::jsonb,
    ai_ml jsonb NOT NULL DEFAULT '[]'::jsonb,
    deployment jsonb NOT NULL DEFAULT '[]'::jsonb,
    overall_rationale text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_technology_recommendations_project_id ON public.technology_recommendations(project_id);

-- 8. project_milestones
CREATE TABLE IF NOT EXISTS public.project_milestones (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    week_number integer NOT NULL CHECK (week_number >= 1),
    title text NOT NULL,
    description text,
    expected_deliverables text[] NOT NULL DEFAULT '{}',
    estimated_hours numeric(6,2) NOT NULL DEFAULT 10 CHECK (estimated_hours >= 0),
    dependencies text[] NOT NULL DEFAULT '{}',
    completion_criteria text NOT NULL,
    status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'in_progress', 'completed', 'delayed')),
    due_date date,
    original_plan jsonb NOT NULL DEFAULT '{}'::jsonb,
    revised_plan jsonb,
    is_revised boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT uq_project_milestones_project_id_id UNIQUE (project_id, id)
);

CREATE INDEX IF NOT EXISTS idx_project_milestones_project_id ON public.project_milestones(project_id);
CREATE INDEX IF NOT EXISTS idx_project_milestones_week ON public.project_milestones(project_id, week_number);

-- 9. project_tasks
CREATE TABLE IF NOT EXISTS public.project_tasks (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    milestone_id uuid NOT NULL REFERENCES public.project_milestones(id) ON DELETE CASCADE,
    title text NOT NULL,
    description text,
    estimated_hours numeric(5,2) NOT NULL DEFAULT 2 CHECK (estimated_hours >= 0),
    status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'in_progress', 'completed', 'delayed')),
    is_completed boolean NOT NULL DEFAULT false,
    due_date date,
    completed_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT fk_project_tasks_milestone_project
        FOREIGN KEY (project_id, milestone_id)
        REFERENCES public.project_milestones(project_id, id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_project_tasks_project_id ON public.project_tasks(project_id);
CREATE INDEX IF NOT EXISTS idx_project_tasks_milestone_id ON public.project_tasks(milestone_id);

-- 10. project_risks
CREATE TABLE IF NOT EXISTS public.project_risks (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    category text NOT NULL,
    risk_description text NOT NULL,
    probability text NOT NULL CHECK (probability IN ('Low', 'Medium', 'High')),
    impact text NOT NULL CHECK (impact IN ('Low', 'Medium', 'High', 'Critical')),
    risk_level text NOT NULL CHECK (risk_level IN ('Low', 'Medium', 'High', 'Critical')),
    mitigation_strategy text NOT NULL,
    recommended_action text NOT NULL,
    status text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'mitigating', 'resolved')),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_project_risks_project_id ON public.project_risks(project_id);
CREATE INDEX IF NOT EXISTS idx_project_risks_risk_level ON public.project_risks(risk_level);

-- 11. weekly_checkins
CREATE TABLE IF NOT EXISTS public.weekly_checkins (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    week_number integer NOT NULL CHECK (week_number >= 1),
    tasks_completed text NOT NULL,
    current_progress text NOT NULL,
    challenges_faced text,
    tasks_pending text NOT NULL,
    help_required text,
    is_delayed boolean NOT NULL DEFAULT false,
    ai_feedback jsonb NOT NULL DEFAULT '{}'::jsonb,
    pending_plan_adjustment jsonb,
    adjustment_status text NOT NULL DEFAULT 'none' CHECK (adjustment_status IN ('none', 'pending_approval', 'approved', 'rejected')),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT fk_weekly_checkins_project_owner
        FOREIGN KEY (project_id, student_id)
        REFERENCES public.projects(id, student_id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_weekly_checkins_project_id ON public.weekly_checkins(project_id);
CREATE INDEX IF NOT EXISTS idx_weekly_checkins_student_id ON public.weekly_checkins(student_id);

-- 12. mentor_conversations
CREATE TABLE IF NOT EXISTS public.mentor_conversations (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title text NOT NULL DEFAULT 'Project Mentor Session',
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT fk_mentor_conversations_project_owner
        FOREIGN KEY (project_id, student_id)
        REFERENCES public.projects(id, student_id)
        ON DELETE CASCADE,
    CONSTRAINT uq_mentor_conversations_id_project_student
        UNIQUE (id, project_id, student_id)
);

CREATE INDEX IF NOT EXISTS idx_mentor_conversations_project_id ON public.mentor_conversations(project_id);
CREATE INDEX IF NOT EXISTS idx_mentor_conversations_student_id ON public.mentor_conversations(student_id);

-- 13. mentor_messages
CREATE TABLE IF NOT EXISTS public.mentor_messages (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id uuid NOT NULL REFERENCES public.mentor_conversations(id) ON DELETE CASCADE,
    project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    sender text NOT NULL CHECK (sender IN ('student', 'mentor')),
    content text NOT NULL,
    structured_guidance jsonb,
    created_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT fk_mentor_messages_conversation_owner
        FOREIGN KEY (conversation_id, project_id, student_id)
        REFERENCES public.mentor_conversations(id, project_id, student_id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_mentor_messages_conversation_id ON public.mentor_messages(conversation_id, created_at);
CREATE INDEX IF NOT EXISTS idx_mentor_messages_student_id ON public.mentor_messages(student_id);

-- 14. project_documents
CREATE TABLE IF NOT EXISTS public.project_documents (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    document_type text NOT NULL CHECK (
        document_type IN (
            'synopsis',
            'problem_statement',
            'objectives',
            'methodology',
            'technology_documentation',
            'weekly_progress_report',
            'final_progress_report'
        )
    ),
    title text NOT NULL,
    content_markdown text NOT NULL,
    structured_sections jsonb NOT NULL DEFAULT '{}'::jsonb,
    storage_path text,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT fk_project_documents_project_owner
        FOREIGN KEY (project_id, student_id)
        REFERENCES public.projects(id, student_id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_project_documents_project_id ON public.project_documents(project_id);

-- 15. faculty_assignments
CREATE TABLE IF NOT EXISTS public.faculty_assignments (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    faculty_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    assigned_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
    status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'completed', 'inactive')),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (faculty_id, project_id),
    CHECK (faculty_id <> student_id),
    CONSTRAINT fk_faculty_assignments_project_owner
        FOREIGN KEY (project_id, student_id)
        REFERENCES public.projects(id, student_id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_faculty_assignments_faculty_id ON public.faculty_assignments(faculty_id);
CREATE INDEX IF NOT EXISTS idx_faculty_assignments_student_id ON public.faculty_assignments(student_id);
CREATE INDEX IF NOT EXISTS idx_faculty_assignments_project_id ON public.faculty_assignments(project_id);

-- 16. faculty_reviews
CREATE TABLE IF NOT EXISTS public.faculty_reviews (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    faculty_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    milestone_id uuid REFERENCES public.project_milestones(id) ON DELETE SET NULL,
    review_type text NOT NULL DEFAULT 'feedback' CHECK (review_type IN ('feedback', 'approval', 'change_request', 'health_review')),
    decision text NOT NULL DEFAULT 'commented' CHECK (decision IN ('approved', 'changes_requested', 'commented')),
    comment text NOT NULL,
    ai_health_summary jsonb,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_faculty_reviews_project_id ON public.faculty_reviews(project_id);
CREATE INDEX IF NOT EXISTS idx_faculty_reviews_faculty_id ON public.faculty_reviews(faculty_id);

-- 17. project_progress_history
CREATE TABLE IF NOT EXISTS public.project_progress_history (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    recorded_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
    week_number integer CHECK (week_number IS NULL OR week_number >= 0),
    completed_tasks integer NOT NULL DEFAULT 0 CHECK (completed_tasks >= 0),
    total_tasks integer NOT NULL DEFAULT 0 CHECK (total_tasks >= 0),
    completed_milestones integer NOT NULL DEFAULT 0 CHECK (completed_milestones >= 0),
    total_milestones integer NOT NULL DEFAULT 0 CHECK (total_milestones >= 0),
    delayed_tasks integer NOT NULL DEFAULT 0 CHECK (delayed_tasks >= 0),
    progress_percentage numeric(5,2) NOT NULL DEFAULT 0 CHECK (progress_percentage BETWEEN 0 AND 100),
    snapshot_note text,
    created_at timestamptz NOT NULL DEFAULT now(),
    CHECK (completed_tasks <= total_tasks),
    CHECK (completed_milestones <= total_milestones),
    CHECK (delayed_tasks <= total_tasks)
);

CREATE INDEX IF NOT EXISTS idx_project_progress_history_project_id ON public.project_progress_history(project_id, created_at DESC);

-- Auto-create profile when a user signs up through Supabase Auth
-- Security: Always assign 'student' role; faculty/admin roles must be granted explicitly by an admin.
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

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Attach updated_at triggers to tables with updated_at
DO $$
DECLARE
    tbl text;
BEGIN
    FOREACH tbl IN ARRAY ARRAY[
        'profiles',
        'student_skills',
        'skill_assessments',
        'projects',
        'project_blueprints',
        'project_scope',
        'technology_recommendations',
        'project_milestones',
        'project_tasks',
        'project_risks',
        'weekly_checkins',
        'mentor_conversations',
        'project_documents',
        'faculty_assignments',
        'faculty_reviews'
    ]
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS trg_%s_updated_at ON public.%I;', tbl, tbl);
        EXECUTE format(
            'CREATE TRIGGER trg_%s_updated_at BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();',
            tbl, tbl
        );
    END LOOP;
END;
$$;
