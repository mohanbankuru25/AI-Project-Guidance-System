from fastapi import APIRouter, Depends, HTTPException, status

from app.agents.blueprint_orchestrator import build_anonymized_contexts
from app.agents.mentor_agent import run_checkin_analysis
from app.agents.risk_agent import run_risk_assessment
from app.api.dependencies import handle_service_error
from app.core.security import AuthenticatedUser, get_current_user, require_student
from app.schemas.progress import (
    PlanAdjustmentDecisionRequest,
    RiskStatusUpdateRequest,
    WeeklyCheckinRequest,
)
from app.services.gemini_service import GeminiService, get_gemini_service
from app.services.progress_service import compute_project_progress
from app.services.supabase_service import SupabaseService, get_supabase_service

router = APIRouter(prefix="/api/projects/{project_id}", tags=["Progress, Risks & Check-ins"])


@router.get("/progress")
def get_project_progress(
    project_id: str,
    current_user: AuthenticatedUser = Depends(get_current_user),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=False
        )
        milestones = db.list_milestones(project_id)
        tasks = [t for m in milestones for t in m.get("tasks", [])]
        metrics = compute_project_progress(milestones, tasks)
        history = db.get_progress_history(project_id)
        return {"metrics": metrics, "history": history}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.get("/risks")
def list_risks(
    project_id: str,
    current_user: AuthenticatedUser = Depends(get_current_user),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=False
        )
        return {"risks": db.list_project_risks(project_id)}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("/risks/assess")
def assess_project_risks(
    project_id: str,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
    gemini: GeminiService = Depends(get_gemini_service),
):
    try:
        project = db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        profile = db.get_profile(current_user.id)
        skills = db.get_student_skills(current_user.id)
        assessment = db.get_latest_skill_assessment(current_user.id)
        project_ctx, skill_ctx = build_anonymized_contexts(
            project, profile, skills, assessment
        )
        blueprint = db.get_project_blueprint(project_id)
        milestones = db.list_milestones(project_id)
        checkins = db.list_weekly_checkins(project_id)

        result = run_risk_assessment(
            gemini=gemini,
            project_context=project_ctx,
            skill_context=skill_ctx,
            feasibility=blueprint,
            milestones=milestones,
            recent_checkins=checkins[:5],
        )
        saved_risks = db.replace_project_risks(
            project_id,
            [r.model_dump() for r in result.risks],
            result.overall_risk_level,
        )
        return {
            "overall_risk_level": result.overall_risk_level,
            "summary": result.summary,
            "risks": saved_risks,
        }
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.patch("/risks/{risk_id}")
def update_risk_status(
    project_id: str,
    risk_id: str,
    payload: RiskStatusUpdateRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        updated = db.update_risk_status(risk_id, project_id, payload.status)
        if not updated:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Risk record not found.",
            )
        return {"risk": updated}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.get("/checkins")
def list_checkins(
    project_id: str,
    current_user: AuthenticatedUser = Depends(get_current_user),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=False
        )
        return {"checkins": db.list_weekly_checkins(project_id)}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("/checkins", status_code=201)
def submit_weekly_checkin(
    project_id: str,
    payload: WeeklyCheckinRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
    gemini: GeminiService = Depends(get_gemini_service),
):
    try:
        project = db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        existing_checkin = db.get_weekly_checkin_by_week(
            project_id, current_user.id, payload.week_number
        )
        if existing_checkin:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=f"A weekly check-in for Week {payload.week_number} has already been submitted.",
            )
        milestones = db.list_milestones(project_id)
        tasks = [t for m in milestones for t in m.get("tasks", [])]
        metrics = compute_project_progress(milestones, tasks)

        ai_feedback = run_checkin_analysis(
            gemini=gemini,
            project_context={
                "title": project.get("title"),
                "domain": project.get("domain"),
                "duration_weeks": project.get("duration_weeks"),
                "status": project.get("status"),
            },
            milestones=milestones,
            progress_metrics=metrics,
            checkin_payload=payload.model_dump(),
        )

        adjustment_needed = ai_feedback.plan_adjustment.adjustment_needed
        checkin_row = db.create_weekly_checkin(
            {
                "project_id": project_id,
                "student_id": current_user.id,
                "week_number": payload.week_number,
                "tasks_completed": payload.tasks_completed.strip(),
                "current_progress": payload.current_progress.strip(),
                "challenges_faced": payload.challenges_faced.strip(),
                "tasks_pending": payload.tasks_pending.strip(),
                "help_required": payload.help_required.strip(),
                "is_delayed": payload.is_delayed,
                "ai_feedback": ai_feedback.model_dump(),
                "pending_plan_adjustment": (
                    ai_feedback.plan_adjustment.model_dump()
                    if adjustment_needed
                    else None
                ),
                "adjustment_status": "pending_approval" if adjustment_needed else "none",
            }
        )

        if payload.is_delayed:
            db.update_project(project_id, {"status": "delayed"})

        db.recalculate_and_record_progress(
            project_id,
            recorded_by=current_user.id,
            week_number=payload.week_number,
            snapshot_note=f"Weekly check-in submitted for Week {payload.week_number}",
        )
        return {"checkin": checkin_row}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("/checkins/{checkin_id}/adjustment")
def respond_to_plan_adjustment(
    project_id: str,
    checkin_id: str,
    payload: PlanAdjustmentDecisionRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        checkin = db.get_weekly_checkin(checkin_id)
        if not checkin or checkin["project_id"] != project_id:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Weekly check-in not found.",
            )
        if checkin.get("adjustment_status") != "pending_approval":
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="This check-in does not have a pending plan adjustment.",
            )

        proposal = checkin.get("pending_plan_adjustment") or {}
        if payload.decision == "approved":
            milestones = db.list_milestones(project_id)
            by_id = {m["id"]: m for m in milestones}
            by_week = {m["week_number"]: m for m in milestones}

            for change in proposal.get("milestone_changes", []):
                target = by_id.get(change.get("milestone_id")) or by_week.get(
                    change.get("week_number")
                )
                if not target:
                    continue
                revised_payload = {
                    "week_number": change.get("new_week_number", target["week_number"]),
                    "title": change.get("title") or target["title"],
                    "due_date": change.get("revised_due_date") or target.get("due_date"),
                    "revised_plan": {
                        "previous_week": target["week_number"],
                        "new_week": change.get("new_week_number", target["week_number"]),
                        "revised_tasks": change.get("revised_tasks", []),
                        "reason": change.get("reason", ""),
                        "student_note": payload.student_note,
                    },
                    "is_revised": True,
                }
                db.update_milestone(
                    target["id"],
                    {
                        "week_number": revised_payload["week_number"],
                        "title": revised_payload["title"],
                        "due_date": revised_payload["due_date"],
                        "revised_plan": revised_payload["revised_plan"],
                        "is_revised": True,
                    },
                )

        updated_checkin = db.update_weekly_checkin(
            checkin_id,
            {"adjustment_status": payload.decision},
        )
        progress = db.recalculate_and_record_progress(
            project_id,
            recorded_by=current_user.id,
            week_number=checkin.get("week_number"),
            snapshot_note=f"Plan adjustment {payload.decision} by student",
        )
        return {
            "checkin": updated_checkin,
            "milestones": db.list_milestones(project_id),
            "progress": progress,
        }
    except Exception as exc:
        raise handle_service_error(exc) from exc
