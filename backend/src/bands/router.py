from fastapi import APIRouter, Depends,status,File,UploadFile,Form,WebSocket
from sqlalchemy.orm import Session
from src.bands.dtos import band_response,band_members_response,invite_response,band_post_response,join_request_response,suggested_band,message_response
from src.bands.models import bands,band_members,band_invites
from src.utils.db import get_db, LocalSession
from src.utils.auth import authenticated_musician
from src.utils.settings import settings
from src.musicians.models import musicians
import jwt
from src.bands.controller import make_band,update_band,get_my_band,get_band_by_id,get_band_members,get_my_bands,get_invites,reject_invite,send_invite,accept_invite,create_band_post,get_band_posts,get_all_band_posts,create_join_request,get_join_requests,accept_join_request,reject_join_request,get_suggested_bands,search_bands,create_message,get_band_messages,websocket_connect,websocket_disconnect,websocket_broadcast,active_connections
bands_router=APIRouter(prefix="/bands")

# Fixed paths MUST come before /{band_id}
@bands_router.get("/suggested_bands",response_model=list[suggested_band],status_code=status.HTTP_200_OK)
def suggested_bands(user:musicians=Depends(authenticated_musician),db:Session=Depends(get_db)):
    return get_suggested_bands(user,db)

@bands_router.get("/search", response_model=list[suggested_band], status_code=status.HTTP_200_OK)
def search_bands_route(query: str, user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return search_bands(query, user, db)

@bands_router.get("/mine", response_model=list[band_response])
def my_bands(user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return get_my_bands(user, db)

@bands_router.get("/invites", response_model=list[invite_response])
def my_invites(user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return get_invites(user, db)

@bands_router.get("/join-requests", response_model=list[join_request_response])
def list_join_reqs(user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return get_join_requests(user, db)

@bands_router.post("/join-requests/{request_id}/accept", response_model=dict)
def accept_join_req(request_id: int, user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return accept_join_request(request_id, user, db)

@bands_router.delete("/join-requests/{request_id}", response_model=dict)
def reject_join_req(request_id: int, user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return reject_join_request(request_id, user, db)

@bands_router.get("/{band_id}", response_model=band_response)
def get_band(band_id: int, db: Session = Depends(get_db), user: musicians = Depends(authenticated_musician)):
    return get_band_by_id(band_id, db)

@bands_router.get("/{band_id}/members", response_model=band_members_response)
def band_members(band_id: int, db: Session = Depends(get_db), user: musicians = Depends(authenticated_musician)):
    return get_band_members(band_id, db)

@bands_router.delete("/invites/{invite_id}", status_code=status.HTTP_204_NO_CONTENT)
def reject_invite_route(invite_id: int, user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return reject_invite(invite_id, user, db)

@bands_router.put("/invites/{invite_id}/accept", response_model=band_response)
def accept_invite_route(invite_id: int, user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return accept_invite(invite_id, user, db)

@bands_router.post("/invite/{musician_id}", response_model=invite_response)
def invite_musician(musician_id: int, user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return send_invite(musician_id, user, db)

@bands_router.post("/create",response_model=band_response,status_code=status.HTTP_201_CREATED)
def create_band(band_name:str=Form(...),description:str|None=Form(None),genre:str=Form(...),file:UploadFile|None=File(None),user:musicians=Depends(authenticated_musician),db:Session=Depends(get_db)):
    return make_band(band_name,description,genre,file,user,db)


@bands_router.get("/my_band", response_model=band_response)
def my_band(user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return get_my_band(user, db)


@bands_router.put("/{band_id}", response_model=band_response)
def edit_band(band_id: int,band_name: str | None = Form(None),description: str | None = Form(None),genre: str | None = Form(None),file: UploadFile | None = File(None),user: musicians = Depends(authenticated_musician),db:Session=Depends(get_db)):
     return update_band(band_id, band_name, description, genre, file, user, db)


@bands_router.post("/{band_id}/posts", response_model=band_post_response, status_code=status.HTTP_201_CREATED)
def add_band_post(band_id: int, caption: str = Form(""), file: UploadFile = File(...), user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return create_band_post(band_id, caption, file, user, db)


@bands_router.get("/posts/all", response_model=list[band_post_response])
def all_band_posts(db: Session = Depends(get_db), user: musicians = Depends(authenticated_musician)):
    return get_all_band_posts(db)
@bands_router.post("/{band_id}/join-requests", response_model=dict)
def create_join_req(band_id: int, user: musicians = Depends(authenticated_musician), db: Session = Depends(get_db)):
    return create_join_request(band_id, user, db)

@bands_router.get("/{band_id}/posts", response_model=list[band_post_response])
def list_band_posts(band_id: int, db: Session = Depends(get_db), user: musicians = Depends(authenticated_musician)):
    return get_band_posts(band_id, db)

@bands_router.get("/{band_id}/messages", response_model=list[message_response])
def list_band_messages(band_id: int, db: Session = Depends(get_db), user: musicians = Depends(authenticated_musician)):
    return get_band_messages(band_id, db)

@bands_router.websocket("/{band_id}/chat")
async def band_chat_websocket(websocket: WebSocket, band_id: int):
    token = websocket.query_params.get("token")
    if not token:
        await websocket.close(code=4001, reason="Missing token")
        return
    try:
        data = jwt.decode(token, settings.SECRET_KEY, settings.ALGORITHM)
        user_id = data.get("user_id")
        db_auth = LocalSession()
        try:
            user = db_auth.query(musicians).filter(musicians.musician_id == user_id).first()
            if not user:
                await websocket.close(code=4003, reason="Invalid user")
                return
        finally:
            db_auth.close()
    except jwt.InvalidTokenError:
        await websocket.close(code=4002, reason="Invalid token")
        return

    await websocket.accept()
    websocket_connect(band_id, websocket)
    try:
        while True:
            data = await websocket.receive_json()
            content = data.get("content", "")
            if content and content.strip():
                try:
                    db_msg = LocalSession()
                    try:
                        msg = create_message(band_id, content, user, db_msg)
                        # Broadcast the new message to all band connections
                        message_data = {
                            "message_id": msg.message_id,
                            "band_id": msg.band_id,
                            "sender_id": user.musician_id,
                            "sender_name": user.name,
                            "sender_profile_pic_url": None,
                            "content": msg.content,
                            "created_at": str(msg.created_at),
                        }
                        await websocket_broadcast(band_id, message_data)
                    finally:
                        db_msg.close()
                except Exception as e:
                    print(f"Error creating message: {e}")
                    await websocket.send_json({"error": "Failed to send message"})
    except Exception as e:
        print(f"WebSocket error: {e}")
    finally:
        websocket_disconnect(band_id, websocket)