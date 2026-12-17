from typing import Any, Dict, List, Literal, Optional
from pydantic import BaseModel, Field


class ProjectCreateRequest(BaseModel):
    title: str = Field(..., min_length=3, max_length=200)
    description: str = Field(..., min_length=15, max_length=4000)
    problem_statement: Optional[str] = Field(default=None, max_length=2000)
    domain: str = Field(..., min_length=2, max_length=120)
    preferred_technologies: List[str] = Field(default_factory=list)
    duration_weeks: int = Field(..., ge=1, le=52)
    expected_outcomes: str = Field(..., min_length=10, max_length=2000)
    trigger_ai_workflow: bool = True


class FeasibilityRubricBreakdown(BaseModel):
    technical_clarity_score: float = Field(..., ge=0, le=25)
    skill_alignment_score: float = Field(..., ge=0, le=25)
    timeline_realism_score: float = Field(..., ge=0, le=25)
    resource_availability_score: float = Field(..., ge=0, le=25)
    scoring_notes: str


class SkillAnalysisOutput(BaseModel):
    student_readiness_level: Literal["Beginner", "Intermediate", "Advanced"]
    matching_skills: List[str] = Field(default_factory=list)
    skill_gaps: List[str] = Field(default_factory=list)
    recommended_prep_topics: List[str] = Field(default_factory=list)
    summary: str


class FeasibilityAgentOutput(BaseModel):
    feasibility_score: float = Field(..., ge=0, le=100)
    complexity_level: Literal["Low", "Medium", "High", "Very High"]
    rubric_breakdown: FeasibilityRubricBreakdown
    estimated_development_time: str
    resource_requirements: List[str] = Field(..., min_length=1)
    strengths: List[str] = Field(..., min_length=1)
    limitations: List[str] = Field(..., min_length=1)
    potential_challenges: List[str] = Field(..., min_length=1)
    recommendations: List[str] = Field(..., min_length=1)
    explanation: str


class ProjectModuleItem(BaseModel):
    name: str
    description: str
    key_responsibilities: List[str] = Field(default_factory=list)


class ScopeAgentOutput(BaseModel):
    objectives: List[str] = Field(..., min_length=2)
    problem_statement: str
    functional_requirements: List[str] = Field(..., min_length=3)
    non_functional_requirements: List[str] = Field(..., min_length=2)
    main_modules: List[ProjectModuleItem] = Field(..., min_length=2)
    expected_deliverables: List[str] = Field(..., min_length=2)
    project_limitations: List[str] = Field(..., min_length=1)
    future_enhancements: List[str] = Field(..., min_length=1)


class TechChoice(BaseModel):
    name: str
    category: str
    reason: str
    fit_with_student_skills: str
    time_to_learn: str


class TechnologyAgentOutput(BaseModel):
    frontend: List[TechChoice] = Field(..., min_length=1)
    backend: List[TechChoice] = Field(..., min_length=1)
    database: List[TechChoice] = Field(..., min_length=1)
    ai_ml: List[TechChoice] = Field(default_factory=list)
    deployment: List[TechChoice] = Field(..., min_length=1)
    overall_rationale: str


class TimelineTaskItem(BaseModel):
    title: str
    description: str
    estimated_hours: float = Field(..., ge=0.5, le=40)


class TimelineMilestoneItem(BaseModel):
    week_number: int = Field(..., ge=1, le=52)
    title: str
    description: str
    tasks: List[TimelineTaskItem] = Field(..., min_length=1)
    expected_deliverables: List[str] = Field(..., min_length=1)
    estimated_hours: float = Field(..., ge=1, le=80)
    dependencies: List[str] = Field(default_factory=list)
    completion_criteria: str


class TimelineAgentOutput(BaseModel):
    total_weeks: int = Field(..., ge=1, le=52)
    milestones: List[TimelineMilestoneItem] = Field(..., min_length=1)
    planning_notes: str


class ProjectStatusUpdateRequest(BaseModel):
    status: Literal["draft", "submitted", "planned", "in_progress", "delayed", "completed", "archived"]
