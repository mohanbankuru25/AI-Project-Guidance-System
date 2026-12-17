from datetime import datetime, timezone
from typing import Any, Dict, List


def compute_project_progress(
    milestones: List[Dict[str, Any]],
    tasks: List[Dict[str, Any]],
) -> Dict[str, Any]:
    """Compute real project progress strictly from stored milestones and tasks."""
    total_tasks = len(tasks)
    completed_tasks = sum(
        1 for t in tasks if t.get("is_completed") or t.get("status") == "completed"
    )
    delayed_tasks = sum(1 for t in tasks if t.get("status") == "delayed")
    pending_tasks = total_tasks - completed_tasks

    total_milestones = len(milestones)
    completed_milestones = sum(
        1 for m in milestones if m.get("status") == "completed"
    )
    delayed_milestones = sum(
        1 for m in milestones if m.get("status") == "delayed"
    )

    if total_tasks > 0:
        progress_percentage = round((completed_tasks / total_tasks) * 100.0, 2)
    elif total_milestones > 0:
        progress_percentage = round((completed_milestones / total_milestones) * 100.0, 2)
    else:
        progress_percentage = 0.0

    # Determine derived project status
    if (total_tasks > 0 and completed_tasks == total_tasks) or (
        total_tasks == 0 and total_milestones > 0 and completed_milestones == total_milestones
    ):
        derived_status = "completed"
    elif delayed_tasks > 0 or delayed_milestones > 0:
        derived_status = "delayed"
    elif completed_tasks > 0 or any(
        t.get("status") == "in_progress" for t in tasks
    ) or any(m.get("status") == "in_progress" for m in milestones):
        derived_status = "in_progress"
    elif total_milestones > 0:
        derived_status = "planned"
    else:
        derived_status = "submitted"

    return {
        "total_tasks": total_tasks,
        "completed_tasks": completed_tasks,
        "pending_tasks": pending_tasks,
        "delayed_tasks": delayed_tasks,
        "total_milestones": total_milestones,
        "completed_milestones": completed_milestones,
        "delayed_milestones": delayed_milestones,
        "progress_percentage": progress_percentage,
        "derived_status": derived_status,
        "calculated_at": datetime.now(timezone.utc).isoformat(),
    }


def sync_milestone_status_from_tasks(
    milestone: Dict[str, Any],
    milestone_tasks: List[Dict[str, Any]],
) -> str:
    """Derive a milestone's status from its child tasks when tasks exist."""
    if not milestone_tasks:
        return milestone.get("status", "pending")

    if all(t.get("is_completed") or t.get("status") == "completed" for t in milestone_tasks):
        return "completed"
    if any(t.get("status") == "delayed" for t in milestone_tasks):
        return "delayed"
    if any(
        t.get("is_completed") or t.get("status") in ("completed", "in_progress")
        for t in milestone_tasks
    ):
        return "in_progress"
    return "pending"
