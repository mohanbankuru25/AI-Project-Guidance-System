from typing import List, Optional
from pydantic import BaseModel, Field


class MentorChatRequest(BaseModel):
    project_id: str
    conversation_id: Optional[str] = None
    message: str = Field(..., min_length=1, max_length=4000)


class MentorAgentOutput(BaseModel):
    reply: str
    concepts_explained: List[str] = Field(default_factory=list)
    suggested_steps: List[str] = Field(default_factory=list)
    learning_resources: List[str] = Field(default_factory=list)
    timeline_alignment_note: str
