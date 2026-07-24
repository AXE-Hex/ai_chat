"""FastAPI server for the local Qwen chat desktop application."""
import asyncio
import json
import os
import time
import uuid
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from typing import Any, Literal

import psutil
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field

from model import LocalModel
from storage import ChatStore

DEFAULT_SETTINGS = {"temperature": 0.7, "top_p": 0.9, "top_k": 50, "max_tokens": 1024,
                    "repetition_penalty": 1.05, "context_length": 8192}
store = ChatStore(os.getenv("CHAT_DB_PATH", "data/chat.db"))
model = LocalModel(os.getenv("MODEL_PATH", "/home/axe/AI/Qwen3-14B"))
events: list[dict[str, Any]] = []

def log_event(kind: str, message: str) -> None:
    events.insert(0, {"time": datetime.now(timezone.utc).isoformat(), "kind": kind, "message": message})
    del events[50:]

class Message(BaseModel):
    role: Literal["system", "user", "assistant"]
    content: str = Field(min_length=1)

class GenerateRequest(BaseModel):
    messages: list[Message]
    settings: dict[str, Any] = Field(default_factory=dict)

class Conversation(BaseModel):
    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    title: str
    created_at: str
    updated_at: str
    messages: list[dict[str, Any]]
    token_count: int = 0

@asynccontextmanager
async def lifecycle(_: FastAPI):
    log_event("server", "Server started")
    yield
    model.unload()

app = FastAPI(title="AI Chat Local API", lifespan=lifecycle)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

@app.get("/status")
def status() -> dict[str, Any]:
    return {"server": "running", "model": "generating" if model.generating else ("ready" if model.loaded else "stopped"),
            "model_path": str(model.model_path)}

@app.post("/start")
def start_model() -> dict[str, Any]:
    try:
        model.load(); log_event("model", f"Model loaded in {model.load_seconds:.1f}s")
        return {"ok": True, "model": model.information()}
    except Exception as error:
        log_event("error", str(error)); raise HTTPException(500, str(error)) from error

@app.post("/stop")
def stop_model(unload: bool = False) -> dict[str, bool]:
    model.stop()
    if unload: model.unload()
    log_event("model", "Generation stopped" if not unload else "Model unloaded")
    return {"ok": True}

@app.post("/generate")
def generate(request: GenerateRequest) -> StreamingResponse:
    settings = {**DEFAULT_SETTINGS, **store.get_settings(), **request.settings}
    async def stream():
        started = time.perf_counter()
        try:
            for token in model.generate([item.model_dump() for item in request.messages], settings):
                yield f"data: {json.dumps({'token': token})}\n\n"
                await asyncio.sleep(0)
            yield "data: [DONE]\n\n"
            log_event("generation", f"Response completed in {time.perf_counter() - started:.1f}s")
        except Exception as error:
            log_event("error", str(error)); yield f"data: {json.dumps({'error': str(error)})}\n\n"
    return StreamingResponse(stream(), media_type="text/event-stream", headers={"Cache-Control": "no-cache"})

@app.post("/settings")
def save_settings(value: dict[str, Any]) -> dict[str, Any]:
    valid = {**DEFAULT_SETTINGS, **value}; store.save_settings(valid)
    return valid

@app.get("/settings")
def get_settings() -> dict[str, Any]: return {**DEFAULT_SETTINGS, **store.get_settings()}

@app.get("/model")
def get_model() -> dict[str, Any]: return model.information()

@app.get("/metrics")
def metrics() -> dict[str, Any]:
    process = psutil.Process(); memory = process.memory_info()
    return {"ram_mb": round(memory.rss / 1024 / 1024, 1), "cpu_percent": process.cpu_percent(),
            "uptime_seconds": round(time.time() - process.create_time()), "tokens_per_second": model.tokens_per_second,
            "events": events}

@app.get("/conversations")
def conversations(q: str = Query(default="")) -> list[dict[str, Any]]: return store.conversations(q)

@app.post("/conversation")
def save_conversation(conversation: Conversation) -> dict[str, bool]:
    store.save_conversation(conversation.model_dump()); return {"ok": True}

@app.delete("/conversation/{conversation_id}")
def delete_conversation(conversation_id: str) -> dict[str, bool]:
    if not store.delete_conversation(conversation_id): raise HTTPException(404, "Conversation not found")
    return {"ok": True}
