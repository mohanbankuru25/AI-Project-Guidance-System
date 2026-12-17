from fastapi import APIRouter, Depends, Query

from app.agents.skill_assessment_agent import evaluate_skill_assessment
from app.api.dependencies import handle_service_error
from app.core.security import AuthenticatedUser, require_student
from app.schemas.assessment import SkillAssessmentSubmission
from app.services.gemini_service import GeminiService, get_gemini_service
from app.services.supabase_service import SupabaseService, get_supabase_service

router = APIRouter(prefix="/api/assessments", tags=["Skill Assessments"])

ASSESSMENT_QUESTIONS = [
    {
        "question_id": "tech_architecture",
        "category": "technical_knowledge",
        "question": "Explain how frontend, backend REST APIs, and relational databases interact in a web application, and how authentication tokens secure requests.",
    },
    {
        "question_id": "prog_problem_solving",
        "category": "programming_skills",
        "question": "Describe your strongest programming language, how you structure modules/functions, and how you debug a failing API or data pipeline.",
    },
    {
        "question_id": "subject_domain",
        "category": "subject_knowledge",
        "question": "What core computer science or domain concepts (data modeling, testing, AI/ML evaluation, or security) are you comfortable applying in a project?",
    },
    {
        "question_id": "experience_workflow",
        "category": "experience",
        "question": "Describe any previous academic or personal project you built, the tools/Git workflow you used, and what you want to learn next.",
    },
]


@router.get("/questions")
def get_assessment_questions(
    current_user: AuthenticatedUser = Depends(require_student),
):
    return {"questions": ASSESSMENT_QUESTIONS}


@router.get("")
def list_my_assessments(
    limit: int = Query(default=25, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        return {"assessments": db.list_skill_assessments(current_user.id, limit=limit, offset=offset)}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("", status_code=201)
def submit_skill_assessment(
    payload: SkillAssessmentSubmission,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
    gemini: GeminiService = Depends(get_gemini_service),
):
    try:
        skills = db.get_student_skills(current_user.id)
        analysis = evaluate_skill_assessment(gemini, payload, skills)

        record = db.create_skill_assessment(
            current_user.id,
            {
                "responses": {
                    "answers": [a.model_dump() for a in payload.answers],
                    "preferred_learning_style": payload.preferred_learning_style,
                    "weekly_available_hours": payload.weekly_available_hours,
                },
                "technical_knowledge_score": analysis.technical_knowledge_score,
                "programming_skill_score": analysis.programming_skill_score,
                "subject_knowledge_score": analysis.subject_knowledge_score,
                "overall_score": analysis.overall_score,
                "experience_level": analysis.experience_level,
                "strengths": analysis.strengths,
                "learning_requirements": analysis.learning_requirements,
                "ai_summary": analysis.ai_summary,
            },
        )
        return {"assessment": record}
    except Exception as exc:
        raise handle_service_error(exc) from exc
