from fastapi import APIRouter, Depends, HTTPException, status

from app.api.dependencies import handle_service_error
from app.core.security import AuthenticatedUser, get_current_user, require_student
from app.schemas.milestone import (
    MilestoneCreateRequest,
    MilestoneUpdateRequest,
    TaskCreateRequest,
    TaskUpdateRequest,
)
from app.services.supabase_service import SupabaseService, get_supabase_service

router = APIRouter(prefix="/api/projects/{project_id}", tags=["Milestones & Tasks"])


@router.get("/milestones")
def get_project_milestones(
    project_id: str,
    current_user: AuthenticatedUser = Depends(get_current_user),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=False
        )
        return {"milestones": db.list_milestones(project_id)}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("/milestones", status_code=201)
def add_milestone(
    project_id: str,
    payload: MilestoneCreateRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        milestone = db.create_milestone(project_id, payload.model_dump(exclude_none=True))
        progress = db.recalculate_and_record_progress(
            project_id,
            recorded_by=current_user.id,
            week_number=payload.week_number,
            snapshot_note=f"Added milestone: {payload.title}",
        )
        return {"milestone": milestone, "progress": progress}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.patch("/milestones/{milestone_id}")
def update_milestone(
    project_id: str,
    milestone_id: str,
    payload: MilestoneUpdateRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        existing = db.get_milestone(milestone_id)
        if not existing or existing["project_id"] != project_id:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Milestone not found.",
            )
        update_data = payload.model_dump(exclude_none=True)
        if not update_data:
            return {"milestone": existing}

        updated = db.update_milestone(
            milestone_id,
            {
                **update_data,
                "revised_plan": {**existing, **update_data},
                "is_revised": True,
            },
        )
        progress = db.recalculate_and_record_progress(
            project_id,
            recorded_by=current_user.id,
            week_number=updated.get("week_number") if updated else None,
            snapshot_note=f"Updated milestone: {existing['title']}",
        )
        return {"milestone": updated, "progress": progress}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("/milestones/{milestone_id}/tasks", status_code=201)
def add_task_to_milestone(
    project_id: str,
    milestone_id: str,
    payload: TaskCreateRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        milestone = db.get_milestone(milestone_id)
        if not milestone or milestone["project_id"] != project_id:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Milestone not found.",
            )
        task = db.create_task(
            project_id, milestone_id, payload.model_dump(exclude_none=True)
        )
        progress = db.recalculate_and_record_progress(
            project_id,
            recorded_by=current_user.id,
            week_number=milestone.get("week_number"),
            snapshot_note=f"Added task: {task['title']}",
        )
        return {"task": task, "progress": progress}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.patch("/tasks/{task_id}")
def update_task(
    project_id: str,
    task_id: str,
    payload: TaskUpdateRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        existing = db.get_task(task_id)
        if not existing or existing["project_id"] != project_id:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Task not found.",
            )
        updated = db.update_task(task_id, payload.model_dump(exclude_none=True))
        progress = db.recalculate_and_record_progress(
            project_id,
            recorded_by=current_user.id,
            snapshot_note=f"Task updated: {existing['title']}",
        )
        return {"task": updated, "progress": progress}
    except Exception as exc:
        raise handle_service_error(exc) from exc
