import json
from typing import Any, Dict, List

from app.schemas.progress import RiskAssessmentAgentOutput
from app.services.gemini_service import GeminiService


RISK_SYSTEM_PROMPT = """
You are a Senior Technical Risk Manager evaluating an academic software project.
Identify realistic, project-specific risks across categories:
- Technical Challenges
- Skill Gap
- Development Delay
- Technology Limitation
- Resource Constraint
- Scope Change

For each risk provide:
- category (exact match to one of the 6 categories above)
- risk_description
- probability: Low | Medium | High
- impact: Low | Medium | High | Critical
- risk_level: Low | Medium | High | Critical
- mitigation_strategy
- recommended_action

Also provide overall_risk_level and a concise summary grounded strictly in the provided project data.
Return strict JSON matching the schema.
""".strip()


def run_risk_assessment(
    *,
    gemini: GeminiService,
    project_context: Dict[str, Any],
    skill_context: Dict[str, Any],
    feasibility: Dict[str, Any] | None = None,
    milestones: List[Dict[str, Any]] | None = None,
    recent_checkins: List[Dict[str, Any]] | None = None,
) -> RiskAssessmentAgentOutput:
    payload = {
        "project": project_context,
        "student_skills": skill_context,
        "feasibility_findings": feasibility or {},
        "milestones": milestones or [],
        "recent_checkins": recent_checkins or [],
    }
    prompt = (
        "Assess technical, schedule, skill, and resource risks for this project:\n"
        f"{json.dumps(payload, indent=2)}"
    )
    return gemini.generate_structured(
        system_instruction=RISK_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=RiskAssessmentAgentOutput,
        temperature=0.2,
    )
