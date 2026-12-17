
from typing import Literal, Optional
import re

from pydantic import BaseModel, Field, field_validator


class AuthUserSummary(BaseModel):
    id: str
    email: str
    full_name: str
    role: Literal["student", "faculty", "admin"]
    profile_completed: bool = False
    college_name: Optional[str] = None
    department: Optional[str] = None
    username: Optional[str] = None


class UsernameLoginRequest(BaseModel):
    username: str = Field(min_length=3, max_length=20)
    password: str = Field(min_length=1, max_length=128)

    @field_validator("username")
    @classmethod
    def validate_username(cls, value: str) -> str:
        value = value.strip().lower()

        if not re.fullmatch(r"[a-z0-9_]{3,20}", value):
            raise ValueError(
                "Username must contain 3-20 lowercase letters, "
                "numbers or underscores."
            )

        return value


class UsernameLoginResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: Optional[int] = None


class UsernameRegisterRequest(BaseModel):
    full_name: str = Field(min_length=2, max_length=100)
    username: str = Field(min_length=3, max_length=20)
    password: str = Field(min_length=8, max_length=128)

    @field_validator("full_name")
    @classmethod
    def validate_full_name(cls, value: str) -> str:
        value = value.strip()
        if len(value) < 2:
            raise ValueError("Full name must contain at least 2 characters.")
        return value

    @field_validator("username")
    @classmethod
    def validate_username(cls, value: str) -> str:
        value = value.strip().lower()

        if not re.fullmatch(r"[a-z0-9_]{3,20}", value):
            raise ValueError(
                "Username must contain 3-20 lowercase letters, "
                "numbers or underscores."
            )

        return value
