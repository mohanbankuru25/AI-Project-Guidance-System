from fastapi import APIRouter, Depends, HTTPException, Query, status

from app.agents.project_health_agent import run_project_health_summary
from app.api.dependencies import handle_service_error
from app.core.security import AuthenticatedUser, require_faculty
from app.schemas.faculty import FacultyReviewRequest
from app.services.gemini_service import GeminiService, get_gemini_service
from app.services.progress_service import compute_project_progress
from app.services.supabase_service import SupabaseService, get_supabase_service

router = APIRouter(prefix="/api/faculty", tags=["Faculty Monitoring"])


@router.get("/dashboard")
def get_faculty_dashboard(
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    current_user: AuthenticatedUser = Depends(require_faculty),
    db: SupabaseService = Depends(get_supabase_service),
):
    """
    Return live metrics and student-wise progress strictly for projects assigned
    to the authenticated faculty supervisor using batched DB queries (no N+1).
    """
    try:
        assignments = db.list_faculty_assignments(
            current_user.id, limit=limit, offset=offset
        )
        project_ids = [a["project_id"] for a in assignments]
        student_ids = [a["student_id"] for a in assignments]

        projects_map = db.list_projects_by_ids(project_ids)
        students_map = db.get_profiles_by_ids(student_ids)
        milestones_map = db.list_milestones_for_projects(project_ids)
        risks_map = db.list_risks_for_projects(project_ids)

        assigned_student_ids: set[str] = set()
        project_rows = []
        for a in assignments:
            project = projects_map.get(a["project_id"])
            if not project:
                continue
            assigned_student_ids.add(project["student_id"])
            student = students_map.get(project["student_id"], {})
            milestones = milestones_map.get(project["id"], [])
            tasks = [t for m in milestones for t in m.get("tasks", [])]
            progress = compute_project_progress(milestones, tasks)
            risks = risks_map.get(project["id"], [])
            open_high_risks = sum(
                1
                for r in risks
                if r.get("status") != "resolved"
                and str(r.get("risk_level", "")).lower() in ("high", "critical")
            )
            project_rows.append(
                {
                    "assignment_id": a["id"],
                    "project": project,
                    "student": {
                        "id": student.get("id", project["student_id"]),
                        "full_name": student.get("full_name", "Student"),
                        "email": student.get("email", ""),
                        "department": student.get("department"),
                        "year_of_study": student.get("year_of_study"),
                    },
                    "progress": progress,
                    "open_high_risks": open_high_risks,
                }
            )

        total_projects = len(project_rows)
        completed_projects = sum(
            1 for r in project_rows if r["project"].get("status") == "completed"
        )
        delayed_projects = sum(
            1
            for r in project_rows
            if r["project"].get("status") == "delayed"
            or r["progress"]["delayed_tasks"] > 0
        )
        high_risk_projects = sum(
            1
            for r in project_rows
            if str(r["project"].get("risk_level", "")).lower() in ("high", "critical")
            or r["open_high_risks"] > 0
        )
        in_progress_projects = sum(
            1
            for r in project_rows
            if r["project"].get("status") in ("planned", "in_progress", "submitted")
        )

        return {
            "summary": {
                "total_assigned_students": len(assigned_student_ids),
                "total_active_projects": total_projects - completed_projects,
                "completed_projects": completed_projects,
                "projects_in_progress": in_progress_projects,
                "delayed_projects": delayed_projects,
                "high_risk_projects": high_risk_projects,
            },
            "assigned_projects": project_rows,
        }
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.get("/projects/{project_id}")
def get_faculty_project_view(
    project_id: str,
    current_user: AuthenticatedUser = Depends(require_faculty),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        project = db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=False
        )
        student = db.get_profile(project["student_id"]) or {}
        skills = db.get_student_skills(project["student_id"]) or {}
        assessment = db.get_latest_skill_assessment(project["student_id"])
        blueprint = db.get_project_blueprint(project_id)
        scope = db.get_project_scope(project_id)
        tech = db.get_technology_recommendations(project_id)
        milestones = db.list_milestones(project_id)
        tasks = [t for m in milestones for t in m.get("tasks", [])]
        risks = db.list_project_risks(project_id)
        checkins = db.list_weekly_checkins(project_id)
        reviews = db.list_faculty_reviews(project_id)
        progress_history = db.get_progress_history(project_id)
        progress = compute_project_progress(milestones, tasks)

        return {
            "project": project,
            "student": student,
            "student_skills": skills,
            "latest_assessment": assessment,
            "blueprint": blueprint,
            "scope": scope,
            "technology_recommendations": tech,
            "milestones": milestones,
            "risks": risks,
            "checkins": checkins,
            "reviews": reviews,
            "progress": progress,
            "progress_history": progress_history,
        }
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("/projects/{project_id}/reviews", status_code=201)
def submit_faculty_review(
    project_id: str,
    payload: FacultyReviewRequest,
    current_user: AuthenticatedUser = Depends(require_faculty),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=False
        )

        if payload.milestone_id:
            milestone = db.get_milestone(payload.milestone_id)
            if not milestone or milestone.get("project_id") != project_id:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Referenced milestone does not belong to this project.",
                )

        review = db.create_faculty_review(
            {
                "project_id": project_id,
                "faculty_id": current_user.id,
                "milestone_id": payload.milestone_id,
                "review_type": payload.review_type,
                "decision": payload.decision,
                "comment": payload.comment.strip(),
            }
        )
        if payload.decision in ("approved", "changes_requested"):
            db.update_project(project_id, {"plan_approval_status": payload.decision})

        return {"review": review, "project": db.get_project(project_id)}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("/projects/{project_id}/health-summary")
def generate_project_health_summary(
    project_id: str,
    current_user: AuthenticatedUser = Depends(require_faculty),
    db: SupabaseService = Depends(get_supabase_service),
    gemini: GeminiService = Depends(get_gemini_service),
):
    try:
        project = db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=False
        )
        milestones = db.list_milestones(project_id)
        tasks = [t for m in milestones for t in m.get("tasks", [])]
        progress = compute_project_progress(milestones, tasks)
        risks = db.list_project_risks(project_id)
        checkins = db.list_weekly_checkins(project_id)
        reviews = db.list_faculty_reviews(project_id)

        summary = run_project_health_summary(
            gemini=gemini,
            project=project,
            progress_metrics=progress,
            milestones=milestones,
            risks=risks,
            checkins=checkins,
            reviews=reviews,
        )

        review = db.create_faculty_review(
            {
                "project_id": project_id,
                "faculty_id": current_user.id,
                "review_type": "health_review",
                "decision": "commented",
                "comment": summary.executive_summary,
                "ai_health_summary": summary.model_dump(),
                "ai_model": gemini.model_name,
            }
        )
        return {"health_summary": summary.model_dump(), "review": review}
    except Exception as exc:
        raise handle_service_error(exc) from exc
