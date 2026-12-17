from fastapi import APIRouter, Depends

from app.api.dependencies import handle_service_error
from app.core.security import AuthenticatedUser, get_current_user
from app.schemas.profile import ProfileResponse, ProfileUpdateRequest
from app.services.supabase_service import SupabaseService, get_supabase_service

router = APIRouter(prefix="/api/profiles", tags=["Profiles"])


@router.get("/me", response_model=ProfileResponse)
def get_my_profile(
    current_user: AuthenticatedUser = Depends(get_current_user),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        profile = db.get_profile(current_user.id) or {
            "id": current_user.id,
            "full_name": current_user.full_name,
            "email": current_user.email,
            "role": current_user.role,
            "profile_completed": False,
        }
        skills = db.get_student_skills(current_user.id) or {}
        return ProfileResponse(
            id=current_user.id,
            full_name=profile.get("full_name", current_user.full_name),
            email=profile.get("email", current_user.email),
            role=profile.get("role", current_user.role),
            college_name=profile.get("college_name"),
            department=profile.get("department"),
            degree=profile.get("degree"),
            year_of_study=profile.get("year_of_study"),
            previous_project_experience=profile.get("previous_project_experience"),
            preferred_project_domain=profile.get("preferred_project_domain"),
            bio=profile.get("bio"),
            profile_completed=bool(profile.get("profile_completed", False)),
            technical_skills=skills.get("technical_skills", []),
            programming_languages=skills.get("programming_languages", []),
            areas_of_interest=skills.get("areas_of_interest", []),
            tools_and_frameworks=skills.get("tools_and_frameworks", []),
            experience_level=skills.get("experience_level", "beginner"),
            created_at=profile.get("created_at"),
            updated_at=profile.get("updated_at"),
        )
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.put("/me", response_model=ProfileResponse)
def update_my_profile(
    payload: ProfileUpdateRequest,
    current_user: AuthenticatedUser = Depends(get_current_user),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        profile_data = {
            "full_name": payload.full_name.strip(),
            "college_name": payload.college_name.strip(),
            "department": payload.department.strip(),
            "degree": payload.degree.strip(),
            "year_of_study": payload.year_of_study.strip(),
            "previous_project_experience": payload.previous_project_experience.strip(),
            "preferred_project_domain": payload.preferred_project_domain.strip(),
            "bio": payload.bio.strip(),
        }
        skills_data = {
            "technical_skills": [s.strip() for s in payload.technical_skills if s.strip()],
            "programming_languages": [s.strip() for s in payload.programming_languages if s.strip()],
            "areas_of_interest": [s.strip() for s in payload.areas_of_interest if s.strip()],
            "tools_and_frameworks": [s.strip() for s in payload.tools_and_frameworks if s.strip()],
            "experience_level": payload.experience_level,
        }
        merged = db.upsert_profile_and_skills(
            current_user.id, profile_data, skills_data
        )
        return ProfileResponse(
            id=current_user.id,
            full_name=merged.get("full_name", payload.full_name),
            email=merged.get("email", current_user.email),
            role=merged.get("role", current_user.role),
            college_name=merged.get("college_name"),
            department=merged.get("department"),
            degree=merged.get("degree"),
            year_of_study=merged.get("year_of_study"),
            previous_project_experience=merged.get("previous_project_experience"),
            preferred_project_domain=merged.get("preferred_project_domain"),
            bio=merged.get("bio"),
            profile_completed=bool(merged.get("profile_completed", False)),
            technical_skills=merged.get("technical_skills", []),
            programming_languages=merged.get("programming_languages", []),
            areas_of_interest=merged.get("areas_of_interest", []),
            tools_and_frameworks=merged.get("tools_and_frameworks", []),
            experience_level=merged.get("experience_level", payload.experience_level),
            created_at=merged.get("created_at"),
            updated_at=merged.get("updated_at"),
        )
    except Exception as exc:
        raise handle_service_error(exc) from exc
