from pydantic import BaseModel
from datetime import datetime

class band_response(BaseModel):
    band_id:int
    band_name:str
    description:str|None
    genre:str
    profile_pic_url:str|None
    owner_id:int

class band_member_response(BaseModel):
    musician_id: int
    name: str
    role: str
    profile_pic_url: str | None

class band_members_response(BaseModel):
    members: list[band_member_response]

class invite_response(BaseModel):
    invite_id: int
    band_id: int
    band_name: str
    profile_pic_url: str | None
    musician_id: int
    created_at: datetime


class join_request_response(BaseModel):
    request_id: int
    band_id: int
    band_name: str
    profile_pic_url: str | None
    musician_id: int
    musician_name: str
    musician_profile_pic_url: str | None
    created_at: datetime

class suggested_band(BaseModel):
    band_id:int
    band_name:str
    profile_pic_url:str|None
    genre:str
    owner_id:int

class band_post_response(BaseModel):
    post_id: int
    band_id: int
    band_name: str | None = None
    profile_pic_url: str | None = None
    caption: str | None
    media_type: str
    media_url: str
    created_at: datetime

class message_create(BaseModel):
    content: str

class message_response(BaseModel):
    message_id: int
    band_id: int
    sender_id: int
    sender_name: str
    sender_profile_pic_url: str | None
    content: str
    created_at: datetime
