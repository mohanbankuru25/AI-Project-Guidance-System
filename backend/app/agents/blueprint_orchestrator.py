from datetime import date, datetime, timedelta, timezone
from typing import Any, Dict

from fastapi import HTTPException, status

from app.agents.feasibility_agent import run_feasibility_analysis, run_skill_analysis
from app.agents.risk_agent import run_risk_assessment
from app.agents.scope_agent import run_scope_definition
from app.agents.technology_agent import run_technology_recommendation
from app.agents.timeline_agent import run_timeline_planning
from app.services.gemini_service import GeminiService
from app.services.supabase_service import SupabaseService


def build_anonymized_contexts(
    project: Dict[str, Any],
    profile: Dict[str, Any] | None,
    skills: Dict[str, Any] | None,
    assessment: Dict[str, Any] | None,
) -> tuple[Dict[str, Any], Dict[str, Any]]:
    """Strip PII and build sanitized project & student skill contexts for Gemini."""
    project_context = {
        "title": project.get("title"),
        "description": project.get("description"),
        "problem_statement": project.get("problem_statement") or project.get("description"),
        "domain": project.get("domain"),
        "preferred_technologies": project.get("preferred_technologies", []),
        "duration_weeks": project.get("duration_weeks", 8),
        "expected_outcomes": project.get("expected_outcomes"),
    }

    skill_context = {
        "degree": (profile or {}).get("degree") or "Undergraduate",
        "year_of_study": (profile or {}).get("year_of_study") or "Not specified",
        "previous_project_experience": (profile or {}).get("previous_project_experience") or "None specified",
        "technical_skills": (skills or {}).get("technical_skills", []),
        "programming_languages": (skills or {}).get("programming_languages", []),
        "tools_and_frameworks": (skills or {}).get("tools_and_frameworks", []),
        "areas_of_interest": (skills or {}).get("areas_of_interest", []),
        "declared_experience_level": (skills or {}).get("experience_level", "beginner"),
        "latest_assessment": {
            "overall_score": assessment.get("overall_score"),
            "technical_knowledge_score": assessment.get("technical_knowledge_score"),
            "programming_skill_score": assessment.get("programming_skill_score"),
            "subject_knowledge_score": assessment.get("subject_knowledge_score"),
            "experience_level": assessment.get("experience_level"),
            "strengths": assessment.get("strengths", []),
            "learning_requirements": assessment.get("learning_requirements", []),
        }
        if assessment
        else None,
    }
    return project_context, skill_context


