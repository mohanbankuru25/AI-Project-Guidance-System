from typing import List, Literal, Optional
from pydantic import BaseModel, Field


class MilestoneCreateRequest(BaseModel):
    week_number: int = Field(..., ge=1, le=52)
    title: str = Field(..., min_length=2, max_length=200)
    description: Optional[str] = None
    expected_deliverables: List[str] = Field(default_factory=list)
    estimated_hours: float = Field(default=10.0, ge=1, le=100)
    dependencies: List[str] = Field(default_factory=list)
    completion_criteria: str = Field(..., min_length=3, max_length=1000)
    due_date: Optional[str] = None


class MilestoneUpdateRequest(BaseModel):
    week_number: Optional[int] = Field(default=None, ge=1, le=52)
    title: Optional[str] = Field(default=None, min_length=2, max_length=200)
    description: Optional[str] = None
    expected_deliverables: Optional[List[str]] = None
    estimated_hours: Optional[float] = Field(default=None, ge=1, le=100)
    dependencies: Optional[List[str]] = None
    completion_criteria: Optional[str] = None
    status: Optional[Literal["pending", "in_progress", "completed", "delayed"]] = None
    due_date: Optional[str] = None


class TaskCreateRequest(BaseModel):
    title: str = Field(..., min_length=2, max_length=200)
    description: Optional[str] = None
    estimated_hours: float = Field(default=2.0, ge=0.5, le=40)
    due_date: Optional[str] = None


class TaskUpdateRequest(BaseModel):
    title: Optional[str] = Field(default=None, min_length=2, max_length=200)
    description: Optional[str] = None
    estimated_hours: Optional[float] = Field(default=None, ge=0.5, le=40)
    status: Optional[Literal["pending", "in_progress", "completed", "delayed"]] = None
    is_completed: Optional[bool] = None
    due_date: Optional[str] = None
