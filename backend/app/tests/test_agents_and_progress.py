import json
from types import SimpleNamespace

import httpx
import pytest

from app.agents.feasibility_agent import run_feasibility_analysis
from app.agents.project_health_agent import run_project_health_summary
from app.core.config import Settings
from app.schemas.project import FeasibilityAgentOutput, SkillAnalysisOutput
from app.services.document_service import render_docx_bytes, render_pdf_bytes
from app.services.gemini_service import GeminiGenerationError, GeminiService
from app.services.progress_service import (
    compute_project_progress,
    sync_milestone_status_from_tasks,
)


def test_compute_project_progress_edge_cases():
    empty = compute_project_progress([], [])
    assert empty["progress_percentage"] == 0.0
    assert empty["derived_status"] == "submitted"

    milestones = [{"id": "m1", "status": "in_progress"}, {"id": "m2", "status": "pending"}]
    tasks = [
        {"id": "t1", "is_completed": True, "status": "completed"},
        {"id": "t2", "is_completed": False, "status": "delayed"},
        {"id": "t3", "is_completed": False, "status": "pending"},
        {"id": "t4", "is_completed": True, "status": "completed"},
    ]
    metrics = compute_project_progress(milestones, tasks)
    assert metrics["progress_percentage"] == 50.0
    assert metrics["delayed_tasks"] == 1
    assert metrics["derived_status"] == "delayed"


def test_sync_milestone_status_from_tasks():
    m = {"id": "m1", "status": "pending"}
    assert sync_milestone_status_from_tasks(m, []) == "pending"
    assert sync_milestone_status_from_tasks(m, [{"is_completed": True, "status": "completed"}]) == "completed"
    assert sync_milestone_status_from_tasks(m, [{"is_completed": True}, {"status": "delayed"}]) == "delayed"
    assert sync_milestone_status_from_tasks(m, [{"is_completed": True}, {"status": "pending"}]) == "in_progress"


def test_gemini_service_strips_code_fences_and_retries_invalid_json():
    calls = {"count": 0}
    valid_payload = {
        "feasibility_score": 50.0,
        "complexity_level": "Medium",
        "rubric_breakdown": {
            "technical_clarity_score": 20.0,
            "skill_alignment_score": 20.0,
            "timeline_realism_score": 20.0,
            "resource_availability_score": 20.0,
            "scoring_notes": "Rubric sum is 80.",
        },
        "estimated_development_time": "6 weeks",
        "resource_requirements": ["Git", "Supabase"],
        "strengths": ["Clear goal"],
        "limitations": ["Tight schedule"],
        "potential_challenges": ["API integration"],
        "recommendations": ["Start early"],
        "explanation": "Evaluated using 4x25 rubric.",
    }

    class FakeModels:
        def generate_content(self, model, contents, config):
            calls["count"] += 1
            if calls["count"] == 1:
                return SimpleNamespace(text="not-valid-json")
            return SimpleNamespace(text=f"```json\n{json.dumps(valid_payload)}\n```")

    service = GeminiService(Settings(gemini_api_key="fake-key"))
    service._client = SimpleNamespace(models=FakeModels())

    skill_analysis = SkillAnalysisOutput(
        student_readiness_level="Intermediate",
        matching_skills=["Python"],
        skill_gaps=[],
        recommended_prep_topics=[],
        summary="Ready.",
    )
    out = run_feasibility_analysis(service, {"title": "Test", "duration_weeks": 6}, skill_analysis)
    assert calls["count"] == 2
    assert isinstance(out, FeasibilityAgentOutput)
    assert out.feasibility_score == 80.0


def test_gemini_service_retries_timeout_and_rate_limit():
    calls = {"count": 0}

    class FlakyModels:
        def generate_content(self, model, contents, config):
            calls["count"] += 1
            if calls["count"] == 1:
                raise httpx.ReadTimeout("Timed out")
            if calls["count"] == 2:
                raise RuntimeError("429 RESOURCE_EXHAUSTED rate limit")
            return SimpleNamespace(
                text=json.dumps(
                    {
                        "student_readiness_level": "Intermediate",
                        "matching_skills": ["Python"],
                        "skill_gaps": [],
                        "recommended_prep_topics": [],
                        "summary": "Recovered after retries.",
                    }
                )
            )

    service = GeminiService(Settings(gemini_api_key="fake-key"))
    service._client = SimpleNamespace(models=FlakyModels())

    out = service.generate_structured(
        system_instruction="test",
        prompt="test",
        response_schema=SkillAnalysisOutput,
        max_retries=2,
    )
    assert calls["count"] == 3
    assert out.summary == "Recovered after retries."


def test_gemini_service_raises_when_retries_exhausted():
    class AlwaysBadModels:
        def generate_content(self, model, contents, config):
            return SimpleNamespace(text="{invalid")

    service = GeminiService(Settings(gemini_api_key="fake-key"))
    service._client = SimpleNamespace(models=AlwaysBadModels())

    with pytest.raises(GeminiGenerationError):
        service.generate_structured(
            system_instruction="test",
            prompt="test",
            response_schema=SkillAnalysisOutput,
            max_retries=1,
        )


def test_project_health_agent_locks_exact_db_metrics():
    class FakeHealthService(GeminiService):
        def generate_structured(self, *, system_instruction, prompt, response_schema, temperature=0.2, max_retries=2):
            return response_schema(
                overall_status="On Track",
                progress_percentage=99.0,
                completed_milestones=99,
                pending_milestones=99,
                identified_risks_summary=[],
                delay_analysis="No delays.",
                recommended_faculty_actions=["Continue monitoring"],
                executive_summary="Healthy progress.",
            )

    svc = FakeHealthService(Settings(gemini_api_key="fake-key"))
    summary = run_project_health_summary(
        gemini=svc,
        project={"title": "Demo", "domain": "AI", "duration_weeks": 8, "status": "in_progress"},
        progress_metrics={
            "progress_percentage": 40.0,
            "completed_milestones": 2,
            "total_milestones": 5,
            "delayed_tasks": 0,
        },
        milestones=[],
        risks=[],
        checkins=[],
        reviews=[],
    )
    assert summary.progress_percentage == 40.0
    assert summary.completed_milestones == 2
    assert summary.pending_milestones == 3


def test_document_renderers_handle_special_characters():
    sections = [{"heading": "1. Scope & Goals", "body": "Verify <input> & output > 0."}]
    pdf = render_pdf_bytes("Report & Synopsis <v1>", "Subtitle", sections)
    docx = render_docx_bytes("Report & Synopsis <v1>", "Subtitle", sections)
    assert pdf[:4] == b"%PDF"
    assert docx[:2] == b"PK"
