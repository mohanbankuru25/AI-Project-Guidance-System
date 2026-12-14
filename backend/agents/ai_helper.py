
import re


def get_project_text(project: dict) -> str:
    """Combine project fields into searchable text."""
    fields = [
        project.get("title", ""),
        project.get("idea", ""),
        project.get("problem", ""),
        project.get("category", ""),
        project.get("technology", ""),
        project.get("skills", ""),
    ]
    return " ".join(str(value) for value in fields if value).lower()


def get_project_keywords(project: dict) -> list[str]:
    """Extract useful words from the project information."""
    text = get_project_text(project)
    words = re.findall(r"[a-zA-Z0-9+#.-]+", text)
    ignored = {
        "the", "and", "for", "with", "that", "this", "from",
        "using", "into", "help", "helps", "application", "project",
        "students", "student", "system", "based", "which",
    }
    return list(dict.fromkeys(
        word for word in words
        if len(word) > 2 and word not in ignored
    ))


def get_duration_weeks(project: dict) -> int:
    """Read a duration such as '8 weeks' or '2 months'."""
    duration = str(project.get("duration", "8 weeks")).lower()
    match = re.search(r"\d+", duration)

    if not match:
        return 8

    value = int(match.group())

    if "month" in duration:
        value *= 4
    elif "day" in duration:
        value = max(1, round(value / 7))

    return max(1, min(value, 52))
