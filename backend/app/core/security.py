from dataclasses import dataclass
from typing import Any, Optional

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jwt import PyJWKClient

from app.core.config import Settings, get_settings
from app.services.supabase_service import SupabaseService, get_supabase_service

bearer_scheme = HTTPBearer(auto_error=False)
_jwk_clients: dict[str, PyJWKClient] = {}


@dataclass
class AuthenticatedUser:
    """Verified user identity extracted from a validated Supabase JWT and DB profile."""

    id: str
    email: str
    role: str
    full_name: str
    raw_claims: dict[str, Any]


def _get_jwk_client(jwks_url: str) -> PyJWKClient:
    if jwks_url not in _jwk_clients:
        _jwk_clients[jwks_url] = PyJWKClient(
            jwks_url,
            cache_keys=True,
            timeout=10,
        )
    return _jwk_clients[jwks_url]


def verify_supabase_token(token: str, settings: Settings) -> dict[str, Any]:
    """Verify Supabase JWT signature, expiration, audience, and issuer."""
    if not token:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Missing authentication token.",
        )

    issuer = settings.jwt_issuer or None
    decode_options = {
        "verify_aud": True,
        "verify_exp": True,
        "verify_iss": bool(issuer),
    }

    try:
        unverified_header = jwt.get_unverified_header(token)
        alg = unverified_header.get("alg", "HS256")

        if alg.startswith("HS"):
            if not settings.supabase_jwt_secret:
                raise HTTPException(
                    status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                    detail="SUPABASE_JWT_SECRET is not configured on the server.",
                )
            return jwt.decode(
                token,
                settings.supabase_jwt_secret,
                algorithms=[alg],
                audience="authenticated",
                issuer=issuer,
                options=decode_options,
            )

        jwks_url = settings.effective_jwks_url
        if not jwks_url:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail="SUPABASE_URL or SUPABASE_JWKS_URL must be configured for JWT verification.",
            )

        jwk_client = _get_jwk_client(jwks_url)
        signing_key = jwk_client.get_signing_key_from_jwt(token)
        return jwt.decode(
            token,
            signing_key.key,
            algorithms=[alg],
            audience="authenticated",
            issuer=issuer,
            options=decode_options,
        )

    except HTTPException:
        raise
    except jwt.ExpiredSignatureError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication token has expired.",
        ) from exc
    except jwt.InvalidIssuerError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication token issuer is invalid.",
        ) from exc
    except jwt.InvalidAudienceError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication token audience is invalid.",
        ) from exc
    except jwt.InvalidTokenError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication token.",
        ) from exc
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token verification failed.",
        ) from exc


def get_current_user(
    credentials: Optional[HTTPAuthorizationCredentials] = Depends(bearer_scheme),
    settings: Settings = Depends(get_settings),
    db_service: SupabaseService = Depends(get_supabase_service),
) -> AuthenticatedUser:
    """
    FastAPI dependency verifying the Supabase JWT and resolving the authoritative role
    strictly from the database `profiles` table (never from user-editable JWT metadata).
    """
    if credentials is None or not credentials.credentials:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authorization header with Bearer token is required.",
        )

    claims = verify_supabase_token(credentials.credentials, settings)
    user_id = claims.get("sub")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token does not contain a valid subject (sub).",
        )

    user_meta = claims.get("user_metadata") or {}
    email = claims.get("email") or ""
    full_name = (user_meta.get("full_name") or email.split("@")[0] or "User").strip()

    profile = db_service.get_profile(user_id)
    if profile is None:
        # New accounts ALWAYS start as 'student'; never honor user_metadata.role.
        profile = db_service.ensure_profile(
            user_id=user_id,
            email=email,
            full_name=full_name,
        )

    db_role = profile.get("role") or "student"
    if db_role not in ("student", "faculty", "admin"):
        db_role = "student"

    return AuthenticatedUser(
        id=user_id,
        email=profile.get("email") or email,
        role=db_role,
        full_name=profile.get("full_name") or full_name,
        raw_claims=claims,
    )


def require_student(
    current_user: AuthenticatedUser = Depends(get_current_user),
) -> AuthenticatedUser:
    if current_user.role != "student":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This endpoint is restricted to student accounts.",
        )
    return current_user


def require_faculty(
    current_user: AuthenticatedUser = Depends(get_current_user),
) -> AuthenticatedUser:
    if current_user.role not in ("faculty", "admin"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This endpoint is restricted to faculty accounts.",
        )
    return current_user


def require_admin(
    current_user: AuthenticatedUser = Depends(get_current_user),
) -> AuthenticatedUser:
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This endpoint is restricted to administrator accounts.",
        )
    return current_user
