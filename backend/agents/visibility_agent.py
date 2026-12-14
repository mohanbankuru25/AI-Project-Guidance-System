
from agents.ai_helper import get_project_text, get_duration_weeks


def analyze_visibility(project: dict) -> dict:
    text = get_project_text(project)
    weeks = get_duration_weeks(project)

    strengths = [
        "The project has a defined topic that can guide development.",
        "The project can be divided into smaller development tasks.",
    ]
    risks = []
    resources = ["A computer and development environment", "Version control using Git"]

    if any(word in text for word in ["ai", "machine learning", "deep learning", "prediction"]):
        strengths.append("AI or data-driven functionality can be developed as a separate module.")
        risks.append("Model quality depends on suitable data and proper evaluation.")
        resources.append("A suitable dataset and relevant Python libraries")

    if any(word in text for word in ["health", "medical", "patient", "hospital"]):
        risks.append("Health-related outputs require careful validation and privacy protection.")

    if any(word in text for word in ["real-time", "realtime", "live", "streaming"]):
        risks.append("Real-time features may increase implementation and testing complexity.")

    if weeks <= 4:
        score = 60
        difficulty = "Advanced"
        risks.append("The short timeline may limit the number of features that can be completed.")
    elif weeks <= 8:
        score = 80
        difficulty = "Intermediate"
    else:
        score = 88
        difficulty = "Beginner" if len(text) < 250 else "Intermediate"

    if any(word in text for word in ["blockchain", "iot", "deep learning", "real-time"]):
        score -= 10
        difficulty = "Advanced" if weeks <= 8 else "Intermediate"

    score = max(35, min(score, 95))

    return {
        "feasibility_score": score,
        "difficulty": difficulty,
        "strengths": strengths,
        "risks": risks or ["The project scope may change during development."],
        "resource_requirements": resources,
        "recommendations": [
            "Build a minimum viable version before adding optional features.",
            "Test each module separately before integrating the application.",
            "Review the estimated timeline with your project guide.",
        ],
        "summary": (
            f"This is a preliminary rule-based estimate with a feasibility "
            f"score of {score}/100 and an estimated duration of {weeks} weeks. "
            "It is not a guarantee of project success."
        ),
        "assessment_method": "Rule-based estimate; not an AI model prediction.",
    }
