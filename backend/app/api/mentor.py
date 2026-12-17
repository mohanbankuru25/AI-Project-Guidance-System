from fastapi import APIRouter, Depends, HTTPException, status

from app.agents.mentor_agent import run_mentor_chat
from app.api.dependencies import handle_service_error
from app.core.security import AuthenticatedUser, require_student
from app.schemas.mentor import MentorChatRequest
from app.services.gemini_service import GeminiService, get_gemini_service
from app.services.progress_service import compute_project_progress
from app.services.supabase_service import SupabaseService, get_supabase_service

router = APIRouter(prefix="/api/mentor", tags=["AI Mentor"])


@router.get("/conversations/{project_id}")
def get_project_conversations(
    project_id: str,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        conversations = db.list_conversations(project_id, current_user.id)
        messages = []
        if conversations:
            messages = db.list_mentor_messages(
                conversations[0]["id"], current_user.id
            )
        return {
            "conversations": conversations,
            "active_conversation": conversations[0] if conversations else None,
            "messages": messages,
        }
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.get("/messages/{conversation_id}")
def get_conversation_messages(
    conversation_id: str,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        conversation = db.get_conversation(conversation_id)
        if not conversation:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Mentor conversation not found.",
            )
        if conversation["student_id"] != current_user.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Cannot access another student's mentor conversation.",
            )
        db.verify_project_access(
            conversation["project_id"], current_user.id, current_user.role, require_owner=True
        )
        messages = db.list_mentor_messages(conversation_id, current_user.id)
        return {"messages": messages}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("/chat")
def chat_with_mentor(
    payload: MentorChatRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
    gemini: GeminiService = Depends(get_gemini_service),
):
    try:
        # Strictly verify the requesting student owns the project (prevents cross-student leakage)
        project = db.verify_project_access(
            payload.project_id, current_user.id, current_user.role, require_owner=True
        )

        conversation = db.get_or_create_conversation(
            project_id=payload.project_id,
            student_id=current_user.id,
            conversation_id=payload.conversation_id,
            title=f"{project['title']} Mentor",
        )
        if conversation["student_id"] != current_user.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Cannot access another student's mentor conversation.",
            )

        history = db.list_mentor_messages(conversation["id"], current_user.id)
        scope = db.get_project_scope(payload.project_id)
        tech = db.get_technology_recommendations(payload.project_id)
        milestones = db.list_milestones(payload.project_id)
        tasks = [t for m in milestones for t in m.get("tasks", [])]
        risks = db.list_project_risks(payload.project_id)
        progress = compute_project_progress(milestones, tasks)

        # Persist student message first
        student_msg = db.add_mentor_message(
            {
                "conversation_id": conversation["id"],
                "project_id": payload.project_id,
                "student_id": current_user.id,
                "sender": "student",
                "content": payload.message.strip(),
            }
        )

        ai_output = run_mentor_chat(
            gemini=gemini,
            project_context={
                "title": project.get("title"),
                "description": project.get("description"),
                "domain": project.get("domain"),
                "duration_weeks": project.get("duration_weeks"),
                "expected_outcomes": project.get("expected_outcomes"),
                "status": project.get("status"),
            },
            scope=scope,
            tech=tech,
            milestones=milestones,
            risks=risks,
            progress_metrics=progress,
            history=history,
            user_message=payload.message.strip(),
        )

        mentor_msg = db.add_mentor_message(
            {
                "conversation_id": conversation["id"],
                "project_id": payload.project_id,
                "student_id": current_user.id,
                "sender": "mentor",
                "content": ai_output.reply,
                "structured_guidance": ai_output.model_dump(),
            }
        )

        return {
            "conversation": conversation,
            "student_message": student_msg,
            "mentor_message": mentor_msg,
            "structured_guidance": ai_output.model_dump(),
        }
    except Exception as exc:
        raise handle_service_error(exc) from exc
