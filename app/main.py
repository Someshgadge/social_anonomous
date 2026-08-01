from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from app.config import settings
from app.database import engine
from app import models
from app.routers import auth, users, chat

models.Base.metadata.create_all(bind=engine)

app = FastAPI(title="Anonymous Nearby Chat API", version="1.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=[origin.strip() for origin in settings.allowed_origins.split(',')],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router)
app.include_router(users.router)
app.include_router(chat.router)


@app.get("/health")
def health_check():
    return JSONResponse({"status": "ok"})
