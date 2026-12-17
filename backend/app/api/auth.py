
import logging
import re

import httpx
from fastapi import APIRouter, Depends, HTTPException, status

from app.core.config import Settings, get_settings
from app.core.security import AuthenticatedUser, get_current_user
from app.schemas.auth import (
    AuthUserSummary,
    UsernameLoginRequest,
    UsernameLoginResponse,
    UsernameRegisterRequest,
)
from app.services.supabase_service import (
    SupabaseService,
    get_supabase_service,
)

router = APIRouter(prefix="/api/auth", tags=["Authentication"])
logger = logging.getLogger(__name__)


@router.post("/register", status_code=status.HTTP_201_CREATED)
def username_register(
    payload: UsernameRegisterRequest,
    db: SupabaseService = Depends(get_supabase_service),
    settings: Settings = Depends(get_settings),
):
    username = payload.username.strip().lower()
    full_name = payload.full_name.strip()

    if not re.fullmatch(r"[a-z0-9_]{3,20}", username):
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Invalid username format.",
        )

    if not settings.supabase_service_role_key:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Registration service is not configured.",
        )

    # Check for an existing username.
    existing_profile = db.get_profile_by_username(username)

    if existing_profile:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="This username is already taken.",
        )

    # Internal email: never displayed to the user.
    internal_email = f"{username}@accounts.projectmentor.invalid"

    try:
        result = db.client.auth.admin.create_user({
            "email": internal_email,
            "password": payload.password,
            "email_confirm": True,
            "user_metadata": {
                "full_name": full_name,
                "username": username,
            },
        })

        if not result or not result.user:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail="Unable to create account.",
            )

        return {
            "message": "Registration successful. You can now log in.",
            "username": username,
            "user_id": str(result.user.id),
        }

    except HTTPException:
        raise

    except Exception:
        logger.exception("Username registration failed")

        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Unable to complete registration. Please try again.",
        )


@router.post(
    "/login",
    response_model=UsernameLoginResponse,
)
async def username_login(
    payload: UsernameLoginRequest,
    db: SupabaseService = Depends(get_supabase_service),
    settings: Settings = Depends(get_settings),
):
    username = payload.username.strip().lower()

    profile = db.get_profile_by_username(username)

    if not profile or not profile.get("email"):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid username or password.",
        )

    if not settings.supabase_url or not settings.supabase_anon_key:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Authentication service is not configured.",
        )

    auth_url = (
        f"{settings.supabase_url.rstrip('/')}"
        "/auth/v1/token?grant_type=password"
    )

    headers = {
        "apikey": settings.supabase_anon_key,
        "Content-Type": "application/json",
    }

    body = {
        "email": profile["email"],
        "password": payload.password,
    }

    try:
        async with httpx.AsyncClient(timeout=20.0) as client:
            response = await client.post(
                auth_url,
                headers=headers,
                json=body,
            )

        if response.status_code == 429:
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Too many login attempts. Please try again later.",
            )

        if response.status_code in (400, 401, 403):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid username or password.",
            )

        response.raise_for_status()
        auth_data = response.json()

        return UsernameLoginResponse(
            access_token=auth_data["access_token"],
            refresh_token=auth_data["refresh_token"],
            token_type=auth_data.get("token_type", "bearer"),
            expires_in=auth_data.get("expires_in"),
        )

    except HTTPException:
        raise

    except (httpx.HTTPError, KeyError, ValueError):
        logger.exception("Username login failed")

        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Unable to complete login. Please try again.",
        )


@router.get("/me", response_model=AuthUserSummary)
def get_me(
    current_user: AuthenticatedUser = Depends(get_current_user),
    db: SupabaseService = Depends(get_supabase_service),
):
    profile = db.get_profile(current_user.id) or {}

    return AuthUserSummary(
        id=current_user.id,
        email=current_user.email,
        full_name=profile.get("full_name") or current_user.full_name,
        role=profile.get("role") or current_user.role,
        profile_completed=bool(
            profile.get("profile_completed", False)
        ),
        college_name=profile.get("college_name"),
        department=profile.get("department"),
        username=profile.get("username"),
    )
