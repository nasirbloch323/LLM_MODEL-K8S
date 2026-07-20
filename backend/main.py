from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import os
import mysql.connector
import requests

app = FastAPI(title="LLM App Backend")

# Config from env (injected by ConfigMap/Secret)
DB_CONFIG = {
    "host": os.getenv("DB_HOST", "mysql"),
    "port": int(os.getenv("DB_PORT", "3306")),
    "user": os.getenv("DB_USER", "appuser"),
    "password": os.getenv("DB_PASSWORD", ""),
    "database": os.getenv("DB_NAME", "llm_app"),
}

LLM_HOST = os.getenv("LLM_HOST", "llm-service")
LLM_PORT = os.getenv("LLM_PORT", "11434")
LLM_MODEL = os.getenv("LLM_MODEL", "llama3")
LLM_URL = f"http://{LLM_HOST}:{LLM_PORT}/api/generate"


class ChatRequest(BaseModel):
    prompt: str


class ChatResponse(BaseModel):
    response: str
    model: str


def get_db_connection():
    return mysql.connector.connect(**DB_CONFIG)


@app.get("/health")
def health():
    return {"status": "alive", "service": "backend"}


@app.get("/ready")
def ready():
    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        cursor.execute("SELECT 1")
        cursor.close()
        conn.close()
        return {"status": "ready", "database": "connected"}
    except Exception as e:
        raise HTTPException(status_code=503, detail=f"Database not ready: {str(e)}")


@app.post("/api/chat", response_model=ChatResponse)
def chat(req: ChatRequest):
    try:
        # Call Ollama LLM
        response = requests.post(
            LLM_URL,
            json={
                "model": LLM_MODEL,
                "prompt": req.prompt,
                "stream": False,
            },
            timeout=120,
        )
        response.raise_for_status()
        result = response.json()

        # Save to DB
        conn = get_db_connection()
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO chats (prompt, response, model) VALUES (%s, %s, %s)",
            (req.prompt, result.get("response", ""), LLM_MODEL),
        )
        conn.commit()
        cursor.close()
        conn.close()

        return ChatResponse(
            response=result.get("response", "No response"),
            model=LLM_MODEL,
        )
    except requests.exceptions.RequestException as e:
        raise HTTPException(status_code=503, detail=f"LLM service error: {str(e)}")
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/api/history")
def history():
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "SELECT id, prompt, response, model, created_at FROM chats ORDER BY created_at DESC LIMIT 50"
        )
        results = cursor.fetchall()
        cursor.close()
        conn.close()
        return {"chats": results}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/api")
def api_root():
    return {
        "message": "LLM App API",
        "endpoints": ["/api/chat", "/api/history", "/health", "/ready"],
    }
