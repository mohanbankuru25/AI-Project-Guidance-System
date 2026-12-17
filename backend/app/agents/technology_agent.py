import json
from typing import Any, Dict

from app.schemas.project import ScopeAgentOutput, SkillAnalysisOutput, TechnologyAgentOutput
from app.services.gemini_service import GeminiService


TECH_SYSTEM_PROMPT = """
You are a Principal Solutions Architect recommending a practical technology stack for an academic project.
Recommend technologies across:
- frontend
- backend
- database
- ai_ml (include entries only if relevant to the project, otherwise empty list [])
- deployment

For EVERY technology choice, provide:
- name
- category
- reason (why it fits the project's functional & non-functional requirements)
- fit_with_student_skills (explicitly reference the student's existing skills or learning curve)
- time_to_learn (realistic estimate considering project duration_weeks)

Include an overall_rationale explaining how the full stack integrates cleanly within the student's timeline.
Return strict JSON matching the schema.
""".strip()


def run_technology_recommendation(
    gemini: GeminiService,
    project_context: Dict[str, Any],
    skill_context: Dict[str, Any],
    skill_analysis: SkillAnalysisOutput,
    scope: ScopeAgentOutput,
) -> TechnologyAgentOutput:
    prompt = (
        "Recommend a tailored technology stack:\n"
        f"Project Proposal:\n{json.dumps(project_context, indent=2)}\n\n"
        f"Student Skills:\n{json.dumps(skill_context, indent=2)}\n\n"
        f"Skill Readiness:\n{skill_analysis.model_dump_json(indent=2)}\n\n"
        f"Defined Scope:\n{scope.model_dump_json(indent=2)}"
    )
    return gemini.generate_structured(
        system_instruction=TECH_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=TechnologyAgentOutput,
        temperature=0.2,
    )
