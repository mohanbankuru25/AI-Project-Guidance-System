import json
from typing import Any, Dict

from app.schemas.document import DocumentType, GeneratedDocumentOutput
from app.services.gemini_service import GeminiService


DOCUMENT_SYSTEM_PROMPT = """
You are an Academic Technical Writer generating formal university project documentation.
CRITICAL RULES:
1. Base every claim, milestone, metric, technology, and progress percentage STRICTLY on the stored project data provided.
2. Never fabricate completed tasks, test results, or progress percentages.
3. Produce clear, publication-ready academic sections and clean markdown_content.
4. Return strict JSON matching the schema: title, sections (list of {heading, body}), markdown_content.
""".strip()


DOCUMENT_TYPE_INSTRUCTIONS: Dict[str, str] = {
    "synopsis": "Generate a formal Project Synopsis (Title, Introduction, Problem Statement, Objectives, Proposed Methodology, Technology Stack, Expected Outcomes, Timeline Overview).",
    "problem_statement": "Generate a detailed Problem Statement document (Background, Core Problem, Stakeholders Affected, Limitations of Existing Approaches, Problem Formulation).",
    "objectives": "Generate a Project Objectives & Scope Specification document (Primary Objective, Specific Measurable Objectives, Functional & Non-Functional Requirements, Deliverables, Boundaries).",
    "methodology": "Generate a System Methodology & Architecture document (Development Methodology, System Architecture & Modules, Data Flow, AI/Algorithmic Workflow, Testing & Validation Strategy).",
    "technology_documentation": "Generate a Technology Stack & Environment Documentation (Frontend, Backend, Database, AI/ML, Deployment choices, Rationale & Skill Alignment, Configuration Overview).",
    "weekly_progress_report": "Generate a Weekly Progress Report grounded in actual milestone/task completion counts, weekly check-ins, identified risks, and next-week plan.",
    "final_progress_report": "Generate a comprehensive Final Project Progress Report summarizing project goals, architecture, actual completion metrics, milestone outcomes, challenges & risk mitigations, and future enhancements.",
}


def run_document_generation(
    *,
    gemini: GeminiService,
    document_type: DocumentType,
    project_bundle: Dict[str, Any],
    week_number: int | None = None,
) -> GeneratedDocumentOutput:
    instruction = DOCUMENT_TYPE_INSTRUCTIONS[document_type]
    prompt = (
        f"Task: {instruction}\n"
        f"Target Week Number (if applicable): {week_number or 'N/A'}\n\n"
        "Authoritative Project Data from Supabase (DO NOT fabricate anything outside these facts):\n"
        f"{json.dumps(project_bundle, indent=2)}"
    )
    return gemini.generate_structured(
        system_instruction=DOCUMENT_SYSTEM_PROMPT,
        prompt=prompt,
        response_schema=GeneratedDocumentOutput,
        temperature=0.2,
    )
