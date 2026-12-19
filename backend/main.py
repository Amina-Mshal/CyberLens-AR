"""CyberLens AR backend.  Run:  uvicorn main:app --host 0.0.0.0 --port 8000"""
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

import config
from routes.analysis import router

app = FastAPI(title="CyberLens AR API", version=config.APP_VERSION,
              description="Device-label vulnerability intelligence (NVD, CISA KEV, CIRCL).")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])
app.include_router(router)


@app.exception_handler(Exception)
async def unhandled(_: Request, exc: Exception):
    # Never leak stack traces to the client.
    return JSONResponse(status_code=500, content={"error": "internal_error", "detail": "Unexpected server error."})


@app.get("/")
async def root():
    return {"name": "CyberLens AR API", "docs": "/docs"}
