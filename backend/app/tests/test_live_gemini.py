import os
import pytest

from app.core.config import get_settings
from app.schemas.project import SkillAnalysisOutput
from app.services.gemini_service import GeminiService


@pytest.mark.live_gemini
def test_live_gemini_structured_connectivity():
    """
    Real Gemini API connectivity test.
    Run explicitly with: pytest -m live_gemini -v
    """
    settings = get_settings()
    if not settings.gemini_api_key or settings.gemini_api_key.startswith("your-"):
        pytest.skip("GEMINI_API_KEY not configured in backend/.env")

    if os.environ.get("RUN_LIVE_GEMINI", "").lower() != "true":
        pytest.skip("Set RUN_LIVE_GEMINI=true to execute live Gemini API call")

    service = GeminiService(settings)
    result = service.generate_structured(
        system_instruction="Evaluate student skill readiness concisely and return strict JSON.",
        prompt="Student knows Python, FastAPI, React. Project: Academic task tracker in 6 weeks.",
        response_schema=SkillAnalysisOutput,
        temperature=0.1,
    )
    assert result.student_readiness_level in ("Beginner", "Intermediate", "Advanced")
    assert len(result.summary.strip()) > 0
