import uvicorn

# ✅ Import REAL para que PyInstaller incluya app.py
from app import app as fastapi_app

def main():
    uvicorn.run(
        fastapi_app,
        host="127.0.0.1",
        port=8000,
        log_level="info",
    )

if __name__ == "__main__":
    main()
