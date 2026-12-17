from typing import Any, Dict, List, Literal, Optional
from pydantic import BaseModel, Field


class AssessmentQuestionAnswer(BaseModel):
    question_id: str
    category: Literal["technical_knowledge", "programming_skills", "subject_knowledge", "experience"]
    question: str
    answer: str
    self_rating: int = Field(..., ge=1, le=5)


class SkillAssessmentSubmission(BaseModel):
    answers: List[AssessmentQuestionAnswer] = Field(..., min_length=3)
    preferred_learning_style: Optional[str] = None
    weekly_available_hours: int = Field(default=10, ge=1, le=60)


class SkillAssessmentAIAnalysis(BaseModel):
    technical_knowledge_score: float = Field(..., ge=0, le=100)
    programming_skill_score: float = Field(..., ge=0, le=100)
    subject_knowledge_score: float = Field(..., ge=0, le=100)
    overall_score: float = Field(..., ge=0, le=100)
    experience_level: Literal["beginner", "intermediate", "advanced"]
    strengths: List[str] = Field(default_factory=list)
    learning_requirements: List[str] = Field(default_factory=list)
    ai_summary: str


class SkillAssessmentRecord(BaseModel):
    id: str
    user_id: str
    responses: Dict[str, Any]
    technical_knowledge_score: float
    programming_skill_score: float
    subject_knowledge_score: float
    overall_score: float
    experience_level: str
    strengths: List[str]
    learning_requirements: List[str]
    ai_summary: Optional[str] = None
    created_at: Optional[str] = None
