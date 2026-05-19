from datetime import datetime
from typing import List
from fastapi import FastAPI
from pydantic import BaseModel

# Esta variable DEBE llamarse "app"
app = FastAPI(title="Futbol Analisis Engine", version="0.1.0")

class EventOut(BaseModel):
    t_sec: int
    title: str
    detail: str
    confidence: float

class AnalyzeRequest(BaseModel):
    source: str = "demo"

class AnalyzeResponse(BaseModel):
    ok: bool
    generated_at: str
    events: List[EventOut]

@app.get("/ping")
def ping():
    return {"ok": True, "message": "Engine listo"}

@app.post("/analyze", response_model=AnalyzeResponse)
def analyze(req: AnalyzeRequest):
    demo_events = [
        EventOut(t_sec=3*60 + 12, title="Pérdida (posible)", detail="Pérdida en zona central tras pase arriesgado", confidence=0.72),
        EventOut(t_sec=7*60 + 41, title="Tiro (posible)", detail="Disparo desde fuera del área", confidence=0.64),
        EventOut(t_sec=12*60 + 5, title="Transición defensiva", detail="Equipo partido: distancia entre líneas alta", confidence=0.81),
    ]
    return AnalyzeResponse(
        ok=True,
        generated_at=datetime.utcnow().isoformat() + "Z",
        events=demo_events,
    )
