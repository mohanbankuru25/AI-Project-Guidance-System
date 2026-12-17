import json
from typing import Any, Dict, List

from app.schemas.mentor import MentorAgentOutput
from app.schemas.progress import CheckinAIFeedback
from app.services.gemini_service import GeminiService


MENTOR_CHAT_SYSTEM_PROMPT = """
You are an expert Academic Project Mentor guiding a student strictly on their own project.
Rules:
1. Ground every answer in the student's actual project specification, scope, tech stack, milestones, risks, and conversation history.
2. Explain difficult concepts clearly, suggest concrete solutions to coding/architecture blockers, and recommend trustworthy learning resources.
3. Align advice with the student's current milestone & timeline progress—do not fabricate completed work.
4. Never reference or reveal any other student's project or personal data.
5. Return strict JSON matching the schema: reply, concepts_explained, suggested_steps, learning_resources, timeline_alignment_note.
""".strip()


WEEKLY_CHECKIN_SYSTEM_PROMPT = """
You are an AI Academic Project Mentor reviewing a student's weekly check-in.
Analyze:
- Tasks completed vs pending
- Challenges faced and whether delays or blockers exist
- Current real task/milestone completion metrics (never fabricate progress)

If is_delayed is true OR challenges/pending work indicate schedule slippage or blockers:
Set plan_adjustment.adjustment_needed = true, provide a concrete impact_analysis,
propose revised week numbers/tasks/dates in milestone_changes (referencing actual milestone IDs/week numbers provided),
suggest additional_learning_activities, and set requires_student_approval = true.
Otherwise set plan_adjustment.adjustment_needed = false.
Return strict JSON matching the schema.
""".strip()


def run_mentor_chat(
    *,
    gemini: GeminiService,
    project_context: Dict[str, Any],
    scope: Dict[str, Any] | None,
    tech: Dict[str, Any] | None,
    milestones: List[Dict[str, Any]],
    risks: List[Dict[str, Any]],
    progress_metrics: Dict[str, Any],
    history: List[Dict[str, Any]],
    user_message: str,
) -> MentorAgentOutput:
    context = {
        "project": project_context,
        "scope_summary": {
            "objectives": (scope or {}).get("objectives", []),
            "main_modules": (scope or {}).get("main_modules", []),
        },
        "recommended_tech": {
            "frontend": (tech or {}).get("frontend", []),
            "backend": (tech or {}).get("backend", []),
            "database": (tech or {}).get("database", []),
            "ai_ml": (tech or {}).get("ai_ml", []),
        },
        "milestones": [
            {
                "week_number": m.get("week_number"),
                "title": m.get("title"),
                "status": m.get("status"),
                "due_date": m.get("due_date"),
                "tasks": [
                    {"title": t.get("title"), "status": t.get("status")}
                    for t in m.get("tasks", [])
                ],
            }
            for m in milestones
        ],
        "open_risks": [
            {
                "category": r.get("category"),
                "risk_level": r.get("risk_level"),
                "description": r.get("risk_description"),
            }
            for r in risks
            if r.get("status") != "resolved"
        ],
        "real_progress": progress_metrics,
        "recent_conversation": [
            {"sender": msg.get("sender"), "content": msg.get("content")}
            for msg in history[-12:]
        ],
        "student_question": user_message,
    }

    prompt = (
        "Respond to the student's question using ONLY this project's context:\n"
        f"{json.dumps(context, indent=2)}"
    )
    return gemini.generate_structured(
        system_instruction=MENTOR_CHAT_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=MentorAgentOutput,
        temperature=0.3,
    )


def run_checkin_analysis(
    *,
    gemini: GeminiService,
    project_context: Dict[str, Any],
    milestones: List[Dict[str, Any]],
    progress_metrics: Dict[str, Any],
    checkin_payload: Dict[str, Any],
) -> CheckinAIFeedback:
    context = {
        "project": project_context,
        "real_progress": progress_metrics,
        "current_milestones": [
            {
                "milestone_id": m.get("id"),
                "week_number": m.get("week_number"),
                "title": m.get("title"),
                "status": m.get("status"),
                "due_date": m.get("due_date"),
                "tasks": [t.get("title") for t in m.get("tasks", [])],
            }
            for m in milestones
        ],
        "weekly_checkin": checkin_payload,
    }
    prompt = (
        "Analyze this weekly check-in and propose plan adjustments if delays or blockers are present:\n"
        f"{json.dumps(context, indent=2)}"
    )
    return gemini.generate_structured(
        system_instruction=WEEKLY_CHECKIN_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=CheckinAIFeedback,
        temperature=0.2,
    )
