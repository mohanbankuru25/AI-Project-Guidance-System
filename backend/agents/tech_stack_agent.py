
from agents.ai_helper import get_project_text


def recommend_tech_stack(project: dict) -> dict:
    text = get_project_text(project)
    supplied = str(project.get("technology", "")).strip()
    skills = str(project.get("skills", "")).strip()

    if "flutter" in text:
        frontend = "Flutter"
    elif any(word in text for word in ["website", "web app", "web application"]):
        frontend = "HTML, CSS and JavaScript"
    else:
        frontend = "Choose a frontend framework based on the required interface"

    if "fastapi" in text or "python" in text:
        backend = "Python with FastAPI"
    else:
        backend = "Python with FastAPI (suggested option)"

    if "firebase" in text:
        database = "Firebase"
    elif "mongodb" in text:
        database = "MongoDB"
    elif any(word in text for word in ["mysql", "sql", "relational database"]):
        database = "MySQL"
    else:
        database = "MySQL for relational data, or SQLite for a small local prototype"

    ai_tools = []
    if any(word in text for word in ["ai", "machine learning", "deep learning", "prediction", "classification"]):
        ai_tools = [
            "scikit-learn for traditional machine learning",
            "pandas and NumPy for data processing",
        ]
        if any(word in text for word in ["image", "mri", "tumour", "tumor"]):
            ai_tools.append("PyTorch or TensorFlow for deep learning, if needed")

    recommendations = [
        {
            "technology": frontend,
            "purpose": "Build the user interface",
            "reason": "Selected as a practical starting point based on the project keywords.",
        },
        {
            "technology": backend,
            "purpose": "Implement API endpoints and application logic",
            "reason": "Python supports modular development and integrates with many data tools.",
        },
        {
            "technology": database,
            "purpose": "Store application data",
            "reason": "The final choice depends on data structure, deployment, and project requirements.",
        },
    ]

    return {
        "frontend": frontend,
        "backend": backend,
        "database": database,
        "ai_ml_tools": ai_tools,
        "other_tools": ["Git and GitHub for version control", "Postman or Swagger for API testing"],
        "recommendations": recommendations,
        "alternatives": [
            "Flask as an alternative Python backend",
            "SQLite for simpler local development",
            "React as an alternative web frontend",
        ],
        "estimated_complexity": (
            "High" if any(word in text for word in ["deep learning", "real-time", "blockchain"])
            else "Medium"
        ),
        "student_skills_considered": skills or "No skills were provided.",
        "technologies_provided_by_student": supplied or "None specified.",
        "note": (
            "Recommendations are rule-based suggestions, not an automatic compatibility "
            "or performance assessment. Confirm them against project requirements."
        ),
    }
