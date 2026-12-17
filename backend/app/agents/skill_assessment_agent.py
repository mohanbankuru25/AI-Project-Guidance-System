import json
from typing import Any, Dict

from app.schemas.assessment import SkillAssessmentAIAnalysis, SkillAssessmentSubmission
from app.services.gemini_service import GeminiService


SKILL_ASSESSMENT_SYSTEM_PROMPT = """
You are an academic engineering skill evaluator.
Evaluate a student's skill assessment answers objectively using a strict rubric:
- technical_knowledge_score (0-100): architecture, databases, APIs, SDLC, debugging understanding.
- programming_skill_score (0-100): coding fluency, problem solving, data structures, implementation readiness.
- subject_knowledge_score (0-100): domain concepts, testing, security, deployment awareness.
- overall_score (0-100): weighted average of the three scores (0.35*technical + 0.40*programming + 0.25*subject).
- experience_level: 'beginner' (<50), 'intermediate' (50-77), or 'advanced' (>=78).
- strengths: concrete observed strengths from their answers.
- learning_requirements: specific, actionable topics they should learn before or during their project.
- ai_summary: concise, encouraging, honest 2-3 sentence summary explaining the score and readiness.
Do NOT invent skills the student did not demonstrate. Return strict JSON matching the schema.
""".strip()


def evaluate_skill_assessment(
    gemini: GeminiService,
    submission: SkillAssessmentSubmission,
    student_skills: Dict[str, Any] | None = None,
) -> SkillAssessmentAIAnalysis:
    sanitized_context = {
        "declared_technical_skills": (student_skills or {}).get("technical_skills", []),
        "declared_programming_languages": (student_skills or {}).get("programming_languages", []),
        "declared_areas_of_interest": (student_skills or {}).get("areas_of_interest", []),
        "weekly_available_hours": submission.weekly_available_hours,
        "preferred_learning_style": submission.preferred_learning_style or "balanced",
        "assessment_answers": [a.model_dump() for a in submission.answers],
    }

    prompt = (
        "Evaluate the following anonymized student skill assessment submission:\n"
        f"{json.dumps(sanitized_context, indent=2)}"
    )

    return gemini.generate_structured(
        system_instruction=SKILL_ASSESSMENT_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=SkillAssessmentAIAnalysis,
        temperature=0.15,
    )
