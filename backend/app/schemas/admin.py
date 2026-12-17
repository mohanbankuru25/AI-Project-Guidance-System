from typing import Literal
from pydantic import BaseModel


class AdminRoleUpdateRequest(BaseModel):
    role: Literal["student", "faculty", "admin"]


class AdminAssignmentRequest(BaseModel):
    faculty_id: str
    project_id: str
