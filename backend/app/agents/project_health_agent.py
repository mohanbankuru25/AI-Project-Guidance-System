import json
from typing import Any, Dict, List

from app.schemas.faculty import ProjectHealthSummaryOutput
from app.services.gemini_service import GeminiService


PROJECT_HEALTH_SYSTEM_PROMPT = """
You are an Academic Faculty Advisor Assistant generating a factual Project Health Summary.
STRICT RULES:
1. progress_percentage, completed_milestones, and pending_milestones MUST match the exact database metrics provided.
2. overall_status MUST be one of: On Track, Needs Attention, At Risk, Completed.
3. Base delay_analysis, identified_risks_summary, and recommended_faculty_actions strictly on actual stored milestones, tasks, check-ins, and risks.
4. Never fabricate student progress or omit existing delays/high risks.
Return strict JSON matching the schema.
""".strip()


def run_project_health_summary(
    *,
    gemini: GeminiService,
    project: Dict[str, Any],
    progress_metrics: Dict[str, Any],
    milestones: List[Dict[str, Any]],
    risks: List[Dict[str, Any]],
    checkins: List[Dict[str, Any]],
    reviews: List[Dict[str, Any]],
) -> ProjectHealthSummaryOutput:
    payload = {
        "project": {
            "title": project.get("title"),
            "domain": project.get("domain"),
            "duration_weeks": project.get("duration_weeks"),
            "status": project.get("status"),
            "risk_level": project.get("risk_level"),
            "plan_approval_status": project.get("plan_approval_status"),
        },
        "database_progress_metrics": progress_metrics,
        "milestones": [
            {
                "week_number": m.get("week_number"),
                "title": m.get("title"),
                "status": m.get("status"),
                "due_date": m.get("due_date"),
                "is_revised": m.get("is_revised"),
            }
            for m in milestones
        ],
        "risks": [
            {
                "category": r.get("category"),
                "risk_level": r.get("risk_level"),
                "status": r.get("status"),
                "risk_description": r.get("risk_description"),
            }
            for r in risks
        ],
        "recent_checkins": [
            {
                "week_number": c.get("week_number"),
                "is_delayed": c.get("is_delayed"),
                "challenges_faced": c.get("challenges_faced"),
                "help_required": c.get("help_required"),
                "adjustment_status": c.get("adjustment_status"),
            }
            for c in checkins[:5]
        ],
        "recent_faculty_reviews_count": len(reviews),
    }

    prompt = (
        "Generate an objective faculty project health summary from these database records:\n"
        f"{json.dumps(payload, indent=2)}"
    )
    result = gemini.generate_structured(
        system_instruction=PROJECT_HEALTH_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=ProjectHealthSummaryOutput,
        temperature=0.15,
    )
    # Enforce exact DB counts so AI cannot drift from ground truth
    result.progress_percentage = progress_metrics["progress_percentage"]
    result.completed_milestones = progress_metrics["completed_milestones"]
    result.pending_milestones = (
        progress_metrics["total_milestones"] - progress_metrics["completed_milestones"]
    )
    return result
