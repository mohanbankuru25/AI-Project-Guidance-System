from typing import List, Literal, Optional
from pydantic import BaseModel, Field


class FacultyAssignProjectRequest(BaseModel):
    project_id: str


class FacultyReviewRequest(BaseModel):
    milestone_id: Optional[str] = None
    review_type: Literal["feedback", "approval", "change_request", "health_review"] = "feedback"
    decision: Literal["approved", "changes_requested", "commented"] = "commented"
    comment: str = Field(..., min_length=2, max_length=3000)


class ProjectHealthSummaryOutput(BaseModel):
    overall_status: Literal["On Track", "Needs Attention", "At Risk", "Completed"]
    progress_percentage: float = Field(..., ge=0, le=100)
    completed_milestones: int
    pending_milestones: int
    identified_risks_summary: List[str] = Field(default_factory=list)
    delay_analysis: str
    recommended_faculty_actions: List[str] = Field(..., min_length=1)
    executive_summary: str
