from typing import List
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app import crud, schemas
from app.auth import get_current_user
from app.database import get_db

router = APIRouter(prefix="/api/users", tags=["users"])


@router.get("/me", response_model=schemas.UserOut)
def read_current_user(current_user: schemas.UserOut = Depends(get_current_user)):
    return current_user


@router.post("/profile", response_model=schemas.ProfileOut)
def create_profile(profile_data: schemas.ProfileCreate, db: Session = Depends(get_db), current_user: schemas.UserOut = Depends(get_current_user)):
    return crud.create_profile(db, current_user, profile_data)


@router.put("/location")
def update_location(location_data: schemas.LocationUpdate, db: Session = Depends(get_db), current_user: schemas.UserOut = Depends(get_current_user)):
    return crud.update_location(db, current_user, location_data)


@router.get("/nearby", response_model=List[schemas.NearbyUser])
def nearby_users(radius: float = 5.0, db: Session = Depends(get_db), current_user: schemas.UserOut = Depends(get_current_user)):
    return crud.get_nearby_users(db, current_user, radius)
