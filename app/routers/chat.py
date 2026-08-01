from typing import List
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app import crud, schemas
from app.auth import get_current_user
from app.database import get_db

router = APIRouter(prefix="/api/chat", tags=["chat"])


@router.post("/start", response_model=schemas.ChatOut)
def start_chat(chat_create: schemas.ChatCreate, db: Session = Depends(get_db), current_user: schemas.UserOut = Depends(get_current_user)):
    try:
        return crud.create_chat(db, current_user, chat_create.participant_id)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))


@router.post("/group/create", response_model=schemas.ChatOut)
def create_group_chat(group_chat: schemas.GroupChatCreate, db: Session = Depends(get_db), current_user: schemas.UserOut = Depends(get_current_user)):
    try:
        return crud.create_group_chat(db, current_user, group_chat.participant_ids, group_chat.title)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))


@router.get("/{chat_id}/messages", response_model=List[schemas.MessageOut])
def get_messages(chat_id: int, db: Session = Depends(get_db), current_user: schemas.UserOut = Depends(get_current_user)):
    return crud.get_chat_messages(db, chat_id)


@router.post("/send", response_model=schemas.MessageOut)
def send_message(message_create: schemas.MessageCreate, db: Session = Depends(get_db), current_user: schemas.UserOut = Depends(get_current_user)):
    message = crud.send_message(db, current_user, message_create.chat_id, message_create.content)
    return message