def execute_blueprint_workflow(
    *,
    project_id: str,
    user_id: str,
    db: SupabaseService,
    gemini: GeminiService,
) -> Dict[str, Any]:
    """
    Coordinated AI Blueprint Workflow:
    Project Submission -> Skill Analysis -> Feasibility Analysis ->
    Scope Definition -> Technology Recommendation -> Timeline Generation ->
    Initial Risk Assessment -> Save Final Project Blueprint in Supabase.
    Preserves existing completed tasks/milestones on regeneration and records generation status.
    """
    project = db.get_project(project_id)
    if not project:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Project not found.")

    existing_bp = db.get_project_blueprint(project_id)
    if existing_bp and existing_bp.get("generation_status") == "generating":
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="AI blueprint generation is already in progress for this project.",
        )

    db.set_blueprint_generation_status(project_id, "generating", None, gemini.model_name)

    try:
        profile = db.get_profile(project["student_id"])
        skills = db.get_student_skills(project["student_id"])
        assessment = db.get_latest_skill_assessment(project["student_id"])

        project_context, skill_context = build_anonymized_contexts(
            project, profile, skills, assessment
        )

        # 1. Skill Analysis
        skill_analysis = run_skill_analysis(gemini, project_context, skill_context)

        # 2. Feasibility Analysis
        feasibility = run_feasibility_analysis(gemini, project_context, skill_analysis)

        # 3. Scope Definition
        scope = run_scope_definition(gemini, project_context, feasibility)

        # 4. Technology Recommendation
        tech = run_technology_recommendation(
            gemini, project_context, skill_context, skill_analysis, scope
        )

        # 5. Timeline Generation (respect duration_weeks)
        timeline = run_timeline_planning(gemini, project_context, scope, tech)
        max_weeks = int(project.get("duration_weeks") or 8)
        bounded_milestones = [
            m for m in sorted(timeline.milestones, key=lambda x: x.week_number)
            if 1 <= m.week_number <= max_weeks
        ] or timeline.milestones[:max_weeks]

        # 6. Initial Risk Assessment
        risk_assessment = run_risk_assessment(
            gemini=gemini,
            project_context=project_context,
            skill_context=skill_context,
            feasibility=feasibility.model_dump(),
            milestones=[m.model_dump() for m in bounded_milestones],
        )

        now_iso = datetime.now(timezone.utc).isoformat()
        blueprint_row = db.upsert_project_blueprint(
            project_id,
            {
                "skill_analysis": skill_analysis.model_dump(),
                "feasibility_score": feasibility.feasibility_score,
                "complexity_level": feasibility.complexity_level,
                "feasibility_rubric": feasibility.rubric_breakdown.model_dump(),
                "strengths": feasibility.strengths,
                "limitations": feasibility.limitations,
                "potential_challenges": feasibility.potential_challenges,
                "recommendations": feasibility.recommendations,
                "estimated_development_time": feasibility.estimated_development_time,
                "resource_requirements": feasibility.resource_requirements,
                "feasibility_explanation": feasibility.explanation,
                "ai_model": gemini.model_name,
                "generation_status": "completed",
                "generation_error": None,
                "last_generated_at": now_iso,
                "raw_workflow_metadata": {
                    "planning_notes": timeline.planning_notes,
                    "total_weeks": max_weeks,
                },
            },
        )

        scope_row = db.upsert_project_scope(
            project_id,
            {
                "objectives": scope.objectives,
                "problem_statement": scope.problem_statement,
                "functional_requirements": scope.functional_requirements,
                "non_functional_requirements": scope.non_functional_requirements,
                "main_modules": [m.model_dump() for m in scope.main_modules],
                "expected_deliverables": scope.expected_deliverables,
                "project_limitations": scope.project_limitations,
                "future_enhancements": scope.future_enhancements,
            },
        )

        tech_row = db.upsert_technology_recommendations(
            project_id,
            {
                "frontend": [t.model_dump() for t in tech.frontend],
                "backend": [t.model_dump() for t in tech.backend],
                "database": [t.model_dump() for t in tech.database],
                "ai_ml": [t.model_dump() for t in tech.ai_ml],
                "deployment": [t.model_dump() for t in tech.deployment],
                "overall_rationale": tech.overall_rationale,
            },
        )

        start_date = date.today()
        milestone_payloads = []
        for m in bounded_milestones:
            due = (start_date + timedelta(weeks=m.week_number)).isoformat()
            milestone_payloads.append(
                {
                    "week_number": m.week_number,
                    "title": m.title,
                    "description": m.description,
                    "expected_deliverables": m.expected_deliverables,
                    "estimated_hours": m.estimated_hours,
                    "dependencies": m.dependencies,
                    "completion_criteria": m.completion_criteria,
                    "status": "pending",
                    "due_date": due,
                    "tasks": [t.model_dump() for t in m.tasks],
                }
            )

        milestones_rows = db.upsert_project_milestones_preserving_progress(
            project_id, milestone_payloads
        )

        risks_rows = db.replace_project_risks(
            project_id,
            [r.model_dump() for r in risk_assessment.risks],
            risk_assessment.overall_risk_level,
        )

        progress_metrics = db.recalculate_and_record_progress(
            project_id,
            recorded_by=user_id,
            week_number=0,
            snapshot_note="AI blueprint and milestones generated",
        )

        return {
            "project": db.get_project(project_id),
            "blueprint": blueprint_row,
            "scope": scope_row,
            "technology_recommendations": tech_row,
            "milestones": milestones_rows,
            "risks": risks_rows,
            "progress": progress_metrics,
        }
    except Exception as exc:
        db.set_blueprint_generation_status(project_id, "failed", str(exc), gemini.model_name)
        raise
