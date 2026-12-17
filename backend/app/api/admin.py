
import logging

from fastapi import APIRouter, Depends, HTTPException, Query, status

from app.api.dependencies import handle_service_error
from app.core.security import AuthenticatedUser, require_admin
from app.schemas.admin import (
    AdminAssignmentRequest,
    AdminRoleUpdateRequest,
)
from app.services.supabase_service import (
    SupabaseService,
    get_supabase_service,
)

logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/api/admin",
    tags=["Admin Governance"],
)


@router.get("/overview")
def get_admin_overview(
    limit: int = Query(default=100, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    current_user: AuthenticatedUser = Depends(require_admin),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        logger.info(
            "Admin overview requested by user_id=%s",
            current_user.id,
        )

        users = db.list_all_profiles(
            limit=limit,
            offset=offset,
        )

        projects = db.list_all_projects(
            limit=limit,
            offset=offset,
        )

        assignments = db.list_all_assignments(
            limit=limit,
            offset=offset,
        )

        profiles_map = {
            user["id"]: user
            for user in users
        }

        missing_ids = set()

        for project in projects:
            student_id = project.get("student_id")
            if student_id and student_id not in profiles_map:
                missing_ids.add(student_id)

        for assignment in assignments:
            faculty_id = assignment.get("faculty_id")
            student_id = assignment.get("student_id")

            if faculty_id and faculty_id not in profiles_map:
                missing_ids.add(faculty_id)

            if student_id and student_id not in profiles_map:
                missing_ids.add(student_id)

        if missing_ids:
            additional_profiles = db.get_profiles_by_ids(
                list(missing_ids)
            )

            profiles_map.update(additional_profiles)

        project_results = []

        for project in projects:
            student = profiles_map.get(
                project.get("student_id"), {}
            )

            project_results.append({
                **project,
                "student_name": student.get(
                    "full_name", "Student"
                ),
                "student_email": student.get(
                    "email", ""
                ),
            })

        assignment_results = []

        for assignment in assignments:
            faculty = profiles_map.get(
                assignment.get("faculty_id"), {}
            )

            student = profiles_map.get(
                assignment.get("student_id"), {}
            )

            assignment_results.append({
                **assignment,
                "faculty_name": faculty.get(
                    "full_name", "Faculty"
                ),
                "student_name": student.get(
                    "full_name", "Student"
                ),
            })

        logger.info(
            "Admin overview loaded: users=%s projects=%s assignments=%s",
            len(users),
            len(projects),
            len(assignments),
        )

        return {
            "users": users,
            "projects": project_results,
            "assignments": assignment_results,
        }

    except HTTPException:
        raise

    except Exception as exc:
        logger.exception(
            "Failed to load Admin overview for user_id=%s",
            current_user.id,
        )
        raise handle_service_error(exc) from exc


@router.patch("/users/{user_id}/role")
def update_user_role(
    user_id: str,
    payload: AdminRoleUpdateRequest,
    current_user: AuthenticatedUser = Depends(require_admin),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        if (
            user_id == current_user.id
            and payload.role != "admin"
        ):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=(
                    "Administrators cannot downgrade their "
                    "own active admin role."
                ),
            )

        updated = db.update_user_role(
            user_id,
            payload.role,
        )

        if not updated:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="User profile not found.",
            )

        logger.info(
            "Admin %s updated role for user %s",
            current_user.id,
            user_id,
        )

        return {"user": updated}

    except HTTPException:
        raise

    except Exception as exc:
        logger.exception(
            "Failed to update role for user_id=%s",
            user_id,
        )
        raise handle_service_error(exc) from exc


@router.post("/assignments", status_code=status.HTTP_201_CREATED)
def create_faculty_assignment(
    payload: AdminAssignmentRequest,
    current_user: AuthenticatedUser = Depends(require_admin),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        assignment = db.assign_faculty_to_project(
            faculty_id=payload.faculty_id,
            project_id=payload.project_id,
            assigned_by=current_user.id,
        )

        logger.info(
            "Admin %s assigned faculty %s to project %s",
            current_user.id,
            payload.faculty_id,
            payload.project_id,
        )

        return {"assignment": assignment}

    except HTTPException:
        raise

    except Exception as exc:
        logger.exception(
            "Failed to create faculty assignment"
        )
        raise handle_service_error(exc) from exc


@router.delete("/assignments/{assignment_id}")
def remove_faculty_assignment(
    assignment_id: str,
    current_user: AuthenticatedUser = Depends(require_admin),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        deleted = db.delete_faculty_assignment(
            assignment_id
        )

        if not deleted:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Assignment not found.",
            )

        logger.info(
            "Admin %s deleted assignment %s",
            current_user.id,
            assignment_id,
        )

        return {"deleted": True}

    except HTTPException:
        raise

    except Exception as exc:
        logger.exception(
            "Failed to delete assignment_id=%s",
            assignment_id,
        )
        raise handle_service_error(exc) from exc
