
from agents.visibility_agent import analyze_visibility
from agents.scope_agent import define_scope
from agents.tech_stack_agent import recommend_tech_stack
from agents.timeline_agent import plan_timeline


def generate_project_blueprint(project: dict) -> dict:
    """Run all four local rule-based agents and combine their results."""

    visibility = analyze_visibility(project)
    scope = define_scope(project)
    tech_stack = recommend_tech_stack(project)
    timeline = plan_timeline(project)

    return {
        "project_title": project.get("title", "Untitled Project"),
        "generation_method": "free_rule_based_agents",
        "visibility_analysis": visibility,
        "scope_definition": scope,
        "technical_stack": tech_stack,
        "timeline_plan": timeline,
    }
