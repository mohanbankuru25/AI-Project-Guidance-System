import time
from typing import Any, Dict, List, Optional

import jwt
import pytest
from fastapi import HTTPException, status
from fastapi.testclient import TestClient

from app.core.config import Settings, get_settings
from app.main import app
from app.services.gemini_service import GeminiService, get_gemini_service
from app.services.progress_service import compute_project_progress, sync_milestone_status_from_tasks
from app.services.supabase_service import calculate_profile_completed, get_supabase_service

TEST_JWT_SECRET = "test-super-secret-jwt-key-at-least-32-chars"
TEST_SUPABASE_URL = "https://example.supabase.co"
TEST_ISSUER = f"{TEST_SUPABASE_URL}/auth/v1"


def make_jwt(
    user_id: str,
    email: str,
    meta_role: str = "student",
    full_name: str = "Test User",
    exp_offset_seconds: int = 3600,
    issuer: str = TEST_ISSUER,
    audience: str = "authenticated",
) -> str:
    now = int(time.time())
    return jwt.encode(
        {
            "sub": user_id,
            "email": email,
            "aud": audience,
            "iss": issuer,
            "iat": now,
            "exp": now + exp_offset_seconds,
            "user_metadata": {"role": meta_role, "full_name": full_name},
        },
        TEST_JWT_SECRET,
        algorithm="HS256",
    )


