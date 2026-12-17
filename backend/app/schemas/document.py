from typing import List, Literal, Optional
from pydantic import BaseModel, Field


DocumentType = Literal[
    "synopsis",
    "problem_statement",
    "objectives",
    "methodology",
    "technology_documentation",
    "weekly_progress_report",
    "final_progress_report",
]


class DocumentGenerateRequest(BaseModel):
    document_type: DocumentType
    week_number: Optional[int] = Field(default=None, ge=1, le=52)


class DocumentSection(BaseModel):
    heading: str
    body: str


class GeneratedDocumentOutput(BaseModel):
    title: str
    sections: List[DocumentSection] = Field(..., min_length=1)
    markdown_content: str
