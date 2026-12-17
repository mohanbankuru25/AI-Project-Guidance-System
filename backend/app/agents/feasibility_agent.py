import json
from typing import Any, Dict

from app.schemas.project import FeasibilityAgentOutput, SkillAnalysisOutput
from app.services.gemini_service import GeminiService


SKILL_ALIGNMENT_SYSTEM_PROMPT = """
You are an academic project readiness analyst.
Given an anonymized student's skill profile/assessment and a proposed project specification,
analyze how well the student's current skills match the project requirements.
Return strict JSON matching the schema:
- student_readiness_level: Beginner, Intermediate, or Advanced
- matching_skills: skills the student already has that apply directly
- skill_gaps: missing skills or tools needed for the project
- recommended_prep_topics: concise prep topics to close those gaps early
- summary: 2-3 sentence objective explanation
""".strip()


FEASIBILITY_SYSTEM_PROMPT = """
You are a Senior Software Architect and Academic Project Evaluator.
Evaluate the feasibility of a student project using the following mandatory 100-point rubric:
1. technical_clarity_score (0-25): Are problem, domain, and expected outcomes concrete and technically well-defined?
2. skill_alignment_score (0-25): How well do the student's current skills & assessment align with the required stack?
3. timeline_realism_score (0-25): Can the core scope realistically be built and tested within duration_weeks?
4. resource_availability_score (0-25): Are datasets, APIs, compute, and tooling accessible to an academic student?

feasibility_score MUST equal the sum of the 4 rubric scores (0 to 100).
complexity_level MUST be one of: Low, Medium, High, Very High.
Never output arbitrary scores; explain every deduction clearly in rubric_breakdown.scoring_notes and explanation.
Provide concrete strengths, limitations, potential_challenges, recommendations, estimated_development_time, and resource_requirements.
""".strip()


def run_skill_analysis(
    gemini: GeminiService,
    project_context: Dict[str, Any],
    skill_context: Dict[str, Any],
) -> SkillAnalysisOutput:
    prompt = (
        "Analyze skill readiness for this anonymized student and project:\n"
        f"Student Skills & Assessment:\n{json.dumps(skill_context, indent=2)}\n\n"
        f"Project Proposal:\n{json.dumps(project_context, indent=2)}"
    )
    return gemini.generate_structured(
        system_instruction=SKILL_ALIGNMENT_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=SkillAnalysisOutput,
        temperature=0.15,
    )


def run_feasibility_analysis(
    gemini: GeminiService,
    project_context: Dict[str, Any],
    skill_analysis: SkillAnalysisOutput,
) -> FeasibilityAgentOutput:
    prompt = (
        "Perform a rubric-based feasibility analysis:\n"
        f"Project Proposal:\n{json.dumps(project_context, indent=2)}\n\n"
        f"Skill Readiness Analysis:\n{skill_analysis.model_dump_json(indent=2)}"
    )
    result = gemini.generate_structured(
        system_instruction=FEASIBILITY_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=FeasibilityAgentOutput,
        temperature=0.15,
    )
    # Enforce exact rubric sum consistency
    rubric = result.rubric_breakdown
    computed_total = round(
        rubric.technical_clarity_score
        + rubric.skill_alignment_score
        + rubric.timeline_realism_score
        + rubric.resource_availability_score,
        2,
    )
    result.feasibility_score = max(0.0, min(100.0, computed_total))
    return result
