from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import Optional

from .service import AIOrchestrator

app = FastAPI(
    title="Iskolar.ai AI Orchestrator",
    description="AI routing, Claude API calls, RAG pipeline, prompt management",
    version="0.1.0",
)

orchestrator = AIOrchestrator()


class ProcessRequest(BaseModel):
    user_id: str
    prompt: str
    subject: Optional[str] = None
    grade_level: Optional[int] = None
    project_id: Optional[str] = None
    conversation_history: Optional[list[dict]] = None
    files: Optional[list[str]] = None


@app.get("/health")
async def health():
    return {
        "status": "ok",
        "service": "iskolar-ai-orchestrator",
    }


@app.post("/process")
async def process(request: ProcessRequest):
    try:
        result = await orchestrator.process(
            user_id=request.user_id,
            prompt=request.prompt,
            subject=request.subject,
            grade_level=request.grade_level,
            project_id=request.project_id,
            conversation_history=request.conversation_history,
            files=request.files,
        )
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
