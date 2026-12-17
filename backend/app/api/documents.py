from fastapi import APIRouter, Depends, HTTPException, Query, status
from fastapi.responses import Response

from app.agents.document_agent import run_document_generation
from app.api.dependencies import handle_service_error
from app.core.security import AuthenticatedUser, get_current_user, require_student
from app.schemas.document import DocumentGenerateRequest
from app.services.document_service import render_docx_bytes, render_pdf_bytes
from app.services.gemini_service import GeminiService, get_gemini_service
from app.services.progress_service import compute_project_progress
from app.services.supabase_service import SupabaseService, get_supabase_service

router = APIRouter(prefix="/api/projects/{project_id}/documents", tags=["Documents"])


@router.get("")
def list_documents(
    project_id: str,
    current_user: AuthenticatedUser = Depends(get_current_user),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=False
        )
        return {"documents": db.list_project_documents(project_id)}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.post("/generate", status_code=201)
def generate_document(
    project_id: str,
    payload: DocumentGenerateRequest,
    current_user: AuthenticatedUser = Depends(require_student),
    db: SupabaseService = Depends(get_supabase_service),
    gemini: GeminiService = Depends(get_gemini_service),
):
    try:
        project = db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=True
        )
        blueprint = db.get_project_blueprint(project_id)
        scope = db.get_project_scope(project_id)
        tech = db.get_technology_recommendations(project_id)
        milestones = db.list_milestones(project_id)
        tasks = [t for m in milestones for t in m.get("tasks", [])]
        risks = db.list_project_risks(project_id)
        checkins = db.list_weekly_checkins(project_id)
        progress = compute_project_progress(milestones, tasks)

        project_bundle = {
            "project": {
                "title": project.get("title"),
                "description": project.get("description"),
                "problem_statement": project.get("problem_statement"),
                "domain": project.get("domain"),
                "preferred_technologies": project.get("preferred_technologies", []),
                "duration_weeks": project.get("duration_weeks"),
                "expected_outcomes": project.get("expected_outcomes"),
                "status": project.get("status"),
            },
            "blueprint": blueprint,
            "scope": scope,
            "technology_recommendations": tech,
            "progress_metrics": progress,
            "milestones": milestones,
            "risks": risks,
            "weekly_checkins": checkins,
        }

        doc_output = run_document_generation(
            gemini=gemini,
            document_type=payload.document_type,
            project_bundle=project_bundle,
            week_number=payload.week_number,
        )

        sections = [s.model_dump() for s in doc_output.sections]
        pdf_bytes = render_pdf_bytes(
            doc_output.title,
            f"Project: {project['title']} | Domain: {project['domain']}",
            sections,
        )
        storage_path = f"{current_user.id}/{project_id}/{payload.document_type}.pdf"
        uploaded_path = db.try_upload_document_bytes(
            storage_path, pdf_bytes, "application/pdf"
        )

        saved_doc = db.create_project_document(
            {
                "project_id": project_id,
                "student_id": current_user.id,
                "document_type": payload.document_type,
                "title": doc_output.title,
                "content_markdown": doc_output.markdown_content,
                "structured_sections": {"sections": sections},
                "storage_path": uploaded_path,
            }
        )
        return {"document": saved_doc}
    except Exception as exc:
        raise handle_service_error(exc) from exc


@router.get("/{document_id}/download")
def download_document(
    project_id: str,
    document_id: str,
    format: str = Query(default="pdf", pattern="^(pdf|docx|md)$"),
    current_user: AuthenticatedUser = Depends(get_current_user),
    db: SupabaseService = Depends(get_supabase_service),
):
    try:
        project = db.verify_project_access(
            project_id, current_user.id, current_user.role, require_owner=False
        )
        doc = db.get_project_document(document_id)
        if not doc or doc["project_id"] != project_id:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Document not found.",
            )

        sections = (doc.get("structured_sections") or {}).get("sections") or [
            {"heading": doc["title"], "body": doc["content_markdown"]}
        ]
        safe_slug = doc["document_type"].replace("_", "-")
        subtitle = f"Project: {project['title']} | Domain: {project['domain']}"

        if format == "pdf":
            data = render_pdf_bytes(doc["title"], subtitle, sections)
            return Response(
                content=data,
                media_type="application/pdf",
                headers={
                    "Content-Disposition": f'attachment; filename="{safe_slug}.pdf"'
                },
            )
        if format == "docx":
            data = render_docx_bytes(doc["title"], subtitle, sections)
            return Response(
                content=data,
                media_type="application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                headers={
                    "Content-Disposition": f'attachment; filename="{safe_slug}.docx"'
                },
            )

        return Response(
            content=doc["content_markdown"].encode("utf-8"),
            media_type="text/markdown; charset=utf-8",
            headers={"Content-Disposition": f'attachment; filename="{safe_slug}.md"'},
        )
    except Exception as exc:
        raise handle_service_error(exc) from exc
