import json
from typing import Any, Dict

from app.schemas.project import FeasibilityAgentOutput, ScopeAgentOutput
from app.services.gemini_service import GeminiService


SCOPE_SYSTEM_PROMPT = """
You are a Senior Systems Analyst defining the formal academic scope of a student software project.
Based on the project proposal and feasibility findings, produce a clear, testable, realistic project scope:
- objectives (3-6 measurable objectives)
- problem_statement (concise, well-structured problem statement)
- functional_requirements (5-10 concrete 'The system shall...' requirements)
- non_functional_requirements (4-6 quality attributes: security, performance, usability, reliability)
- main_modules (3-6 logical system modules, each with name, description, key_responsibilities)
- expected_deliverables (concrete academic & software deliverables)
- project_limitations (realistic boundaries of the v1 scope)
- future_enhancements (post-v1 extensions)
Return strict JSON matching the schema.
""".strip()


def run_scope_definition(
    gemini: GeminiService,
    project_context: Dict[str, Any],
    feasibility: FeasibilityAgentOutput,
) -> ScopeAgentOutput:
    prompt = (
        "Define the project scope using the following inputs:\n"
        f"Project Proposal:\n{json.dumps(project_context, indent=2)}\n\n"
        f"Feasibility Summary:\n{feasibility.model_dump_json(indent=2)}"
    )
    return gemini.generate_structured(
        system_instruction=SCOPE_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=ScopeAgentOutput,
        temperature=0.2,
    )
