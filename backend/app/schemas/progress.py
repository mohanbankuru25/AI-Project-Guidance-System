from typing import Any, Dict, List, Literal, Optional
from pydantic import BaseModel, Field


class RiskItemOutput(BaseModel):
    category: Literal[
        "Technical Challenges",
        "Skill Gap",
        "Development Delay",
        "Technology Limitation",
        "Resource Constraint",
        "Scope Change",
    ]
    risk_description: str
    probability: Literal["Low", "Medium", "High"]
    impact: Literal["Low", "Medium", "High", "Critical"]
    risk_level: Literal["Low", "Medium", "High", "Critical"]
    mitigation_strategy: str
    recommended_action: str


class RiskAssessmentAgentOutput(BaseModel):
    overall_risk_level: Literal["Low", "Medium", "High", "Critical"]
    risks: List[RiskItemOutput] = Field(..., min_length=2)
    summary: str


class RiskStatusUpdateRequest(BaseModel):
    status: Literal["open", "mitigating", "resolved"]


class WeeklyCheckinRequest(BaseModel):
    week_number: int = Field(..., ge=1, le=52)
    tasks_completed: str = Field(..., min_length=3, max_length=3000)
    current_progress: str = Field(..., min_length=3, max_length=3000)
    challenges_faced: str = Field(default="", max_length=3000)
    tasks_pending: str = Field(..., min_length=3, max_length=3000)
    help_required: str = Field(default="", max_length=2000)
    is_delayed: bool = False


class PlanAdjustmentMilestoneChange(BaseModel):
    milestone_id: Optional[str] = None
    week_number: int = Field(..., ge=1, le=52)
    new_week_number: int = Field(..., ge=1, le=52)
    title: str
    revised_tasks: List[str] = Field(default_factory=list)
    revised_due_date: Optional[str] = None
    reason: str


class PlanAdjustmentProposal(BaseModel):
    adjustment_needed: bool
    impact_analysis: str
    revised_timeline_summary: str
    milestone_changes: List[PlanAdjustmentMilestoneChange] = Field(default_factory=list)
    additional_learning_activities: List[str] = Field(default_factory=list)
    requires_student_approval: bool = True


class CheckinAIFeedback(BaseModel):
    progress_assessment: str
    feedback_summary: str
    actionable_next_steps: List[str] = Field(default_factory=list)
    blocker_resolutions: List[str] = Field(default_factory=list)
    plan_adjustment: PlanAdjustmentProposal


class PlanAdjustmentDecisionRequest(BaseModel):
    decision: Literal["approved", "rejected"]
    student_note: Optional[str] = None
