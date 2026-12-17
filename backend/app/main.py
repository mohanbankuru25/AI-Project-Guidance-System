import logging

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api import (
    admin,
    assessments,
    auth,
    documents,
    faculty,
    mentor,
    milestones,
    profiles,
    progress,
    projects,
)
from app.core.config import get_settings

settings = get_settings()

logging.basicConfig(
    level=getattr(logging, settings.log_level.upper(), logging.INFO),
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
)

app = FastAPI(
    title="ProjectMentor AI API",
    description="AI Project Guidance System powered by FastAPI, Supabase, and Google Gemini",
    version="3.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
    "http://localhost:5173",
    "http://127.0.0.1:5173",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router)
app.include_router(profiles.router)
app.include_router(assessments.router)
app.include_router(projects.router)
app.include_router(milestones.router)
app.include_router(progress.router)
app.include_router(mentor.router)
app.include_router(documents.router)
app.include_router(faculty.router)
app.include_router(admin.router)


@app.get("/")
def root():
    return {
        "service": "ProjectMentor AI API",
        "version": "3.0.0",
        "status": "running",
    }


@app.get("/health")
def health_check():
    gemini_configured = bool(
        settings.gemini_api_key and not settings.gemini_api_key.startswith("your-")
    )
    supabase_configured = bool(
        settings.supabase_url
        and settings.supabase_service_role_key
        and "your-project" not in settings.supabase_url
    )
    return {
        "status": "ok",
        "environment": settings.environment,
        "gemini_configured": gemini_configured,
        "supabase_configured": supabase_configured,
    }
