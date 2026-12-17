from typing import List, Literal, Optional
from pydantic import BaseModel, Field


class ProfileUpdateRequest(BaseModel):
    full_name: str = Field(..., min_length=2, max_length=120)
    college_name: str = Field(..., min_length=2, max_length=200)
    department: str = Field(..., min_length=2, max_length=120)
    degree: str = Field(..., min_length=2, max_length=120)
    year_of_study: str = Field(..., min_length=1, max_length=60)
    previous_project_experience: str = Field(default="", max_length=2000)
    preferred_project_domain: str = Field(default="", max_length=150)
    bio: str = Field(default="", max_length=1000)
    technical_skills: List[str] = Field(default_factory=list)
    programming_languages: List[str] = Field(default_factory=list)
    areas_of_interest: List[str] = Field(default_factory=list)
    tools_and_frameworks: List[str] = Field(default_factory=list)
    experience_level: Literal["beginner", "intermediate", "advanced"] = "beginner"


class ProfileResponse(BaseModel):
    id: str
    full_name: str
    email: str
    role: Literal["student", "faculty", "admin"]
    college_name: Optional[str] = None
    department: Optional[str] = None
    degree: Optional[str] = None
    year_of_study: Optional[str] = None
    previous_project_experience: Optional[str] = None
    preferred_project_domain: Optional[str] = None
    bio: Optional[str] = None
    profile_completed: bool = False
    technical_skills: List[str] = Field(default_factory=list)
    programming_languages: List[str] = Field(default_factory=list)
    areas_of_interest: List[str] = Field(default_factory=list)
    tools_and_frameworks: List[str] = Field(default_factory=list)
    experience_level: str = "beginner"
    created_at: Optional[str] = None
    updated_at: Optional[str] = None
