import logging
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional
import httpx
from supabase.client import ClientOptions
from fastapi import HTTPException, status
from supabase import Client, create_client

from app.core.config import Settings, get_settings
from app.services.progress_service import (
    compute_project_progress,
    sync_milestone_status_from_tasks,
)

logger = logging.getLogger(__name__)


class SupabaseConfigurationError(RuntimeError):
    """Raised when Supabase credentials are missing or unconfigured."""


def calculate_profile_completed(
    profile_data: Dict[str, Any],
    skills_data: Dict[str, Any] | None,
    role: str,
) -> bool:
    """Compute profile completion deterministically from required fields."""
    required_profile_fields = (
        profile_data.get("full_name"),
        profile_data.get("college_name"),
        profile_data.get("department"),
        profile_data.get("degree"),
        profile_data.get("year_of_study"),
    )
    if not all(isinstance(v, str) and v.strip() for v in required_profile_fields):
        return False

    if role == "student":
        skills = skills_data or {}
        has_tech = bool(skills.get("technical_skills"))
        has_langs = bool(skills.get("programming_languages"))
        has_interests = bool(skills.get("areas_of_interest"))
        return has_tech and has_langs and has_interests

    return True


class SupabaseService:
    """Server-side repository wrapping Supabase PostgreSQL and Storage."""

    def __init__(self, settings: Settings | None = None) -> None:
        self.settings = settings or get_settings()
        self._client: Client | None = None
        self._http_client: httpx.Client | None = None
    @property
    def client(self) -> Client:
        if self._client is None:
            url = (self.settings.supabase_url or "").strip()
            key = (self.settings.supabase_service_role_key or "").strip()

            if (
                not url
                or not key
                or "your-project" in url
                or key.startswith("your-")
            ):
                raise SupabaseConfigurationError(
                    "SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY "
                    "must be configured in backend/.env."
                )

            self._http_client = httpx.Client(
                http2=False,
                timeout=httpx.Timeout(30.0, connect=10.0),
                limits=httpx.Limits(
                    max_connections=20,
                    max_keepalive_connections=5,
                    keepalive_expiry=15.0,
                ),
            )

            options = ClientOptions(
                httpx_client=self._http_client
            )

            self._client = create_client(
                url,
                key,
                options=options,
            )

            logger.info("Supabase client initialized using HTTP/1.1")

        return self._client

    # ---------------- PROFILES & SKILLS ----------------

    def get_profile(self, user_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("profiles")
            .select("*")
            .eq("id", user_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None
    def get_profile_by_username(
        self, username: str
    ) -> Optional[Dict[str, Any]]:
        normalized_username = username.strip().lower()

        res = (
            self.client.table("profiles")
            .select("id, email, username, role")
            .eq("username", normalized_username)
            .limit(1)
            .execute()
        )

        return res.data[0] if res.data else None

    def get_profiles_by_ids(self, user_ids: List[str]) -> Dict[str, Dict[str, Any]]:
        clean_ids = list({uid for uid in user_ids if uid})
        if not clean_ids:
            return {}
        res = self.client.table("profiles").select("*").in_("id", clean_ids).execute()
        return {row["id"]: row for row in (res.data or [])}

    
    def ensure_profile(
        self,
        *,
        user_id: str,
        email: str,
        full_name: str,
        username: Optional[str] = None,
    ) -> Dict[str, Any]:
        existing = self.get_profile(user_id)

        if existing:
            return existing

        profile_data = {
            "id": user_id,
            "email": email,
            "full_name": full_name,
            "username": username.strip().lower() if username else None,
            "role": "student",
            "profile_completed": False,
        }

        res = (
            self.client.table("profiles")
            .insert(profile_data)
            .execute()
        )

        return res.data[0]


    def get_student_skills(self, user_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("student_skills")
            .select("*")
            .eq("user_id", user_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    def upsert_profile_and_skills(
        self,
        user_id: str,
        profile_payload: Dict[str, Any],
        skills_payload: Dict[str, Any],
    ) -> Dict[str, Any]:
        existing_profile = self.get_profile(user_id) or {}
        role = existing_profile.get("role", "student")
        is_completed = calculate_profile_completed(profile_payload, skills_payload, role)

        profile_res = (
            self.client.table("profiles")
            .update({**profile_payload, "profile_completed": is_completed})
            .eq("id", user_id)
            .execute()
        )
        profile = profile_res.data[0] if profile_res.data else self.get_profile(user_id)

        skills_res = (
            self.client.table("student_skills")
            .upsert({"user_id": user_id, **skills_payload}, on_conflict="user_id")
            .execute()
        )
        skills = skills_res.data[0] if skills_res.data else self.get_student_skills(user_id)
        return {**(profile or {}), **(skills or {}), "id": user_id, "profile_completed": is_completed}

    # ---------------- ADMIN OPERATIONS ----------------

    def list_all_profiles(self, limit: int = 100, offset: int = 0) -> List[Dict[str, Any]]:
        res = (
            self.client.table("profiles")
            .select("*")
            .order("created_at", desc=True)
            .range(offset, offset + limit - 1)
            .execute()
        )
        return res.data or []

    def update_user_role(self, target_user_id: str, new_role: str) -> Optional[Dict[str, Any]]:
        if new_role not in ("student", "faculty", "admin"):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid role specified.",
            )
        res = (
            self.client.table("profiles")
            .update({"role": new_role})
            .eq("id", target_user_id)
            .execute()
        )
        return res.data[0] if res.data else None

    def list_all_projects(self, limit: int = 100, offset: int = 0) -> List[Dict[str, Any]]:
        res = (
            self.client.table("projects")
            .select("*")
            .order("created_at", desc=True)
            .range(offset, offset + limit - 1)
            .execute()
        )
        return res.data or []

    def list_all_assignments(self, limit: int = 200, offset: int = 0) -> List[Dict[str, Any]]:
        res = (
            self.client.table("faculty_assignments")
            .select("*")
            .order("created_at", desc=True)
            .range(offset, offset + limit - 1)
            .execute()
        )
        return res.data or []

    def delete_faculty_assignment(self, assignment_id: str) -> bool:
        res = (
            self.client.table("faculty_assignments")
            .delete()
            .eq("id", assignment_id)
            .execute()
        )
        return bool(res.data)

    # ---------------- SKILL ASSESSMENTS ----------------

    def create_skill_assessment(self, user_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = (
            self.client.table("skill_assessments")
            .insert({"user_id": user_id, **payload})
            .execute()
        )
        return res.data[0]

    def list_skill_assessments(
        self, user_id: str, limit: int = 25, offset: int = 0
    ) -> List[Dict[str, Any]]:
        res = (
            self.client.table("skill_assessments")
            .select("*")
            .eq("user_id", user_id)
            .order("created_at", desc=True)
            .range(offset, offset + limit - 1)
            .execute()
        )
        return res.data or []

    def get_latest_skill_assessment(self, user_id: str) -> Optional[Dict[str, Any]]:
        rows = self.list_skill_assessments(user_id, limit=1, offset=0)
        return rows[0] if rows else None

    # ---------------- PROJECTS & AUTHORIZATION ----------------

    def create_project(self, student_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = (
            self.client.table("projects")
            .insert({"student_id": student_id, **payload})
            .execute()
        )
        return res.data[0]

    def list_student_projects(
        self, student_id: str, limit: int = 50, offset: int = 0
    ) -> List[Dict[str, Any]]:
        res = (
            self.client.table("projects")
            .select("*")
            .eq("student_id", student_id)
            .order("created_at", desc=True)
            .range(offset, offset + limit - 1)
            .execute()
        )
        return res.data or []

    def list_projects_by_ids(self, project_ids: List[str]) -> Dict[str, Dict[str, Any]]:
        clean_ids = list({pid for pid in project_ids if pid})
        if not clean_ids:
            return {}
        res = self.client.table("projects").select("*").in_("id", clean_ids).execute()
        return {row["id"]: row for row in (res.data or [])}

    def get_project(self, project_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("projects")
            .select("*")
            .eq("id", project_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    def update_project(self, project_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = (
            self.client.table("projects")
            .update(payload)
            .eq("id", project_id)
            .execute()
        )
        return res.data[0]

    def is_faculty_assigned_to_project(self, faculty_id: str, project_id: str) -> bool:
        res = (
            self.client.table("faculty_assignments")
            .select("id")
            .eq("faculty_id", faculty_id)
            .eq("project_id", project_id)
            .in_("status", ["active", "completed"])
            .limit(1)
            .execute()
        )
        return bool(res.data)

    def verify_project_access(
        self,
        project_id: str,
        user_id: str,
        user_role: str,
        require_owner: bool = False,
    ) -> Dict[str, Any]:
        project = self.get_project(project_id)
        if not project:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Project not found.",
            )

        if project["student_id"] == user_id:
            return project

        if not require_owner and user_role in ("faculty", "admin"):
            if user_role == "admin" or self.is_faculty_assigned_to_project(user_id, project_id):
                return project

        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You do not have permission to access this project.",
        )

    # ---------------- BLUEPRINT, SCOPE, TECH STACK ----------------

    def upsert_project_blueprint(self, project_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = (
            self.client.table("project_blueprints")
            .upsert({"project_id": project_id, **payload}, on_conflict="project_id")
            .execute()
        )
        return res.data[0]

    def set_blueprint_generation_status(
        self,
        project_id: str,
        status_val: str,
        error_msg: Optional[str] = None,
        ai_model: str = "",
    ) -> Optional[Dict[str, Any]]:
        existing = self.get_project_blueprint(project_id)
        if existing:
            res = (
                self.client.table("project_blueprints")
                .update(
                    {
                        "generation_status": status_val,
                        "generation_error": error_msg,
                        **({"last_generated_at": datetime.now(timezone.utc).isoformat()} if status_val == "completed" else {}),
                    }
                )
                .eq("project_id", project_id)
                .execute()
            )
            return res.data[0] if res.data else None

        if status_val in ("generating", "failed"):
            res = (
                self.client.table("project_blueprints")
                .insert(
                    {
                        "project_id": project_id,
                        "feasibility_score": 0,
                        "complexity_level": "Medium",
                        "estimated_development_time": "Pending",
                        "feasibility_explanation": error_msg or "Blueprint generation in progress.",
                        "ai_model": ai_model or "pending",
                        "generation_status": status_val,
                        "generation_error": error_msg,
                    }
                )
                .execute()
            )
            return res.data[0] if res.data else None
        return None

    def get_project_blueprint(self, project_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("project_blueprints")
            .select("*")
            .eq("project_id", project_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    def upsert_project_scope(self, project_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = (
            self.client.table("project_scope")
            .upsert({"project_id": project_id, **payload}, on_conflict="project_id")
            .execute()
        )
        return res.data[0]

    def get_project_scope(self, project_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("project_scope")
            .select("*")
            .eq("project_id", project_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    def upsert_technology_recommendations(
        self, project_id: str, payload: Dict[str, Any]
    ) -> Dict[str, Any]:
        res = (
            self.client.table("technology_recommendations")
            .upsert({"project_id": project_id, **payload}, on_conflict="project_id")
            .execute()
        )
        return res.data[0]

    def get_technology_recommendations(self, project_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("technology_recommendations")
            .select("*")
            .eq("project_id", project_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    # ---------------- MILESTONES & TASKS ----------------

    def upsert_project_milestones_preserving_progress(
        self,
        project_id: str,
        milestones_with_tasks: List[Dict[str, Any]],
    ) -> List[Dict[str, Any]]:
        """
        Regenerate/update AI milestones without losing completed tasks or blocking
        multiple milestones per week.
        - Completed milestones and completed tasks are preserved untouched.
        - Uncompleted milestones match by (week_number, title) first, then unmatched
          milestones in that week; incomplete tasks are refreshed cleanly.
        """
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
                existing_tasks = existing.get("tasks", [])
                completed_tasks = [
                    t for t in existing_tasks if t.get("is_completed") or t.get("status") == "completed"
                ]
                incomplete_ids = [
                    t["id"]
                    for t in existing_tasks
                    if not (t.get("is_completed") or t.get("status") == "completed")
                ]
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
                        "revised_plan": {
                            "week_number": week_num,
                            "title": item["title"],
                            "tasks": new_tasks,
                        },
                        "is_revised": bool(completed_tasks),
                    },
                )

                if incomplete_ids:
                    self.client.table("project_tasks").delete().in_("id", incomplete_ids).execute()

                completed_titles = {t["title"].strip().lower() for t in completed_tasks}
                tasks_to_insert = [
                    {
                        "project_id": project_id,
                        "milestone_id": existing["id"],
                        "title": t["title"],
                        "description": t.get("description", ""),
                        "estimated_hours": t.get("estimated_hours", 2.0),
                        "status": "pending",
                        "is_completed": False,
                    }
                    for t in new_tasks
                    if t["title"].strip().lower() not in completed_titles
                ]
                if tasks_to_insert:
                    self.client.table("project_tasks").insert(tasks_to_insert).execute()
            else:
                milestone_res = (
                    self.client.table("project_milestones")
                    .insert(
                        {
                            "project_id": project_id,
                            **item,
                            "original_plan": {
                                "week_number": week_num,
                                "title": item["title"],
                                "description": item.get("description"),
                                "expected_deliverables": item.get("expected_deliverables", []),
                                "estimated_hours": item.get("estimated_hours", 10),
                                "tasks": new_tasks,
                            },
                        }
                    )
                    .execute()
                )
                milestone = milestone_res.data[0]
                if new_tasks:
                    task_rows = [
                        {
                            "project_id": project_id,
                            "milestone_id": milestone["id"],
                            "title": t["title"],
                            "description": t.get("description", ""),
                            "estimated_hours": t.get("estimated_hours", 2.0),
                            "status": "pending",
                            "is_completed": False,
                        }
                        for t in new_tasks
                    ]
                    self.client.table("project_tasks").insert(task_rows).execute()

        return self.list_milestones(project_id)

    def list_milestones(self, project_id: str) -> List[Dict[str, Any]]:
        milestones_res = (
            self.client.table("project_milestones")
            .select("*")
            .eq("project_id", project_id)
            .order("week_number")
            .execute()
        )
        milestones = milestones_res.data or []
        tasks_res = (
            self.client.table("project_tasks")
            .select("*")
            .eq("project_id", project_id)
            .order("created_at")
            .execute()
        )
        tasks = tasks_res.data or []
        tasks_by_milestone: Dict[str, List[Dict[str, Any]]] = {}
        for t in tasks:
            tasks_by_milestone.setdefault(t["milestone_id"], []).append(t)

        for m in milestones:
            m["tasks"] = tasks_by_milestone.get(m["id"], [])
        return milestones

    def list_milestones_for_projects(
        self, project_ids: List[str]
    ) -> Dict[str, List[Dict[str, Any]]]:
        clean_ids = list({pid for pid in project_ids if pid})
        if not clean_ids:
            return {}
        ms_rows = (
            self.client.table("project_milestones")
            .select("*")
            .in_("project_id", clean_ids)
            .order("week_number")
            .execute()
            .data
            or []
        )
        task_rows = (
            self.client.table("project_tasks")
            .select("*")
            .in_("project_id", clean_ids)
            .order("created_at")
            .execute()
            .data
            or []
        )
        tasks_by_ms: Dict[str, List[Dict[str, Any]]] = {}
        for t in task_rows:
            tasks_by_ms.setdefault(t["milestone_id"], []).append(t)

        by_proj: Dict[str, List[Dict[str, Any]]] = {pid: [] for pid in clean_ids}
        for m in ms_rows:
            m["tasks"] = tasks_by_ms.get(m["id"], [])
            by_proj.setdefault(m["project_id"], []).append(m)
        return by_proj

    def list_tasks(self, project_id: str) -> List[Dict[str, Any]]:
        res = (
            self.client.table("project_tasks")
            .select("*")
            .eq("project_id", project_id)
            .order("created_at")
            .execute()
        )
        return res.data or []

    def create_milestone(self, project_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = (
            self.client.table("project_milestones")
            .insert(
                {
                    "project_id": project_id,
                    **payload,
                    "original_plan": payload,
                }
            )
            .execute()
        )
        m = res.data[0]
        m["tasks"] = []
        return m

    def update_milestone(self, milestone_id: str, payload: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("project_milestones")
            .update(payload)
            .eq("id", milestone_id)
            .execute()
        )
        return res.data[0] if res.data else None

    def get_milestone(self, milestone_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("project_milestones")
            .select("*")
            .eq("id", milestone_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    def create_task(self, project_id: str, milestone_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = (
            self.client.table("project_tasks")
            .insert(
                {
                    "project_id": project_id,
                    "milestone_id": milestone_id,
                    **payload,
                }
            )
            .execute()
        )
        return res.data[0]

    def get_task(self, task_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("project_tasks")
            .select("*")
            .eq("id", task_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    def update_task(self, task_id: str, payload: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        update_data = dict(payload)
        if "is_completed" in update_data:
            if update_data["is_completed"]:
                update_data["status"] = "completed"
                update_data["completed_at"] = datetime.now(timezone.utc).isoformat()
            else:
                if update_data.get("status") == "completed":
                    update_data["status"] = "pending"
                update_data["completed_at"] = None
        elif update_data.get("status") == "completed":
            update_data["is_completed"] = True
            update_data["completed_at"] = datetime.now(timezone.utc).isoformat()
        elif update_data.get("status") in ("pending", "in_progress", "delayed"):
            update_data["is_completed"] = False
            update_data["completed_at"] = None

        res = (
            self.client.table("project_tasks")
            .update(update_data)
            .eq("id", task_id)
            .execute()
        )
        return res.data[0] if res.data else None

    def recalculate_and_record_progress(
        self,
        project_id: str,
        recorded_by: Optional[str] = None,
        week_number: Optional[int] = None,
        snapshot_note: Optional[str] = None,
    ) -> Dict[str, Any]:
        milestones = self.list_milestones(project_id)
        for m in milestones:
            child_tasks = m.get("tasks", [])
            if child_tasks:
                new_m_status = sync_milestone_status_from_tasks(m, child_tasks)
                if new_m_status != m.get("status"):
                    self.update_milestone(m["id"], {"status": new_m_status})
                    m["status"] = new_m_status

        all_tasks = [t for m in milestones for t in m.get("tasks", [])]
        metrics = compute_project_progress(milestones, all_tasks)

        project = self.get_project(project_id)
        current_status = project.get("status") if project else "submitted"
        next_status = metrics["derived_status"]
        if current_status == "archived":
            next_status = "archived"

        self.update_project(
            project_id,
            {
                "progress_percentage": metrics["progress_percentage"],
                "status": next_status,
            },
        )

        self.client.table("project_progress_history").insert(
            {
                "project_id": project_id,
                "recorded_by": recorded_by,
                "week_number": week_number,
                "completed_tasks": metrics["completed_tasks"],
                "total_tasks": metrics["total_tasks"],
                "completed_milestones": metrics["completed_milestones"],
                "total_milestones": metrics["total_milestones"],
                "delayed_tasks": metrics["delayed_tasks"],
                "progress_percentage": metrics["progress_percentage"],
                "snapshot_note": snapshot_note or "Progress recalculated from task and milestone completion",
            }
        ).execute()

        return metrics

    def get_progress_history(
        self, project_id: str, limit: int = 50, offset: int = 0
    ) -> List[Dict[str, Any]]:
        res = (
            self.client.table("project_progress_history")
            .select("*")
            .eq("project_id", project_id)
            .order("created_at", desc=False)
            .range(offset, offset + limit - 1)
            .execute()
        )
        return res.data or []

    # ---------------- RISKS ----------------

    def replace_project_risks(
        self, project_id: str, risks: List[Dict[str, Any]], overall_risk_level: str
    ) -> List[Dict[str, Any]]:
        self.client.table("project_risks").delete().eq("project_id", project_id).execute()
        rows = [{"project_id": project_id, **r} for r in risks]
        res = self.client.table("project_risks").insert(rows).execute()
        self.update_project(project_id, {"risk_level": overall_risk_level.lower()})
        return res.data or []

    def list_project_risks(self, project_id: str) -> List[Dict[str, Any]]:
        res = (
            self.client.table("project_risks")
            .select("*")
            .eq("project_id", project_id)
            .order("created_at", desc=True)
            .execute()
        )
        return res.data or []

    def list_risks_for_projects(
        self, project_ids: List[str]
    ) -> Dict[str, List[Dict[str, Any]]]:
        clean_ids = list({pid for pid in project_ids if pid})
        if not clean_ids:
            return {}
        rows = (
            self.client.table("project_risks")
            .select("*")
            .in_("project_id", clean_ids)
            .execute()
            .data
            or []
        )
        by_proj: Dict[str, List[Dict[str, Any]]] = {pid: [] for pid in clean_ids}
        for r in rows:
            by_proj.setdefault(r["project_id"], []).append(r)
        return by_proj

    def update_risk_status(self, risk_id: str, project_id: str, status_val: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("project_risks")
            .update({"status": status_val})
            .eq("id", risk_id)
            .eq("project_id", project_id)
            .execute()
        )
        return res.data[0] if res.data else None

    # ---------------- WEEKLY CHECK-INS & PLAN ADJUSTMENTS ----------------

    def create_weekly_checkin(self, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = self.client.table("weekly_checkins").insert(payload).execute()
        return res.data[0]

    def list_weekly_checkins(
        self, project_id: str, limit: int = 52, offset: int = 0
    ) -> List[Dict[str, Any]]:
        res = (
            self.client.table("weekly_checkins")
            .select("*")
            .eq("project_id", project_id)
            .order("week_number", desc=True)
            .range(offset, offset + limit - 1)
            .execute()
        )
        return res.data or []

    def get_weekly_checkin(self, checkin_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("weekly_checkins")
            .select("*")
            .eq("id", checkin_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    def get_weekly_checkin_by_week(
        self, project_id: str, student_id: str, week_number: int
    ) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("weekly_checkins")
            .select("*")
            .eq("project_id", project_id)
            .eq("student_id", student_id)
            .eq("week_number", week_number)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    def update_weekly_checkin(self, checkin_id: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = (
            self.client.table("weekly_checkins")
            .update(payload)
            .eq("id", checkin_id)
            .execute()
        )
        return res.data[0]

    # ---------------- MENTOR CHAT (STRICTLY PRIVATE TO STUDENT) ----------------

    def get_conversation(self, conversation_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("mentor_conversations")
            .select("*")
            .eq("id", conversation_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    def get_or_create_conversation(
        self,
        project_id: str,
        student_id: str,
        conversation_id: Optional[str] = None,
        title: str = "Project Mentor Session",
    ) -> Dict[str, Any]:
        if conversation_id:
            conv = self.get_conversation(conversation_id)
            if not conv:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail="Mentor conversation not found.",
                )
            if conv["student_id"] != student_id or conv["project_id"] != project_id:
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail="You do not have permission to access this mentor conversation.",
                )
            return conv

        res = (
            self.client.table("mentor_conversations")
            .select("*")
            .eq("project_id", project_id)
            .eq("student_id", student_id)
            .order("created_at", desc=True)
            .limit(1)
            .execute()
        )
        if res.data:
            return res.data[0]

        created = (
            self.client.table("mentor_conversations")
            .insert(
                {
                    "project_id": project_id,
                    "student_id": student_id,
                    "title": title,
                }
            )
            .execute()
        )
        return created.data[0]

    def list_conversations(self, project_id: str, student_id: str) -> List[Dict[str, Any]]:
        res = (
            self.client.table("mentor_conversations")
            .select("*")
            .eq("project_id", project_id)
            .eq("student_id", student_id)
            .order("updated_at", desc=True)
            .execute()
        )
        return res.data or []

    def add_mentor_message(self, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = self.client.table("mentor_messages").insert(payload).execute()
        return res.data[0]

    def list_mentor_messages(
        self, conversation_id: str, student_id: str, limit: int = 50, offset: int = 0
    ) -> List[Dict[str, Any]]:
        res = (
            self.client.table("mentor_messages")
            .select("*")
            .eq("conversation_id", conversation_id)
            .eq("student_id", student_id)
            .order("created_at", desc=False)
            .range(offset, offset + limit - 1)
            .execute()
        )
        return res.data or []

    # ---------------- DOCUMENTS ----------------

    def create_project_document(self, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = self.client.table("project_documents").insert(payload).execute()
        return res.data[0]

    def list_project_documents(
        self, project_id: str, limit: int = 50, offset: int = 0
    ) -> List[Dict[str, Any]]:
        res = (
            self.client.table("project_documents")
            .select("*")
            .eq("project_id", project_id)
            .order("created_at", desc=True)
            .range(offset, offset + limit - 1)
            .execute()
        )
        return res.data or []

    def get_project_document(self, document_id: str) -> Optional[Dict[str, Any]]:
        res = (
            self.client.table("project_documents")
            .select("*")
            .eq("id", document_id)
            .limit(1)
            .execute()
        )
        return res.data[0] if res.data else None

    def try_upload_document_bytes(
        self, storage_path: str, file_bytes: bytes, content_type: str
    ) -> Optional[str]:
        try:
            self.client.storage.from_("project-documents").upload(
                path=storage_path,
                file=file_bytes,
                file_options={"content-type": content_type, "upsert": "true"},
            )
            return storage_path
        except Exception as exc:
            logger.warning("Storage upload skipped/failed for %s: %s", storage_path, exc)
            return None

    # ---------------- FACULTY ASSIGNMENTS & REVIEWS ----------------

    def list_faculty_assignments(
        self, faculty_id: str, limit: int = 100, offset: int = 0
    ) -> List[Dict[str, Any]]:
        res = (
            self.client.table("faculty_assignments")
            .select("*")
            .eq("faculty_id", faculty_id)
            .in_("status", ["active", "completed"])
            .order("created_at", desc=True)
            .range(offset, offset + limit - 1)
            .execute()
        )
        return res.data or []

    def assign_faculty_to_project(
        self, faculty_id: str, project_id: str, assigned_by: str
    ) -> Dict[str, Any]:
        faculty = self.get_profile(faculty_id)
        if not faculty or faculty.get("role") not in ("faculty", "admin"):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Target supervisor must have a faculty or admin role.",
            )
        project = self.get_project(project_id)
        if not project:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Project not found.",
            )

        existing = (
            self.client.table("faculty_assignments")
            .select("*")
            .eq("faculty_id", faculty_id)
            .eq("project_id", project_id)
            .limit(1)
            .execute()
        )
        if existing.data:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="This faculty member is already assigned to the project.",
            )

        res = (
            self.client.table("faculty_assignments")
            .insert(
                {
                    "faculty_id": faculty_id,
                    "student_id": project["student_id"],
                    "project_id": project_id,
                    "assigned_by": assigned_by,
                    "status": "active",
                }
            )
            .execute()
        )
        return res.data[0]

    def create_faculty_review(self, payload: Dict[str, Any]) -> Dict[str, Any]:
        res = self.client.table("faculty_reviews").insert(payload).execute()
        return res.data[0]

    def list_faculty_reviews(self, project_id: str) -> List[Dict[str, Any]]:
        res = (
            self.client.table("faculty_reviews")
            .select("*")
            .eq("project_id", project_id)
            .order("created_at", desc=True)
            .execute()
        )
        return res.data or []


_supabase_service: SupabaseService | None = None


def get_supabase_service() -> SupabaseService:
    global _supabase_service
    if _supabase_service is None:
        _supabase_service = SupabaseService()
    return _supabase_service
