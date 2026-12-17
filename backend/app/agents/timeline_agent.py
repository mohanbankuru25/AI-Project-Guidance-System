import json
from typing import Any, Dict

from app.schemas.project import (
    ScopeAgentOutput,
    TechnologyAgentOutput,
    TimelineAgentOutput,
)
from app.services.gemini_service import GeminiService


TIMELINE_SYSTEM_PROMPT = """
You are an Engineering Project Manager creating a week-wise execution plan for a student project.
Create exactly `duration_weeks` milestones (Week 1 through Week N, or logically grouped if >16 weeks, ensuring every week up to duration_weeks is covered).
For each milestone include:
- week_number (1..duration_weeks)
- title
- description
- tasks: 2-4 concrete tasks, each with title, description, estimated_hours
- expected_deliverables: concrete outputs due at the end of that week
- estimated_hours: total hours for that week's milestone
- dependencies: prerequisite week numbers or deliverables (e.g. ["Week 1: Requirements & Schema"])
- completion_criteria: verifiable criteria to mark the milestone complete

Ensure total_weeks matches the project's duration_weeks and that dependencies flow logically from setup -> core backend/data -> UI -> integration -> testing -> documentation.
Return strict JSON matching the schema.
""".strip()


def run_timeline_planning(
    gemini: GeminiService,
    project_context: Dict[str, Any],
    scope: ScopeAgentOutput,
    tech: TechnologyAgentOutput,
) -> TimelineAgentOutput:
    prompt = (
        "Generate a week-wise development plan:\n"
        f"Project Proposal (duration_weeks={project_context.get('duration_weeks')}):\n"
        f"{json.dumps(project_context, indent=2)}\n\n"
        f"Scope Modules & Deliverables:\n{scope.model_dump_json(indent=2)}\n\n"
        f"Recommended Tech Stack:\n{tech.model_dump_json(indent=2)}"
    )
    return gemini.generate_structured(
        system_instruction=TIMELINE_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=TimelineAgentOutput,
        temperature=0.2,
    )
