import os
import uvicorn

def main():
    host = "127.0.0.1"
    port = int(os.environ.get("ENGINE_PORT", "8000"))
    uvicorn.run("app:app", host=host, port=port, log_level="info")

if __name__ == "__main__":
    main()