class InMemorySupabaseService:
    """In-memory test double mirroring SupabaseService contracts for deterministic tests."""

    def __init__(self) -> None:
        self.profiles: Dict[str, Dict[str, Any]] = {}
        self.skills: Dict[str, Dict[str, Any]] = {}
        self.assessments: List[Dict[str, Any]] = []
        self.projects: Dict[str, Dict[str, Any]] = {}
        self.blueprints: Dict[str, Dict[str, Any]] = {}
        self.scopes: Dict[str, Dict[str, Any]] = {}
        self.techs: Dict[str, Dict[str, Any]] = {}
        self.milestones: Dict[str, Dict[str, Any]] = {}
        self.tasks: Dict[str, Dict[str, Any]] = {}
        self.risks: Dict[str, Dict[str, Any]] = {}
        self.checkins: Dict[str, Dict[str, Any]] = {}
        self.conversations: Dict[str, Dict[str, Any]] = {}
        self.messages: List[Dict[str, Any]] = []
        self.documents: Dict[str, Dict[str, Any]] = {}
        self.assignments: List[Dict[str, Any]] = []
        self.reviews: List[Dict[str, Any]] = []
        self.progress_history: List[Dict[str, Any]] = []
        self._seq = 0

    def _next_id(self, prefix: str) -> str:
        self._seq += 1
        return f"{prefix}-{self._seq}"

    def get_profile(self, user_id: str) -> Optional[Dict[str, Any]]:
        return self.profiles.get(user_id)

    def get_profiles_by_ids(self, user_ids: List[str]) -> Dict[str, Dict[str, Any]]:
        return {uid: self.profiles[uid] for uid in user_ids if uid in self.profiles}

    def ensure_profile(self, *, user_id: str, email: str, full_name: str) -> Dict[str, Any]:
        if user_id not in self.profiles:
            self.profiles[user_id] = {
                "id": user_id,
                "email": email,
                "full_name": full_name,
                "role": "student",
                "profile_completed": False,
            }
        return self.profiles[user_id]

    def get_student_skills(self, user_id: str) -> Optional[Dict[str, Any]]:
        return self.skills.get(user_id)

    def upsert_profile_and_skills(
        self, user_id: str, profile_payload: Dict[str, Any], skills_payload: Dict[str, Any]
    ) -> Dict[str, Any]:
        existing = self.profiles.get(user_id, {"id": user_id, "role": "student"})
        role = existing.get("role", "student")
        is_completed = calculate_profile_completed(profile_payload, skills_payload, role)
        existing.update({**profile_payload, "profile_completed": is_completed})
        self.profiles[user_id] = existing
        self.skills[user_id] = {"user_id": user_id, **skills_payload}
        return {**existing, **self.skills[user_id], "id": user_id, "profile_completed": is_completed}

    def list_all_profiles(self, limit: int = 100, offset: int = 0) -> List[Dict[str, Any]]:
        return list(self.profiles.values())[offset : offset + limit]

    def update_user_role(self, target_user_id: str, new_role: str) -> Optional[Dict[str, Any]]:
        if target_user_id not in self.profiles:
            return None
        self.profiles[target_user_id]["role"] = new_role
        return self.profiles[target_user_id]

    def list_all_projects(self, limit: int = 100, offset: int = 0) -> List[Dict[str, Any]]:
        return list(self.projects.values())[offset : offset + limit]

    def list_all_assignments(self, limit: int = 200, offset: int = 0) -> List[Dict[str, Any]]:
        return self.assignments[offset : offset + limit]

    def delete_faculty_assignment(self, assignment_id: str) -> bool:
        before = len(self.assignments)
        self.assignments = [a for a in self.assignments if a["id"] != assignment_id]
        return len(self.assignments) < before

    def create_skill_assessment(self, user_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        rec = {"id": self._next_id("assess"), "user_id": user_id, "created_at": "2026-12-17T00:00:00Z", **payload}
        self.assessments.insert(0, rec)
        return rec

    def list_skill_assessments(self, user_id: str, limit: int = 25, offset: int = 0) -> List[Dict[str, Any]]:
        rows = [a for a in self.assessments if a["user_id"] == user_id]
        return rows[offset : offset + limit]

    def get_latest_skill_assessment(self, user_id: str) -> Optional[Dict[str, Any]]:
        rows = self.list_skill_assessments(user_id, limit=1, offset=0)
        return rows[0] if rows else None

    def create_project(self, student_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        pid = self._next_id("proj")
        rec = {
            "id": pid,
            "student_id": student_id,
            "progress_percentage": 0.0,
            "risk_level": "low",
            "plan_approval_status": "pending",
            "created_at": "2026-12-17T00:00:00Z",
            **payload,
        }
        self.projects[pid] = rec
        return rec

    def list_student_projects(self, student_id: str, limit: int = 50, offset: int = 0) -> List[Dict[str, Any]]:
        rows = [p for p in self.projects.values() if p["student_id"] == student_id]
        return rows[offset : offset + limit]

    def list_projects_by_ids(self, project_ids: List[str]) -> Dict[str, Dict[str, Any]]:
        return {pid: self.projects[pid] for pid in project_ids if pid in self.projects}

    def get_project(self, project_id: str) -> Optional[Dict[str, Any]]:
        return self.projects.get(project_id)

    def update_project(self, project_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        self.projects[project_id].update(payload)
        return self.projects[project_id]

    def is_faculty_assigned_to_project(self, faculty_id: str, project_id: str) -> bool:
        return any(
            a["faculty_id"] == faculty_id and a["project_id"] == project_id and a["status"] in ("active", "completed")
            for a in self.assignments
        )

    def verify_project_access(self, project_id: str, user_id: str, user_role: str, require_owner: bool = False) -> Dict[str, Any]:
        project = self.get_project(project_id)
        if not project:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Project not found.")
        if project["student_id"] == user_id:
            return project
        if not require_owner and user_role in ("faculty", "admin"):
            if user_role == "admin" or self.is_faculty_assigned_to_project(user_id, project_id):
                return project
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="You do not have permission to access this project.")

    def upsert_project_blueprint(self, project_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        rec = {"id": self._next_id("bp"), "project_id": project_id, **payload}
        self.blueprints[project_id] = rec
        return rec

    def set_blueprint_generation_status(
        self, project_id: str, status_val: str, error_msg: Optional[str] = None, ai_model: str = ""
    ) -> Optional[Dict[str, Any]]:
        existing = self.blueprints.get(project_id)
        if existing:
            existing["generation_status"] = status_val
            existing["generation_error"] = error_msg
            return existing
        if status_val in ("generating", "failed"):
            rec = {
                "id": self._next_id("bp"),
                "project_id": project_id,
                "generation_status": status_val,
                "generation_error": error_msg,
                "ai_model": ai_model or "pending",
            }
            self.blueprints[project_id] = rec
            return rec
        return None

    def get_project_blueprint(self, project_id: str) -> Optional[Dict[str, Any]]:
        return self.blueprints.get(project_id)

    def upsert_project_scope(self, project_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        rec = {"id": self._next_id("scope"), "project_id": project_id, **payload}
        self.scopes[project_id] = rec
        return rec

    def get_project_scope(self, project_id: str) -> Optional[Dict[str, Any]]:
        return self.scopes.get(project_id)

    def upsert_technology_recommendations(self, project_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        rec = {"id": self._next_id("tech"), "project_id": project_id, **payload}
        self.techs[project_id] = rec
        return rec

    def get_technology_recommendations(self, project_id: str) -> Optional[Dict[str, Any]]:
        return self.techs.get(project_id)

    def upsert_project_milestones_preserving_progress(
        self, project_id: str, milestones_with_tasks: List[Dict[str, Any]]
    ) -> List[Dict[str, Any]]:
        existing_milestones = self.list_milestones(project_id)
        matched_ids: set[str] = set()

        for item in milestones_with_tasks:
            week_num = int(item["week_number"])
            new_tasks = item.pop("tasks", [])
            norm_title = item["title"].strip().lower()
            same_week = [
                m for m in existing_milestones
                if m["week_number"] == week_num and m["id"] not in matched_ids
            ]
            existing = next(
                (m for m in same_week if m["title"].strip().lower() == norm_title),
                same_week[0] if same_week else None,
            )
            if existing:
                matched_ids.add(existing["id"])
                existing_tasks = existing["tasks"]
                completed_tasks = [
                    t for t in existing_tasks if t.get("is_completed") or t.get("status") == "completed"
                ]
                incomplete_ids = {
                    t["id"] for t in existing_tasks if not (t.get("is_completed") or t.get("status") == "completed")
                }
                if existing.get("status") == "completed" and not incomplete_ids:
                    continue

                self.update_milestone(
                    existing["id"],
                    {
                        "title": item["title"],
                        "description": item.get("description"),
                        "expected_deliverables": item.get("expected_deliverables", []),
                        "estimated_hours": item.get("estimated_hours", 10),
                        "dependencies": item.get("dependencies", []),
                        "completion_criteria": item["completion_criteria"],
                        "due_date": item.get("due_date"),
                        "revised_plan": {"week_number": week_num, "title": item["title"], "tasks": new_tasks},
                        "is_revised": bool(completed_tasks),
                    },
                )
                self.tasks = {k: v for k, v in self.tasks.items() if k not in incomplete_ids}
                completed_titles = {t["title"].strip().lower() for t in completed_tasks}
                for t in new_tasks:
                    if t["title"].strip().lower() not in completed_titles:
                        self.create_task(project_id, existing["id"], t)
            else:
                mid = self._next_id("ms")
                m = {
                    "id": mid,
                    "project_id": project_id,
                    **item,
                    "original_plan": {**item, "tasks": new_tasks},
                    "revised_plan": None,
                    "is_revised": False,
                }
                self.milestones[mid] = m
                for t in new_tasks:
                    self.create_task(project_id, mid, t)

        return self.list_milestones(project_id)

    def list_milestones(self, project_id: str) -> List[Dict[str, Any]]:
        ms = [m for m in self.milestones.values() if m["project_id"] == project_id]
        ms.sort(key=lambda x: x["week_number"])
        return [{**m, "tasks": [t for t in self.tasks.values() if t["milestone_id"] == m["id"]]} for m in ms]

    def list_milestones_for_projects(self, project_ids: List[str]) -> Dict[str, List[Dict[str, Any]]]:
        return {pid: self.list_milestones(pid) for pid in project_ids}

    def list_tasks(self, project_id: str) -> List[Dict[str, Any]]:
        return [t for t in self.tasks.values() if t["project_id"] == project_id]

    def create_milestone(self, project_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        mid = self._next_id("ms")
        m = {"id": mid, "project_id": project_id, "status": "pending", "original_plan": payload, "is_revised": False, **payload}
        self.milestones[mid] = m
        return {**m, "tasks": []}

    def get_milestone(self, milestone_id: str) -> Optional[Dict[str, Any]]:
        return self.milestones.get(milestone_id)

    def update_milestone(self, milestone_id: str, payload: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        if milestone_id not in self.milestones:
            return None
        self.milestones[milestone_id].update(payload)
        return self.milestones[milestone_id]

    def create_task(self, project_id: str, milestone_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        tid = self._next_id("task")
        t = {"id": tid, "project_id": project_id, "milestone_id": milestone_id, "status": "pending", "is_completed": False, **payload}
        self.tasks[tid] = t
        return t

    def get_task(self, task_id: str) -> Optional[Dict[str, Any]]:
        return self.tasks.get(task_id)

    def update_task(self, task_id: str, payload: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        if task_id not in self.tasks:
            return None
        t = self.tasks[task_id]
        t.update(payload)
        if payload.get("is_completed") is True:
            t["status"] = "completed"
        elif payload.get("status") == "completed":
            t["is_completed"] = True
        elif payload.get("is_completed") is False and t.get("status") == "completed":
            t["status"] = "pending"
        return t

    def recalculate_and_record_progress(
        self, project_id: str, recorded_by: Optional[str] = None, week_number: Optional[int] = None, snapshot_note: Optional[str] = None
    ) -> Dict[str, Any]:
        milestones = self.list_milestones(project_id)
        for m in milestones:
            if m["tasks"]:
                new_status = sync_milestone_status_from_tasks(m, m["tasks"])
                self.milestones[m["id"]]["status"] = new_status
                m["status"] = new_status
        all_tasks = [t for m in milestones for t in m["tasks"]]
        metrics = compute_project_progress(milestones, all_tasks)
        self.projects[project_id]["progress_percentage"] = metrics["progress_percentage"]
        self.projects[project_id]["status"] = metrics["derived_status"]
        self.progress_history.append({"id": self._next_id("hist"), "project_id": project_id, **metrics, "week_number": week_number, "snapshot_note": snapshot_note})
        return metrics

    def get_progress_history(self, project_id: str, limit: int = 50, offset: int = 0) -> List[Dict[str, Any]]:
        rows = [h for h in self.progress_history if h["project_id"] == project_id]
        return rows[offset : offset + limit]

    def replace_project_risks(self, project_id: str, risks: List[Dict[str, Any]], overall_risk_level: str) -> List[Dict[str, Any]]:
        self.risks = {k: v for k, v in self.risks.items() if v["project_id"] != project_id}
        created = []
        for r in risks:
            rid = self._next_id("risk")
            rec = {"id": rid, "project_id": project_id, "status": "open", **r}
            self.risks[rid] = rec
            created.append(rec)
        self.projects[project_id]["risk_level"] = overall_risk_level.lower()
        return created

    def list_project_risks(self, project_id: str) -> List[Dict[str, Any]]:
        return [r for r in self.risks.values() if r["project_id"] == project_id]

    def list_risks_for_projects(self, project_ids: List[str]) -> Dict[str, List[Dict[str, Any]]]:
        return {pid: self.list_project_risks(pid) for pid in project_ids}

    def update_risk_status(self, risk_id: str, project_id: str, status_val: str) -> Optional[Dict[str, Any]]:
        r = self.risks.get(risk_id)
        if not r or r["project_id"] != project_id:
            return None
        r["status"] = status_val
        return r

    def create_weekly_checkin(self, payload: Dict[str, Any]) -> Dict[str, Any]:
        cid = self._next_id("chk")
        rec = {"id": cid, "created_at": "2026-12-17T00:00:00Z", **payload}
        self.checkins[cid] = rec
        return rec

    def list_weekly_checkins(self, project_id: str, limit: int = 52, offset: int = 0) -> List[Dict[str, Any]]:
        rows = [c for c in self.checkins.values() if c["project_id"] == project_id]
        return rows[offset : offset + limit]

    def get_weekly_checkin(self, checkin_id: str) -> Optional[Dict[str, Any]]:
        return self.checkins.get(checkin_id)

    def get_weekly_checkin_by_week(self, project_id: str, student_id: str, week_number: int) -> Optional[Dict[str, Any]]:
        for c in self.checkins.values():
            if c["project_id"] == project_id and c["student_id"] == student_id and c["week_number"] == week_number:
                return c
        return None

    def update_weekly_checkin(self, checkin_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        self.checkins[checkin_id].update(payload)
        return self.checkins[checkin_id]

    def get_conversation(self, conversation_id: str) -> Optional[Dict[str, Any]]:
        return self.conversations.get(conversation_id)

    def get_or_create_conversation(
        self, project_id: str, student_id: str, conversation_id: Optional[str] = None, title: str = "Mentor"
    ) -> Dict[str, Any]:
        if conversation_id:
            conv = self.conversations.get(conversation_id)
            if not conv:
                raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Mentor conversation not found.")
            if conv["student_id"] != student_id or conv["project_id"] != project_id:
                raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Forbidden conversation access.")
            return conv
        for c in self.conversations.values():
            if c["project_id"] == project_id and c["student_id"] == student_id:
                return c
        cid = self._next_id("conv")
        conv = {"id": cid, "project_id": project_id, "student_id": student_id, "title": title}
        self.conversations[cid] = conv
        return conv

    def list_conversations(self, project_id: str, student_id: str) -> List[Dict[str, Any]]:
        return [c for c in self.conversations.values() if c["project_id"] == project_id and c["student_id"] == student_id]

    def add_mentor_message(self, payload: Dict[str, Any]) -> Dict[str, Any]:
        msg = {"id": self._next_id("msg"), "created_at": "2026-12-17T00:00:00Z", **payload}
        self.messages.append(msg)
        return msg

    def list_mentor_messages(self, conversation_id: str, student_id: str, limit: int = 50, offset: int = 0) -> List[Dict[str, Any]]:
        rows = [m for m in self.messages if m["conversation_id"] == conversation_id and m["student_id"] == student_id]
        return rows[offset : offset + limit]

    def create_project_document(self, payload: Dict[str, Any]) -> Dict[str, Any]:
        did = self._next_id("doc")
        rec = {"id": did, "created_at": "2026-12-17T00:00:00Z", **payload}
        self.documents[did] = rec
        return rec

    def list_project_documents(self, project_id: str, limit: int = 50, offset: int = 0) -> List[Dict[str, Any]]:
        rows = [d for d in self.documents.values() if d["project_id"] == project_id]
        return rows[offset : offset + limit]

    def get_project_document(self, document_id: str) -> Optional[Dict[str, Any]]:
        return self.documents.get(document_id)

    def try_upload_document_bytes(self, storage_path: str, file_bytes: bytes, content_type: str) -> Optional[str]:
        return storage_path

    def list_faculty_assignments(self, faculty_id: str, limit: int = 100, offset: int = 0) -> List[Dict[str, Any]]:
        rows = [a for a in self.assignments if a["faculty_id"] == faculty_id]
        return rows[offset : offset + limit]

    def assign_faculty_to_project(self, faculty_id: str, project_id: str, assigned_by: str) -> Dict[str, Any]:
        faculty = self.get_profile(faculty_id)
        if not faculty or faculty.get("role") not in ("faculty", "admin"):
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Target supervisor must have faculty/admin role.")
        proj = self.get_project(project_id)
        if not proj:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Project not found.")
        if any(a["faculty_id"] == faculty_id and a["project_id"] == project_id for a in self.assignments):
            raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Duplicate assignment.")
        rec = {
            "id": self._next_id("assign"),
            "faculty_id": faculty_id,
            "student_id": proj["student_id"],
            "project_id": project_id,
            "assigned_by": assigned_by,
            "status": "active",
        }
        self.assignments.append(rec)
        return rec

    def create_faculty_review(self, payload: Dict[str, Any]) -> Dict[str, Any]:
        rec = {"id": self._next_id("rev"), "created_at": "2026-12-17T00:00:00Z", **payload}
        self.reviews.insert(0, rec)
        return rec

    def list_faculty_reviews(self, project_id: str) -> List[Dict[str, Any]]:
        return [r for r in self.reviews if r["project_id"] == project_id]


class MockGeminiService(GeminiService):
    """Deterministic Gemini mock returning schema-validated Pydantic models for API tests."""

    def __init__(self) -> None:
        super().__init__(Settings(gemini_api_key="test-key", gemini_model="gemini-3.5-flash"))

    def generate_structured(self, *, system_instruction: str, prompt: str, response_schema, temperature: float = 0.2, max_retries: int = 2):
        name = response_schema.__name__
        if name == "SkillAssessmentAIAnalysis":
            return response_schema(
                technical_knowledge_score=74.0,
                programming_skill_score=80.0,
                subject_knowledge_score=70.0,
                overall_score=75.4,
                experience_level="intermediate",
                strengths=["Python fundamentals", "REST API design"],
                learning_requirements=["PostgreSQL Row Level Security", "Async testing"],
                ai_summary="Solid intermediate foundation in Python and APIs.",
            )
        if name == "SkillAnalysisOutput":
            return response_schema(
                student_readiness_level="Intermediate",
                matching_skills=["Python", "React"],
                skill_gaps=["FastAPI JWT verification"],
                recommended_prep_topics=["Supabase Auth JWT verification"],
                summary="Student is well-positioned to build this project.",
            )
        if name == "FeasibilityAgentOutput":
            return response_schema(
                feasibility_score=84.0,
                complexity_level="Medium",
                rubric_breakdown={
                    "technical_clarity_score": 22.0,
                    "skill_alignment_score": 21.0,
                    "timeline_realism_score": 20.0,
                    "resource_availability_score": 21.0,
                    "scoring_notes": "Well-scoped 8-week academic project.",
                },
                estimated_development_time="7-8 weeks at 12 hours/week",
                resource_requirements=["Supabase", "Google Gemini API", "Git"],
                strengths=["Clear problem statement", "Modular architecture"],
                limitations=["Single-student bandwidth"],
                potential_challenges=["Handling Gemini JSON validation edge cases"],
                recommendations=["Deliver MVP auth + blueprint flow by Week 3"],
                explanation="Score 84/100 reflects strong technical clarity.",
            )
        if name == "ScopeAgentOutput":
            return response_schema(
                objectives=["Build student onboarding", "Generate AI project blueprints"],
                problem_statement="Students lack structured academic project planning.",
                functional_requirements=[
                    "The system shall authenticate users via Supabase.",
                    "The system shall generate structured project blueprints via Gemini.",
                    "The system shall track task completion and milestone progress.",
                ],
                non_functional_requirements=[
                    "Protected API endpoints shall verify JWT tokens.",
                    "UI shall display loading and error states.",
                ],
                main_modules=[
                    {"name": "Auth & Onboarding", "description": "Profile and assessment", "key_responsibilities": ["JWT auth", "Skill capture"]},
                    {"name": "AI Planning Engine", "description": "Multi-agent blueprint pipeline", "key_responsibilities": ["Feasibility", "Timeline"]},
                ],
                expected_deliverables=["Working web app", "SQL migrations", "Final report"],
                project_limitations=["Requires active internet for Gemini API"],
                future_enhancements=["Team collaboration workspaces"],
            )
        if name == "TechnologyAgentOutput":
            choice = lambda n, c: {"name": n, "category": c, "reason": "Fits academic scope", "fit_with_student_skills": "Matches Python/React skills", "time_to_learn": "1 week"}
            return response_schema(
                frontend=[choice("React + TypeScript + Vite", "Frontend")],
                backend=[choice("Python FastAPI", "Backend")],
                database=[choice("Supabase PostgreSQL", "Database")],
                ai_ml=[choice("Google Gemini API", "AI")],
                deployment=[choice("Vercel + Render", "Deployment")],
                overall_rationale="Unified TypeScript + Python stack minimizes context switching.",
            )
        if name == "TimelineAgentOutput":
            return response_schema(
                total_weeks=2,
                milestones=[
                    {
                        "week_number": 1,
                        "title": "Foundation & Auth",
                        "description": "Set up schema and auth",
                        "tasks": [
                            {"title": "Configure Supabase tables", "description": "Apply SQL migrations", "estimated_hours": 4.0},
                            {"title": "Implement login UI", "description": "Connect Supabase Auth", "estimated_hours": 4.0},
                        ],
                        "expected_deliverables": ["Working auth flow"],
                        "estimated_hours": 8.0,
                        "dependencies": [],
                        "completion_criteria": "Users can register and authenticate",
                    },
                    {
                        "week_number": 2,
                        "title": "Core Features & Testing",
                        "description": "Build endpoints and tests",
                        "tasks": [
                            {"title": "Build API routes", "description": "Implement FastAPI endpoints", "estimated_hours": 5.0},
                            {"title": "Write automated tests", "description": "Verify workflows", "estimated_hours": 4.0},
                        ],
                        "expected_deliverables": ["Passing test suite"],
                        "estimated_hours": 9.0,
                        "dependencies": ["Week 1: Foundation & Auth"],
                        "completion_criteria": "All tests pass",
                    },
                ],
                planning_notes="Two-week phased plan.",
            )
        if name == "RiskAssessmentAgentOutput":
            return response_schema(
                overall_risk_level="Medium",
                risks=[
                    {
                        "category": "Technical Challenges",
                        "risk_description": "LLM JSON output variance",
                        "probability": "Medium",
                        "impact": "Medium",
                        "risk_level": "Medium",
                        "mitigation_strategy": "Enforce Pydantic schema validation with retries",
                        "recommended_action": "Add unit tests for malformed responses",
                    },
                    {
                        "category": "Development Delay",
                        "risk_description": "Scope creep during UI polish",
                        "probability": "Low",
                        "impact": "High",
                        "risk_level": "Medium",
                        "mitigation_strategy": "Track weekly check-ins strictly",
                        "recommended_action": "Prioritize MVP workflows first",
                    },
                ],
                summary="Manageable medium risk profile.",
            )
        if name == "MentorAgentOutput":
            return response_schema(
                reply="Focus on completing Week 1 database setup before connecting the frontend.",
                concepts_explained=["Row Level Security"],
                suggested_steps=["Verify Supabase JWT secret", "Test /api/auth/me"],
                learning_resources=["FastAPI Security Documentation"],
                timeline_alignment_note="Aligned with Week 1 Foundation & Auth milestone.",
            )
        if name == "CheckinAIFeedback":
            return response_schema(
                progress_assessment="Week 1 experienced minor delays on schema testing.",
                feedback_summary="Good progress on auth; prioritize finishing remaining Week 1 tasks.",
                actionable_next_steps=["Complete SQL RLS verification"],
                blocker_resolutions=["Use TestClient with mocked DB for isolated validation"],
                plan_adjustment={
                    "adjustment_needed": True,
                    "impact_analysis": "Shifts Week 2 deliverables by 1 week if unaddressed.",
                    "revised_timeline_summary": "Move Week 2 milestone to Week 3 to preserve quality.",
                    "milestone_changes": [
                        {
                            "week_number": 2,
                            "new_week_number": 3,
                            "title": "Core Features & Testing (Revised)",
                            "revised_tasks": ["Complete API routes", "Run full integration suite"],
                            "revised_due_date": "2027-01-10",
                            "reason": "Accommodate delayed Week 1 testing",
                        }
                    ],
                    "additional_learning_activities": ["Review pytest fixture patterns"],
                    "requires_student_approval": True,
                },
            )
        if name == "GeneratedDocumentOutput":
            return response_schema(
                title="Project Synopsis: Smart Study Assistant",
                sections=[
                    {"heading": "1. Introduction", "body": "Grounded in stored project specification."},
                    {"heading": "2. Progress Overview", "body": "Reflects actual task completion metrics."},
                ],
                markdown_content="# Project Synopsis: Smart Study Assistant\n\n## 1. Introduction\nGrounded in stored project specification.",
            )
        if name == "ProjectHealthSummaryOutput":
            return response_schema(
                overall_status="Needs Attention",
                progress_percentage=0.0,
                completed_milestones=0,
                pending_milestones=2,
                identified_risks_summary=["LLM JSON output variance"],
                delay_analysis="Student reported minor delay in Week 1.",
                recommended_faculty_actions=["Review revised Week 3 timeline with student"],
                executive_summary="Project is active with a pending timeline revision.",
            )
        raise AssertionError(f"Unhandled schema in MockGeminiService: {name}")


@pytest.fixture()
def test_env():
    db = InMemorySupabaseService()
    gemini = MockGeminiService()
    settings = Settings(
        supabase_url=TEST_SUPABASE_URL,
        supabase_service_role_key="service-role",
        supabase_jwt_secret=TEST_JWT_SECRET,
        gemini_api_key="test-key",
        gemini_model="gemini-3.5-flash",
    )
    app.dependency_overrides[get_settings] = lambda: settings
    app.dependency_overrides[get_supabase_service] = lambda: db
    app.dependency_overrides[get_gemini_service] = lambda: gemini
    client = TestClient(app)
    yield client, db, gemini
    app.dependency_overrides.clear()
