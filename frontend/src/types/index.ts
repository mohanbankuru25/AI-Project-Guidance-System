
export type UserRole = "student" | "faculty" | "admin";

export interface AuthUserSummary {
  id: string;
  email: string;
  username: string | null;
  full_name: string;
  role: UserRole;
  profile_completed: boolean;
  college_name?: string | null;
  department?: string | null;
}

export interface Profile {
  id: string;
  full_name: string;
  email: string;
  role: UserRole;
  college_name?: string | null;
  department?: string | null;
  degree?: string | null;
  year_of_study?: string | null;
  previous_project_experience?: string | null;
  preferred_project_domain?: string | null;
  bio?: string | null;
  profile_completed: boolean;
  technical_skills: string[];
  programming_languages: string[];
  areas_of_interest: string[];
  tools_and_frameworks: string[];
  experience_level: "beginner" | "intermediate" | "advanced";
}

export interface AssessmentQuestion {
  question_id: string;
  category: "technical_knowledge" | "programming_skills" | "subject_knowledge" | "experience";
  question: string;
}

export interface SkillAssessment {
  id: string;
  user_id: string;
  technical_knowledge_score: number;
  programming_skill_score: number;
  subject_knowledge_score: number;
  overall_score: number;
  experience_level: "beginner" | "intermediate" | "advanced";
  strengths: string[];
  learning_requirements: string[];
  ai_summary?: string | null;
  created_at?: string;
}

export interface Project {
  id: string;
  student_id: string;
  title: string;
  description: string;
  problem_statement?: string | null;
  domain: string;
  preferred_technologies: string[];
  duration_weeks: number;
  expected_outcomes: string;
  status: string;
  progress_percentage: number;
  risk_level: string;
  plan_approval_status: string;
  created_at?: string;
}

export interface FeasibilityRubric {
  technical_clarity_score: number;
  skill_alignment_score: number;
  timeline_realism_score: number;
  resource_availability_score: number;
  scoring_notes: string;
}

export interface ProjectBlueprint {
  id: string;
  project_id: string;
  skill_analysis: {
    student_readiness_level: string;
    matching_skills: string[];
    skill_gaps: string[];
    recommended_prep_topics: string[];
    summary: string;
  };
  feasibility_score: number;
  complexity_level: string;
  feasibility_rubric: FeasibilityRubric;
  strengths: string[];
  limitations: string[];
  potential_challenges: string[];
  recommendations: string[];
  estimated_development_time: string;
  resource_requirements: string[];
  feasibility_explanation: string;
  ai_model: string;
  generation_status?: "pending" | "generating" | "completed" | "failed";
  generation_error?: string | null;
  last_generated_at?: string | null;
  created_at?: string;
}

export interface ProjectScope {
  id: string;
  project_id: string;
  objectives: string[];
  problem_statement: string;
  functional_requirements: string[];
  non_functional_requirements: string[];
  main_modules: Array<{
    name: string;
    description: string;
    key_responsibilities: string[];
  }>;
  expected_deliverables: string[];
  project_limitations: string[];
  future_enhancements: string[];
}

export interface TechChoice {
  name: string;
  category: string;
  reason: string;
  fit_with_student_skills: string;
  time_to_learn: string;
}

export interface TechnologyRecommendations {
  id: string;
  project_id: string;
  frontend: TechChoice[];
  backend: TechChoice[];
  database: TechChoice[];
  ai_ml: TechChoice[];
  deployment: TechChoice[];
  overall_rationale: string;
}

export interface ProjectTask {
  id: string;
  project_id: string;
  milestone_id: string;
  title: string;
  description?: string | null;
  estimated_hours: number;
  status: "pending" | "in_progress" | "completed" | "delayed";
  is_completed: boolean;
  due_date?: string | null;
}

export interface ProjectMilestone {
  id: string;
  project_id: string;
  week_number: number;
  title: string;
  description?: string | null;
  expected_deliverables: string[];
  estimated_hours: number;
  dependencies: string[];
  completion_criteria: string;
  status: "pending" | "in_progress" | "completed" | "delayed";
  due_date?: string | null;
  is_revised?: boolean;
  original_plan?: Record<string, unknown>;
  revised_plan?: Record<string, unknown> | null;
  tasks: ProjectTask[];
}

export interface ProjectRisk {
  id: string;
  project_id: string;
  category: string;
  risk_description: string;
  probability: string;
  impact: string;
  risk_level: string;
  mitigation_strategy: string;
  recommended_action: string;
  status: "open" | "mitigating" | "resolved";
}

export interface WeeklyCheckin {
  id: string;
  project_id: string;
  week_number: number;
  tasks_completed: string;
  current_progress: string;
  challenges_faced?: string | null;
  tasks_pending: string;
  help_required?: string | null;
  is_delayed: boolean;
  ai_feedback?: {
    progress_assessment: string;
    feedback_summary: string;
    actionable_next_steps: string[];
    blocker_resolutions: string[];
    plan_adjustment?: {
      adjustment_needed: boolean;
      impact_analysis: string;
      revised_timeline_summary: string;
      milestone_changes: Array<{
        milestone_id?: string;
        week_number: number;
        new_week_number: number;
        title: string;
        revised_tasks: string[];
        revised_due_date?: string | null;
        reason: string;
      }>;
      additional_learning_activities: string[];
    };
  };
  pending_plan_adjustment?: Record<string, unknown> | null;
  adjustment_status: "none" | "pending_approval" | "approved" | "rejected";
  created_at?: string;
}

export interface MentorMessage {
  id: string;
  conversation_id: string;
  sender: "student" | "mentor";
  content: string;
  structured_guidance?: {
    reply: string;
    concepts_explained: string[];
    suggested_steps: string[];
    learning_resources: string[];
    timeline_alignment_note: string;
  } | null;
  created_at?: string;
}

export interface ProjectDocument {
  id: string;
  project_id: string;
  document_type: string;
  title: string;
  content_markdown: string;
  structured_sections: {
    sections: Array<{ heading: string; body: string }>;
  };
  created_at?: string;
}

export interface ProgressMetrics {
  total_tasks: number;
  completed_tasks: number;
  pending_tasks: number;
  delayed_tasks: number;
  total_milestones: number;
  completed_milestones: number;
  delayed_milestones: number;
  progress_percentage: number;
  derived_status: string;
}

export interface ProgressHistoryPoint {
  id: string;
  week_number?: number | null;
  completed_tasks: number;
  total_tasks: number;
  progress_percentage: number;
  snapshot_note?: string | null;
  created_at?: string;
}

export interface FacultyReview {
  id: string;
  project_id: string;
  faculty_id: string;
  milestone_id?: string | null;
  review_type: string;
  decision: "approved" | "changes_requested" | "commented";
  comment: string;
  ai_health_summary?: ProjectHealthSummary | null;
  ai_model?: string | null;
  created_at?: string;
}

export interface ProjectHealthSummary {
  overall_status: "On Track" | "Needs Attention" | "At Risk" | "Completed";
  progress_percentage: number;
  completed_milestones: number;
  pending_milestones: number;
  identified_risks_summary: string[];
  delay_analysis: string;
  recommended_faculty_actions: string[];
  executive_summary: string;
}

export interface ProjectBundle {
  project: Project;
  blueprint: ProjectBlueprint | null;
  scope: ProjectScope | null;
  technology_recommendations: TechnologyRecommendations | null;
  milestones: ProjectMilestone[];
  risks: ProjectRisk[];
  checkins: WeeklyCheckin[];
  faculty_reviews: FacultyReview[];
  progress: ProgressMetrics;
  progress_history: ProgressHistoryPoint[];
}
