from typing import List
from sqlalchemy.orm import Session
from app import models, schemas
from app.auth import get_password_hash


def create_user(db: Session, user: schemas.UserCreate) -> models.User:
    hashed_password = get_password_hash(user.password) if user.password else None
    db_user = models.User(
        email=user.email,
        hashed_password=hashed_password,
        anonymous_handle=user.anonymous_handle,
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user


def get_user(db: Session, user_id: int) -> models.User | None:
    return db.query(models.User).filter(models.User.id == user_id).first()


def get_user_by_email(db: Session, email: str) -> models.User | None:
    return db.query(models.User).filter(models.User.email == email).first()


def create_profile(db: Session, user: models.User, profile_data: schemas.ProfileCreate) -> models.Profile:
    profile = models.Profile(user_id=user.id, **profile_data.dict())
    db.add(profile)
    db.commit()
    db.refresh(profile)
    return profile


def update_location(db: Session, user: models.User, location_data: schemas.LocationUpdate) -> models.Location:
    location = db.query(models.Location).filter(models.Location.user_id == user.id).first()
    if location is None:
        location = models.Location(user_id=user.id, **location_data.dict())
        db.add(location)
    else:
        for key, value in location_data.dict().items():
            setattr(location, key, value)
    db.commit()
    db.refresh(location)
    return location


def get_nearby_users(db: Session, user: models.User, radius_km: float = 5.0) -> List[schemas.NearbyUser]:
    if not user.location:
        return []
    lat = user.location.latitude
    lon = user.location.longitude
    users = (
        db.query(models.User)
        .join(models.Location)
        .filter(models.User.id != user.id)
        .all()
    )
    nearby = []
    for candidate in users:
        if not candidate.location:
            continue
        distance = _haversine_distance(lat, lon, candidate.location.latitude, candidate.location.longitude)
        if distance <= radius_km:
            nearby.append(schemas.NearbyUser(
                id=candidate.id,
                anonymous_handle=candidate.anonymous_handle,
                distance_km=round(distance, 2),
                interests=candidate.profile.interests if candidate.profile else None,
            ))
    return nearby


def create_chat(db: Session, current_user: models.User, participant_id: int) -> models.Chat:
    participant = get_user(db, participant_id)
    if participant is None:
        raise ValueError("Participant does not exist")
    chat = models.Chat(type="direct")
    db.add(chat)
    db.commit()
    db.refresh(chat)
    db_participant_1 = models.ChatParticipant(chat_id=chat.id, user_id=current_user.id)
    db_participant_2 = models.ChatParticipant(chat_id=chat.id, user_id=participant.id)
    db.add_all([db_participant_1, db_participant_2])
    db.commit()
    db.refresh(chat)
    return chat


def create_group_chat(db: Session, current_user: models.User, participant_ids: List[int], title: str) -> models.Chat:
    participant_ids = list({pid for pid in participant_ids if pid != current_user.id})
    if not participant_ids:
        raise ValueError("At least one participant is required")

    participants = db.query(models.User).filter(models.User.id.in_(participant_ids)).all()
    if len(participants) != len(participant_ids):
        raise ValueError("One or more participants do not exist")

    chat = models.Chat(type="group", title=title)
    db.add(chat)
    db.commit()
    db.refresh(chat)

    chat_participants = [models.ChatParticipant(chat_id=chat.id, user_id=current_user.id)]
    chat_participants += [models.ChatParticipant(chat_id=chat.id, user_id=participant.id) for participant in participants]
    db.add_all(chat_participants)
    db.commit()
    db.refresh(chat)
    return chat


def get_chat_messages(db: Session, chat_id: int) -> List[models.Message]:
    return db.query(models.Message).filter(models.Message.chat_id == chat_id).order_by(models.Message.created_at.asc()).all()


def send_message(db: Session, sender: models.User, chat_id: int, content: str) -> models.Message:
    message = models.Message(chat_id=chat_id, sender_id=sender.id, content=content)
    db.add(message)
    db.commit()
    db.refresh(message)
    return message


def _haversine_distance(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    from math import radians, cos, sin, asin, sqrt

    lat1, lon1, lat2, lon2 = map(radians, [lat1, lon1, lat2, lon2])
    dlon = lon2 - lon1
    dlat = lat2 - lat1
    a = sin(dlat / 2) ** 2 + cos(lat1) * cos(lat2) * sin(dlon / 2) ** 2
    c = 2 * asin(sqrt(a))
    km = 6371 * c
    return km
