
from agents.ai_helper import get_duration_weeks


def plan_timeline(project: dict) -> dict:
    total_weeks = get_duration_weeks(project)

    phases = [
        ("Requirements analysis", "Gather requirements, define objectives, and finalize scope."),
        ("Research and planning", "Review related work, identify resources, and plan tasks."),
        ("System design", "Prepare architecture, workflows, database design, and interface sketches."),
        ("Core development", "Implement the essential application features."),
        ("Integration", "Connect modules, APIs, database, and user interface."),
        ("Testing", "Test expected behavior, invalid inputs, and integration scenarios."),
        ("Refinement", "Fix issues, improve usability, and review the results."),
        ("Documentation and presentation", "Prepare the report, user instructions, and final demonstration."),
    ]

    milestones = []
    for index in range(total_weeks):
        phase_index = min(
            index * len(phases) // total_weeks,
            len(phases) - 1,
        )
        title, task = phases[phase_index]

        milestones.append({
            "week": index + 1,
            "title": title,
            "tasks": [task],
            "deliverables": [
                f"Week {index + 1} progress update and completed tasks"
            ],
        })

    return {
        "total_weeks": total_weeks,
        "milestones": milestones,
        "testing_plan": [
            "Test valid and invalid inputs.",
            "Test each module independently.",
            "Test API and database integration where applicable.",
            "Record defects and verify fixes.",
        ],
        "documentation_tasks": [
            "Document requirements and design.",
            "Record implementation decisions and setup instructions.",
            "Prepare test cases, results, and screenshots.",
        ],
        "final_review": [
            "Verify the required features against the project scope.",
            "Review known limitations and future improvements.",
            "Prepare the final demonstration and presentation.",
        ],
        "note": (
            "This is an automatically generated rule-based schedule. "
            "Milestones should be adjusted to match actual progress and deadlines."
        ),
    }
