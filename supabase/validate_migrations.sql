-- Post-Migration Validation Script for Supabase SQL Editor
-- Run after applying 001_initial_schema.sql, 002_rls_policies.sql, and 003_security_and_hardening.sql.
-- Read-only verification queries (no data modification).

-- 1. Verify all 17 application tables exist and have RLS enabled
SELECT
    c.relname AS table_name,
    c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND c.relname IN (
      'profiles', 'student_skills', 'skill_assessments', 'projects',
      'project_blueprints', 'project_scope', 'technology_recommendations',
      'project_milestones', 'project_tasks', 'project_risks',
      'weekly_checkins', 'mentor_conversations', 'mentor_messages',
      'project_documents', 'faculty_assignments', 'faculty_reviews',
      'project_progress_history'
  )
ORDER BY c.relname;

-- 2. Verify all required triggers exist
SELECT
    event_object_table AS table_name,
    trigger_name,
    action_timing,
    event_manipulation
FROM information_schema.triggers
WHERE trigger_schema IN ('public', 'auth')
  AND trigger_name IN (
      'on_auth_user_created',
      'trg_prevent_role_escalation',
      'trg_protect_project_sensitive_fields',
      'trg_verify_faculty_review_milestone_project',
      'trg_verify_weekly_checkin_project_owner'
  )
ORDER BY event_object_table, trigger_name;

-- 3. Verify SECURITY DEFINER functions and safe search_path
SELECT
    p.proname AS function_name,
    p.prosecdef AS security_definer,
    p.proconfig AS function_config
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
      'handle_new_user',
      'current_user_role',
      'is_faculty',
      'is_admin',
      'is_assigned_faculty',
      'is_assigned_student',
      'is_project_owner',
      'prevent_role_escalation',
      'protect_project_sensitive_fields',
      'verify_faculty_review_milestone_project',
      'verify_weekly_checkin_project_owner'
  )
ORDER BY p.proname;

-- 4. Verify unique indexes & non-unique milestone index
SELECT
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN (
      'uq_weekly_checkins_project_student_week',
      'idx_project_milestones_week',
      'uq_project_milestones_project_week'
  )
ORDER BY indexname;

-- 5. Verify zero duplicate weekly check-ins or student/project ownership mismatches
SELECT COUNT(*) AS weekly_checkin_duplicates
FROM (
    SELECT project_id, student_id, week_number
    FROM public.weekly_checkins
    GROUP BY project_id, student_id, week_number
    HAVING COUNT(*) > 1
) d;

SELECT COUNT(*) AS weekly_checkin_ownership_mismatches
FROM public.weekly_checkins wc
JOIN public.projects p ON p.id = wc.project_id
WHERE wc.student_id IS DISTINCT FROM p.student_id;

-- 6. Verify storage bucket and storage RLS policies
SELECT id, name, public FROM storage.buckets WHERE id = 'project-documents';

SELECT policyname, cmd
FROM pg_policies
WHERE schemaname = 'storage'
  AND tablename = 'objects'
  AND policyname LIKE 'storage_project_docs_%'
ORDER BY policyname;

-- 7. Verify all RLS policies on public tables
SELECT tablename, policyname, cmd
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;
