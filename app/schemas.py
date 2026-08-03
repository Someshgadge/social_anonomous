from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, EmailStr, Field


class Token(BaseModel):
    access_token: str
    token_type: str


class TokenData(BaseModel):
    user_id: Optional[int] = None


class ProfileCreate(BaseModel):
    bio: Optional[str] = None
    interests: Optional[str] = None
    visibility: Optional[str] = "public"


class ProfileOut(ProfileCreate):
    user_id: int

    class Config:
        orm_mode = True


class UserCreate(BaseModel):
    email: Optional[EmailStr] = None
    password: Optional[str] = Field(None, min_length=8, max_length=72)
    anonymous_handle: str = Field(..., min_length=3, max_length=32)


class UserOut(BaseModel):
    id: int
    email: Optional[EmailStr] = None
    anonymous_handle: str
    is_active: bool
    created_at: datetime
    last_active_at: datetime
    profile: Optional[ProfileOut] = None

    class Config:
        from_attributes = True


class LocationUpdate(BaseModel):
    latitude: float
    longitude: float
    accuracy: Optional[int] = None


class NearbyUser(BaseModel):
    id: int
    anonymous_handle: str
    distance_km: float
    interests: Optional[str] = None


class ChatCreate(BaseModel):
    participant_id: int


class GroupChatCreate(BaseModel):
    participant_ids: List[int]
    title: str


class ChatOut(BaseModel):
    id: int
    type: str
    title: Optional[str] = None
    participant_ids: Optional[List[int]] = None
    created_at: datetime

    class Config:
        from_attributes = True


class MessageCreate(BaseModel):
    chat_id: int
    content: str


class MessageOut(BaseModel):
    id: int
    chat_id: int
    sender_id: Optional[int]
    content: str
    message_type: str
    created_at: datetime
    is_read: bool

    class Config:
        from_attributes = True
