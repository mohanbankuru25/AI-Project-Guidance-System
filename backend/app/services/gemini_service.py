import json
import logging
import time
from typing import Type, TypeVar

import httpx
from google import genai
from google.genai import types
from pydantic import BaseModel, ValidationError

from app.core.config import Settings, get_settings

logger = logging.getLogger(__name__)
T = TypeVar("T", bound=BaseModel)


class GeminiConfigurationError(RuntimeError):
    """Raised when GEMINI_API_KEY is missing or unconfigured."""


class GeminiGenerationError(RuntimeError):
    """Raised when Gemini fails to return a valid structured response."""


class GeminiService:
    """Wrapper around Google Gemini API enforcing structured Pydantic JSON outputs."""

    def __init__(self, settings: Settings | None = None) -> None:
        self.settings = settings or get_settings()
        self._client: genai.Client | None = None

    @property
    def model_name(self) -> str:
        return self.settings.gemini_model or "gemini-3.5-flash"

    def _get_client(self) -> genai.Client:
        api_key = (self.settings.gemini_api_key or "").strip()
        if not api_key or api_key.startswith("your-"):
            raise GeminiConfigurationError(
                "GEMINI_API_KEY is not configured. Set a valid Google Gemini API key in backend/.env."
            )
        if self._client is None:
            timeout_ms = max(5, int(self.settings.gemini_timeout_seconds)) * 1000
            self._client = genai.Client(
                api_key=api_key,
                http_options=types.HttpOptions(timeout=timeout_ms),
            )
        return self._client

    def generate_structured(
        self,
        *,
        system_instruction: str,
        prompt: str,
        response_schema: Type[T],
        temperature: float = 0.2,
        max_retries: int = 2,
    ) -> T:
        """Call Gemini and validate the JSON response against a Pydantic model."""
        client = self._get_client()
        last_error: Exception | None = None

        for attempt in range(max_retries + 1):
            started_at = time.monotonic()
            try:
                config = types.GenerateContentConfig(
                    system_instruction=system_instruction,
                    temperature=temperature,
                    response_mime_type="application/json",
                    response_schema=response_schema,
                )
                response = client.models.generate_content(
                    model=self.model_name,
                    contents=prompt,
                    config=config,
                )
                raw_text = (response.text or "").strip()
                if not raw_text:
                    raise GeminiGenerationError("Gemini returned an empty response.")

                if raw_text.startswith("```"):
                    lines = raw_text.splitlines()
                    if lines and lines[0].startswith("```"):
                        lines = lines[1:]
                    if lines and lines[-1].startswith("```"):
                        lines = lines[:-1]
                    raw_text = "\n".join(lines).strip()

                parsed = json.loads(raw_text)
                validated = response_schema.model_validate(parsed)
                elapsed_ms = round((time.monotonic() - started_at) * 1000)
                logger.info(
                    "Gemini structured generation succeeded | model=%s schema=%s latency_ms=%d",
                    self.model_name,
                    response_schema.__name__,
                    elapsed_ms,
                )
                return validated

            except GeminiConfigurationError:
                raise
            except (json.JSONDecodeError, ValidationError) as exc:
                last_error = exc
                logger.warning(
                    "Gemini JSON/schema validation failed on attempt %d/%d | schema=%s error=%s",
                    attempt + 1,
                    max_retries + 1,
                    response_schema.__name__,
                    exc,
                )
            except (TimeoutError, httpx.TimeoutException) as exc:
                last_error = exc
                logger.warning(
                    "Gemini request timed out on attempt %d/%d | model=%s schema=%s",
                    attempt + 1,
                    max_retries + 1,
                    self.model_name,
                    response_schema.__name__,
                )
            except Exception as exc:
                last_error = exc
                error_str = str(exc).lower()
                is_transient = any(
                    token in error_str
                    for token in ("429", "resource_exhausted", "rate", "timeout", "503", "500", "unavailable")
                )
                logger.warning(
                    "Gemini API call failed on attempt %d/%d | transient=%s error=%s",
                    attempt + 1,
                    max_retries + 1,
                    is_transient,
                    type(exc).__name__,
                )
                if not is_transient and attempt >= max_retries:
                    break

            if attempt < max_retries:
                time.sleep(min(2 ** attempt, 4))

        raise GeminiGenerationError(
            f"Failed to obtain valid structured output from Gemini ({self.model_name}): {last_error}"
        )


_gemini_service: GeminiService | None = None


def get_gemini_service() -> GeminiService:
    global _gemini_service
    if _gemini_service is None:
        _gemini_service = GeminiService()
    return _gemini_service
