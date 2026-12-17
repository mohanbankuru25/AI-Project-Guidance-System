import io
from typing import Any, Dict, List

from docx import Document as DocxDocument
from reportlab.lib.pagesizes import letter
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import inch
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer


def render_pdf_bytes(title: str, subtitle: str, sections: List[Dict[str, str]]) -> bytes:
    """Render structured project document sections into a clean PDF byte stream."""
    buffer = io.BytesIO()
    doc = SimpleDocTemplate(
        buffer,
        pagesize=letter,
        leftMargin=0.8 * inch,
        rightMargin=0.8 * inch,
        topMargin=0.8 * inch,
        bottomMargin=0.8 * inch,
    )
    styles = getSampleStyleSheet()
    title_style = ParagraphStyle(
        "DocTitle",
        parent=styles["Heading1"],
        fontSize=18,
        spaceAfter=6,
    )
    subtitle_style = ParagraphStyle(
        "DocSubtitle",
        parent=styles["Normal"],
        fontSize=10,
        textColor="#475569",
        spaceAfter=18,
    )
    heading_style = ParagraphStyle(
        "SectionHeading",
        parent=styles["Heading2"],
        fontSize=13,
        spaceBefore=10,
        spaceAfter=6,
    )
    body_style = ParagraphStyle(
        "SectionBody",
        parent=styles["Normal"],
        fontSize=10.5,
        leading=15,
        spaceAfter=8,
    )

    story = [
        Paragraph(_escape_xml(title), title_style),
        Paragraph(_escape_xml(subtitle), subtitle_style),
    ]

    for sec in sections:
        heading = sec.get("heading", "Section")
        body = sec.get("body", "")
        story.append(Paragraph(_escape_xml(heading), heading_style))
        for para in str(body).split("\n"):
            clean = para.strip()
            if clean:
                story.append(Paragraph(_escape_xml(clean), body_style))
        story.append(Spacer(1, 6))

    doc.build(story)
    return buffer.getvalue()


def render_docx_bytes(title: str, subtitle: str, sections: List[Dict[str, str]]) -> bytes:
    """Render structured project document sections into a DOCX byte stream."""
    document = DocxDocument()
    document.add_heading(title, level=0)
    if subtitle:
        p = document.add_paragraph(subtitle)
        p.italic = True

    for sec in sections:
        document.add_heading(sec.get("heading", "Section"), level=1)
        body = str(sec.get("body", ""))
        for para in body.split("\n"):
            clean = para.strip()
            if clean:
                document.add_paragraph(clean)

    buffer = io.BytesIO()
    document.save(buffer)
    return buffer.getvalue()


def _escape_xml(text: str) -> str:
    return (
        text.replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
    )
