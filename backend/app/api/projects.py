from fastapi import APIRouter, Depends, Query

from app.agents.blueprint_orchestrator import execute_blueprint_workflow
from app.api.dependencies import handle_service_error
from app.core.security import AuthenticatedUser, get_current_user, require_student
from app.schemas.project import ProjectCreateRequest, ProjectStatusUpdateRequest
from app.services.gemini_service import GeminiService, get_gemini_service
from app.services.progress_service import compute_project_progress
from app.services.supabase_service import SupabaseService, get_supabase_service

router = APIRouter(prefix="/api/projects", tags=["Projects"])


@router.get("")
def list_my_projects(
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        projects = db.list_student_projects(current_user.id, limit=limit, offset=offset)
        return {"projects": projects}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("", status_code=201)
def create_project(
    payload: ProjectCreateRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
    gemini: GeminiService = Depends(get_gemini_service),
):
    try:
        project = db.create_project(
            current_user.id,
            {
                "title": payload.title.strip(),
                "description": payload.description.strip(),
                "problem_statement": (payload.problem_statement or payload.description).strip(),
                "domain": payload.domain.strip(),
                "preferred_technologies": [
                    t.strip() for t in payload.preferred_technologies if t.strip()
                ],
                "duration_weeks": payload.duration_weeks,
                "expected_outcomes": payload.expected_outcomes.strip(),
                "status": "submitted",
            },
        )

        if not payload.trigger_ai_workflow:
            return {"project": project}

        bundle = execute_blueprint_workflow(
            project_id=project["id"],
            user_id=current_user.id,
            db=db,
            gemini=gemini,
        )
        return bundle
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.get("/{project_id}")
def get_project_details(
    project_id: str,
    current_user: AuthenticatedUser = Depends(get_current_user),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        project = db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=False
        )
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
            "blueprint": blueprint,
            "scope": scope,
            "technology_recommendations": tech,
            "milestones": milestones,
            "risks": risks,
            "checkins": checkins,
            "faculty_reviews": reviews,
            "progress": progress,
            "progress_history": progress_history,
        }
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("/{project_id}/blueprint/generate")
def generate_project_blueprint(
    project_id: str,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
    gemini: GeminiService = Depends(get_gemini_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        return execute_blueprint_workflow(
            project_id=project_id,
            user_id=current_user.id,
            db=db,
            gemini=gemini,
        )
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.patch("/{project_id}/status")
def update_project_status(
    project_id: str,
    payload: ProjectStatusUpdateRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        updated = db.update_project(project_id, {"status": payload.status})
        return {"project": updated}
    except Exception as exc:
        raise handle_service_error(exc) from exc
