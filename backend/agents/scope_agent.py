
from agents.ai_helper import get_project_text


def define_scope(project: dict) -> dict:
    text = get_project_text(project)
    title = project.get("title", "Academic Project")

    core_features = [
        "Collect and validate user inputs.",
        "Process and store project information.",
        "Display results in a clear user interface.",
        "Handle errors and invalid inputs.",
    ]

    if any(word in text for word in ["ai", "machine learning", "prediction", "classification"]):
        core_features.append("Provide the planned AI or data-analysis functionality.")
    if any(word in text for word in ["health", "medical", "patient", "hospital"]):
        core_features.append("Protect sensitive information and communicate system limitations.")
    if any(word in text for word in ["student", "teacher", "faculty", "academic"]):
        core_features.append("Support the relevant student or faculty workflow.")
    if any(word in text for word in ["login", "register", "account", "user"]):
        core_features.append("Provide user registration and login where required.")

    return {
        "objective": (
            f"Design and develop {title} to address the stated problem "
            "with a manageable, testable academic-project scope."
        ),
        "target_users": [
            "The user groups identified in the project requirements"
        ],
        "core_features": core_features,
        "optional_features": [
            "Advanced reports and visualizations",
            "Additional user roles and permissions",
            "Notifications or export functionality",
        ],
        "functional_requirements": [
            "The system must accept the required project inputs.",
            "The system must validate inputs before processing.",
            "The system must produce and display the expected output.",
            "The system must handle errors without crashing.",
            "The system must store information when persistence is required.",
        ],
        "out_of_scope": [
            "Features not essential to the first working version",
            "Large-scale production deployment unless explicitly required",
            "Unvalidated claims about system accuracy or performance",
        ],
        "deliverables": [
            "Requirements and project scope document",
            "System design and architecture",
            "Working application prototype",
            "Source code and setup instructions",
            "Testing report and final project documentation",
            "Final demonstration or presentation",
        ],
        "note": (
            "This scope is generated using local rules and project keywords. "
            "Review it against your actual requirements."
        ),
    }
