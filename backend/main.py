import base64
import re
import uuid
from pathlib import Path
from typing import Optional
from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
from database import get_connection

# uvicorn main:app --reload --port 8000

app = FastAPI(title="Social Media API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

UPLOAD_DIR = Path(__file__).resolve().parent / "uploads"
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=str(UPLOAD_DIR)), name="uploads")

EMAIL_REGEX = re.compile(r"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$")
MAX_UPLOAD_BYTES = 8 * 1024 * 1024  # 8 MB


def is_valid_email(email: str) -> bool:
    return bool(EMAIL_REGEX.match(email.strip()))


def normalize_image_url(raw_url: Optional[str]) -> Optional[str]:
    if raw_url is None:
        return None
    cleaned = raw_url.strip()
    if not cleaned:
        return None
    lower = cleaned.lower()
    if lower.startswith("file://") or (
        len(cleaned) >= 3 and cleaned[1] == ":" and cleaned[2] in ("\\", "/")
    ):
        raise HTTPException(
            status_code=400,
            detail="Yerel dosya yolu kullanılamaz. 'Görsel Seç' butonunu kullanın veya http/https bağlantısı girin.",
        )
    if not (lower.startswith("http://") or lower.startswith("https://")):
        raise HTTPException(
            status_code=400,
            detail="Görsel bağlantısı http:// veya https:// ile başlamalıdır.",
        )
    return cleaned


def detect_image_ext(
    raw_bytes: bytes, filename: str, data_url_prefix: str = ""
) -> Optional[str]:
    allowed = {".jpg", ".jpeg", ".png", ".gif", ".webp"}
    ext = Path(filename or "").suffix.lower()
    if ext in allowed:
        return ".jpg" if ext == ".jpeg" else ext

    prefix = data_url_prefix.lower()
    if "image/png" in prefix:
        return ".png"
    if "image/jpeg" in prefix or "image/jpg" in prefix:
        return ".jpg"
    if "image/gif" in prefix:
        return ".gif"
    if "image/webp" in prefix:
        return ".webp"

    if raw_bytes.startswith(b"\x89PNG\r\n\x1a\n"):
        return ".png"
    if raw_bytes.startswith(b"\xff\xd8\xff"):
        return ".jpg"
    if raw_bytes.startswith((b"GIF87a", b"GIF89a")):
        return ".gif"
    if raw_bytes.startswith(b"RIFF") and raw_bytes[8:12] == b"WEBP":
        return ".webp"

    return None


def get_like_count(cursor, post_id: int) -> int:
    cursor.execute("SELECT COUNT(*) FROM Likes WHERE post_id = ?", (post_id,))
    row = cursor.fetchone()
    return int(row[0]) if row else 0


def is_duplicate_error(err_msg: str) -> bool:
    low = err_msg.lower()
    return (
        "unique" in low
        or "duplicate" in low
        or "2627" in low
        or "2601" in low
    )


def is_self_like_trigger_error(err_msg: str) -> bool:
    low = err_msg.lower()
    return "50001" in low or "kendi gönderi" in low or "own post" in low


# ==========================================
# BAŞLANGIÇTA EKSİK SÜTUN / UZUNLUK KONTROLÜ
# ==========================================

def ensure_schema_updates():
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        statements = [
            """
            IF COL_LENGTH('dbo.Users', 'bio') IS NULL
                ALTER TABLE dbo.Users ADD bio NVARCHAR(300) NULL;
            """,
            """
            IF COL_LENGTH('dbo.Users', 'avatar_url') IS NULL
                ALTER TABLE dbo.Users ADD avatar_url NVARCHAR(500) NULL;
            """,
            """
            DECLARE @imgLen INT = COL_LENGTH('dbo.Posts', 'image_url');
            IF @imgLen IS NOT NULL AND @imgLen <> -1 AND @imgLen < 2000
                ALTER TABLE dbo.Posts ALTER COLUMN image_url NVARCHAR(1000) NULL;
            """,
        ]

        for sql in statements:
            try:
                cursor.execute(sql)
                conn.commit()
            except Exception as e:
                conn.rollback()
                print(f"Şema güncelleme uyarısı (görmezden gelinebilir): {e}")
    except Exception as e:
        print(f"Veritabanı bağlantı uyarısı: {e}")
    finally:
        if conn:
            conn.close()


ensure_schema_updates()


# ==========================================
# MODELLER
# ==========================================

class RegisterRequest(BaseModel):
    username: str
    email: str
    password: str


class LoginRequest(BaseModel):
    email: str
    password: str


class UserUpdate(BaseModel):
    username: Optional[str] = None
    email: Optional[str] = None
    bio: Optional[str] = None
    avatar_url: Optional[str] = None
    current_password: Optional[str] = None
    new_password: Optional[str] = None


class PostCreate(BaseModel):
    user_id: int
    content: str
    image_url: Optional[str] = None


class PostUpdate(BaseModel):
    user_id: int
    content: str
    image_url: Optional[str] = None


class LikeCreate(BaseModel):
    user_id: int
    post_id: int


class PostDelete(BaseModel):
    user_id: int


class FollowCreate(BaseModel):
    follower_id: int
    following_id: int


class MessageCreate(BaseModel):
    sender_id: int
    receiver_id: int
    content: str


class CommentCreate(BaseModel):
    post_id: int
    user_id: int
    content: str


class CommentDelete(BaseModel):
    user_id: int


class ImageUploadRequest(BaseModel):
    filename: str
    data_base64: str


# ==========================================
# ANA SAYFA
# ==========================================

@app.get("/")
def root():
    return {
        "status": "ok",
        "message": "Social Media API calisiyor",
    }


# ==========================================
# GÖRSEL YÜKLEME (EKSTRA PAKET GEREKTİRMEZ)
# ==========================================

@app.post("/upload", status_code=201)
def upload_image(req: ImageUploadRequest, request: Request):
    raw_b64 = req.data_base64.strip()
    if not raw_b64:
        raise HTTPException(status_code=400, detail="Görsel verisi boş.")

    prefix = ""
    if "," in raw_b64 and raw_b64.lower().startswith("data:"):
        prefix, raw_b64 = raw_b64.split(",", 1)

    try:
        file_bytes = base64.b64decode(raw_b64, validate=False)
    except Exception:
        raise HTTPException(status_code=400, detail="Görsel verisi çözümlenemedi.")

    if not file_bytes:
        raise HTTPException(status_code=400, detail="Görsel dosyası boş.")

    if len(file_bytes) > MAX_UPLOAD_BYTES:
        raise HTTPException(
            status_code=400,
            detail="Görsel boyutu en fazla 8 MB olabilir.",
        )

    ext = detect_image_ext(file_bytes, req.filename, prefix)
    if not ext:
        raise HTTPException(
            status_code=400,
            detail="Desteklenmeyen dosya türü. Sadece JPG, PNG, GIF veya WEBP yükleyin.",
        )

    saved_name = f"{uuid.uuid4().hex}{ext}"
    saved_path = UPLOAD_DIR / saved_name
    saved_path.write_bytes(file_bytes)

    base_url = str(request.base_url).rstrip("/")
    return {
        "message": "Görsel yüklendi.",
        "filename": saved_name,
        "url": f"{base_url}/uploads/{saved_name}",
    }


# ==========================================
# KAYIT OL
# ==========================================

@app.post("/register", status_code=201)
def register_user(req: RegisterRequest):
    conn = None
    try:
        username = req.username.strip()
        email = req.email.strip().lower()
        password = req.password

        if not username or not email or not password:
            raise HTTPException(
                status_code=400,
                detail="Kullanıcı adı, e-posta ve şifre boş bırakılamaz.",
            )

        if not is_valid_email(email):
            raise HTTPException(
                status_code=400,
                detail="Lütfen geçerli bir e-posta adresi girin (örn. ornek@gmail.com).",
            )

        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            INSERT INTO Users (username, email, password_hash)
            OUTPUT INSERTED.user_id,
                   INSERTED.username,
                   INSERTED.email,
                   INSERTED.bio,
                   INSERTED.avatar_url,
                   INSERTED.created_date
            VALUES (?, ?, ?)
            """,
            (username, email, password),
        )

        created = cursor.fetchone()
        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Kayıt başarılı",
            "user_id": created.user_id,
            "username": created.username,
            "email": created.email,
            "bio": created.bio or "",
            "avatar_url": created.avatar_url or "",
            "created_date": str(created.created_date),
        }

    except HTTPException:
        if conn:
            conn.rollback()
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()

        if is_duplicate_error(str(e)):
            raise HTTPException(
                status_code=400,
                detail="Bu kullanıcı adı veya e-posta adresi zaten kullanımda.",
            )

        raise HTTPException(status_code=400, detail=str(e))


# ==========================================
# GİRİŞ YAP
# ==========================================

@app.post("/login")
def login_user(req: LoginRequest):
    conn = None
    try:
        email = req.email.strip()

        if not email or not req.password:
            raise HTTPException(
                status_code=400,
                detail="E-posta ve şifre boş bırakılamaz.",
            )

        if not is_valid_email(email):
            raise HTTPException(
                status_code=400,
                detail="Lütfen geçerli bir e-posta adresi girin (örn. ornek@gmail.com).",
            )

        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            SELECT user_id, username, email, bio, avatar_url,
                   password_hash, created_date
            FROM Users
            WHERE LOWER(LTRIM(RTRIM(email))) = LOWER(?)
            """,
            (email,),
        )

        user = cursor.fetchone()
        conn.close()
        conn = None

        if not user:
            raise HTTPException(
                status_code=401,
                detail="Bu e-posta ile kayıtlı kullanıcı bulunamadı.",
            )

        if user.password_hash != req.password:
            raise HTTPException(status_code=401, detail="Şifre hatalı.")

        return {
            "user_id": user.user_id,
            "username": user.username,
            "email": user.email,
            "bio": user.bio or "",
            "avatar_url": user.avatar_url or "",
            "created_date": str(user.created_date),
        }

    except HTTPException:
        if conn:
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.close()
        raise HTTPException(status_code=500, detail=str(e))


# ==========================================
# PROFİL GÜNCELLEME
# ==========================================

@app.put("/users/{user_id}")
def update_user_profile(user_id: int, req: UserUpdate):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            SELECT user_id, username, email, bio, avatar_url, password_hash, created_date
            FROM Users
            WHERE user_id = ?
            """,
            (user_id,),
        )
        existing = cursor.fetchone()

        if not existing:
            raise HTTPException(status_code=404, detail="Kullanıcı bulunamadı.")

        new_username = (
            req.username.strip() if req.username is not None else existing.username
        )
        new_email = (
            req.email.strip().lower() if req.email is not None else existing.email
        )
        new_bio = req.bio.strip() if req.bio is not None else (existing.bio or "")
        new_avatar = (
            normalize_image_url(req.avatar_url)
            if req.avatar_url is not None
            else (existing.avatar_url or None)
        )
        new_password_hash = existing.password_hash

        if not new_username:
            raise HTTPException(status_code=400, detail="Kullanıcı adı boş olamaz.")
        if not new_email:
            raise HTTPException(status_code=400, detail="E-posta adresi boş olamaz.")
        if req.email is not None and not is_valid_email(new_email):
            raise HTTPException(
                status_code=400,
                detail="Lütfen geçerli bir e-posta adresi girin (örn. ornek@gmail.com).",
            )

        if req.new_password and req.new_password.strip():
            if not req.current_password or req.current_password != existing.password_hash:
                raise HTTPException(status_code=400, detail="Mevcut şifre hatalı.")
            new_password_hash = req.new_password

        cursor.execute(
            """
            UPDATE Users
            SET username = ?,
                email = ?,
                bio = ?,
                avatar_url = ?,
                password_hash = ?
            WHERE user_id = ?
            """,
            (
                new_username,
                new_email,
                new_bio if new_bio else None,
                new_avatar,
                new_password_hash,
                user_id,
            ),
        )

        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Profil güncellendi.",
            "user_id": user_id,
            "username": new_username,
            "email": new_email,
            "bio": new_bio,
            "avatar_url": new_avatar or "",
            "created_date": str(existing.created_date),
        }

    except HTTPException:
        if conn:
            conn.rollback()
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()

        if is_duplicate_error(str(e)):
            raise HTTPException(
                status_code=400,
                detail="Bu kullanıcı adı veya e-posta adresi başka bir hesapta kullanılıyor.",
            )

        raise HTTPException(status_code=400, detail=str(e))


# ==========================================
# KULLANICILARI LİSTELE
# ==========================================

@app.get("/users")
def get_users():
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            SELECT user_id, username, email, bio, avatar_url, created_date
            FROM Users
            ORDER BY user_id
            """
        )

        rows = cursor.fetchall()
        conn.close()
        conn = None

        return [
            {
                "user_id": row.user_id,
                "username": row.username,
                "email": row.email,
                "bio": row.bio or "",
                "avatar_url": row.avatar_url or "",
                "created_date": str(row.created_date),
            }
            for row in rows
        ]

    except Exception as e:
        if conn:
            conn.close()
        raise HTTPException(status_code=500, detail=str(e))


# ==========================================
# PROFİL
# ==========================================

@app.get("/profile/{user_id}")
def get_user_profile(user_id: int, viewer_id: Optional[int] = None):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            SELECT user_id, username, email, bio, avatar_url, created_date
            FROM Users
            WHERE user_id = ?
            """,
            (user_id,),
        )

        user = cursor.fetchone()
        if not user:
            raise HTTPException(status_code=404, detail="Kullanıcı bulunamadı.")

        cursor.execute("SELECT COUNT(*) FROM Posts WHERE user_id = ?", (user_id,))
        post_count = cursor.fetchone()[0]

        cursor.execute(
            "SELECT COUNT(*) FROM Followers WHERE following_id = ?",
            (user_id,),
        )
        follower_count = cursor.fetchone()[0]

        cursor.execute(
            "SELECT COUNT(*) FROM Followers WHERE follower_id = ?",
            (user_id,),
        )
        following_count = cursor.fetchone()[0]

        is_following = False
        if viewer_id is not None and viewer_id != user_id:
            cursor.execute(
                """
                SELECT COUNT(*) FROM Followers
                WHERE follower_id = ? AND following_id = ?
                """,
                (viewer_id, user_id),
            )
            is_following = cursor.fetchone()[0] > 0

        check_uid = viewer_id if viewer_id is not None else user_id

        cursor.execute(
            """
            SELECT
                p.post_id,
                p.user_id,
                p.content,
                p.image_url,
                p.created_date,
                (SELECT COUNT(*) FROM Likes l WHERE l.post_id = p.post_id) AS like_count,
                (SELECT COUNT(*) FROM Comments c WHERE c.post_id = p.post_id) AS comment_count,
                CASE
                    WHEN EXISTS (
                        SELECT 1 FROM Likes l2
                        WHERE l2.post_id = p.post_id AND l2.user_id = ?
                    ) THEN 1 ELSE 0
                END AS is_liked
            FROM Posts p
            WHERE p.user_id = ?
            ORDER BY p.created_date DESC, p.post_id DESC
            """,
            (check_uid, user_id),
        )

        my_posts = [
            {
                "post_id": r.post_id,
                "user_id": r.user_id,
                "username": user.username,
                "avatar_url": user.avatar_url or "",
                "content": r.content,
                "image_url": r.image_url,
                "created_date": str(r.created_date),
                "like_count": r.like_count,
                "comment_count": r.comment_count,
                "is_liked": bool(r.is_liked),
            }
            for r in cursor.fetchall()
        ]

        conn.close()
        conn = None

        return {
            "user_id": user.user_id,
            "username": user.username,
            "email": user.email,
            "bio": user.bio or "",
            "avatar_url": user.avatar_url or "",
            "created_date": str(user.created_date),
            "post_count": post_count,
            "follower_count": follower_count,
            "following_count": following_count,
            "is_following": is_following,
            "posts": my_posts,
        }

    except HTTPException:
        if conn:
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.close()
        raise HTTPException(status_code=500, detail=str(e))


# ==========================================
# GÖNDERİLER
# ==========================================

@app.get("/posts")
def get_posts(user_id: Optional[int] = None, q: Optional[str] = None):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        check_uid = user_id if user_id is not None else -1
        search_term = q.strip() if q else ""

        if search_term:
            like_pattern = f"%{search_term}%"
            cursor.execute(
                """
                SELECT
                    p.post_id,
                    p.user_id,
                    u.username,
                    u.avatar_url,
                    p.content,
                    p.image_url,
                    p.created_date,
                    (SELECT COUNT(*) FROM Likes l WHERE l.post_id = p.post_id) AS like_count,
                    (SELECT COUNT(*) FROM Comments c WHERE c.post_id = p.post_id) AS comment_count,
                    CASE
                        WHEN EXISTS (
                            SELECT 1 FROM Likes l2
                            WHERE l2.post_id = p.post_id AND l2.user_id = ?
                        ) THEN 1 ELSE 0
                    END AS is_liked
                FROM Posts p
                INNER JOIN Users u ON p.user_id = u.user_id
                WHERE p.content LIKE ? OR u.username LIKE ?
                ORDER BY p.created_date DESC, p.post_id DESC
                """,
                (check_uid, like_pattern, like_pattern),
            )
        else:
            cursor.execute(
                """
                SELECT
                    p.post_id,
                    p.user_id,
                    u.username,
                    u.avatar_url,
                    p.content,
                    p.image_url,
                    p.created_date,
                    (SELECT COUNT(*) FROM Likes l WHERE l.post_id = p.post_id) AS like_count,
                    (SELECT COUNT(*) FROM Comments c WHERE c.post_id = p.post_id) AS comment_count,
                    CASE
                        WHEN EXISTS (
                            SELECT 1 FROM Likes l2
                            WHERE l2.post_id = p.post_id AND l2.user_id = ?
                        ) THEN 1 ELSE 0
                    END AS is_liked
                FROM Posts p
                INNER JOIN Users u ON p.user_id = u.user_id
                ORDER BY p.created_date DESC, p.post_id DESC
                """,
                (check_uid,),
            )

        rows = cursor.fetchall()
        conn.close()
        conn = None

        return [
            {
                "post_id": row.post_id,
                "user_id": row.user_id,
                "username": row.username,
                "avatar_url": row.avatar_url or "",
                "content": row.content,
                "image_url": row.image_url,
                "created_date": str(row.created_date),
                "like_count": row.like_count,
                "comment_count": row.comment_count,
                "is_liked": bool(row.is_liked),
            }
            for row in rows
        ]

    except Exception as e:
        if conn:
            conn.close()
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/posts", status_code=201)
def create_post(post: PostCreate):
    conn = None
    try:
        content = post.content.strip()
        if not content:
            raise HTTPException(status_code=400, detail="Gönderi içeriği boş olamaz.")

        image_url = normalize_image_url(post.image_url)

        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            INSERT INTO Posts (user_id, content, image_url)
            OUTPUT INSERTED.post_id, INSERTED.created_date
            VALUES (?, ?, ?)
            """,
            (post.user_id, content, image_url),
        )

        created = cursor.fetchone()
        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Gonderi basariyla eklendi",
            "post_id": created.post_id,
            "user_id": post.user_id,
            "content": content,
            "image_url": image_url,
            "created_date": str(created.created_date),
        }

    except HTTPException:
        if conn:
            conn.rollback()
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()
        raise HTTPException(status_code=400, detail=str(e))


@app.put("/posts/{post_id}", status_code=200)
def update_post(post_id: int, req: PostUpdate):
    conn = None
    try:
        content = req.content.strip()
        if not content:
            raise HTTPException(status_code=400, detail="Gönderi içeriği boş olamaz.")

        image_url = normalize_image_url(req.image_url)

        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            "SELECT post_id, user_id FROM Posts WHERE post_id = ?",
            (post_id,),
        )
        existing = cursor.fetchone()

        if not existing:
            raise HTTPException(status_code=404, detail="Gönderi bulunamadı.")

        if existing.user_id != req.user_id:
            raise HTTPException(
                status_code=403,
                detail="Bu gönderiyi yalnızca sahibi düzenleyebilir.",
            )

        cursor.execute(
            """
            UPDATE Posts
            SET content = ?, image_url = ?
            WHERE post_id = ?
            """,
            (content, image_url, post_id),
        )

        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Gönderi güncellendi.",
            "post_id": post_id,
            "content": content,
            "image_url": image_url,
        }

    except HTTPException:
        if conn:
            conn.rollback()
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()
        raise HTTPException(status_code=400, detail=str(e))


@app.delete("/posts/{post_id}", status_code=200)
def delete_post(post_id: int, req: PostDelete):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            "SELECT post_id, user_id FROM Posts WHERE post_id = ?",
            (post_id,),
        )

        existing = cursor.fetchone()

        if not existing:
            raise HTTPException(status_code=404, detail="Gönderi bulunamadı.")

        if existing.user_id != req.user_id:
            raise HTTPException(
                status_code=403,
                detail="Bu gönderiyi yalnızca sahibi silebilir.",
            )

        cursor.execute("DELETE FROM Likes WHERE post_id = ?", (post_id,))
        cursor.execute("DELETE FROM Comments WHERE post_id = ?", (post_id,))
        cursor.execute("DELETE FROM Posts WHERE post_id = ?", (post_id,))

        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Gönderi başarıyla silindi",
            "post_id": post_id,
        }

    except HTTPException:
        if conn:
            conn.rollback()
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()
        raise HTTPException(status_code=400, detail=str(e))


# ==========================================
# BEĞENİLER (TOGGLE + IDEMPOTENT)
# ==========================================

@app.post("/likes/toggle", status_code=200)
def toggle_like(like: LikeCreate):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute("SELECT 1 FROM Posts WHERE post_id = ?", (like.post_id,))
        if not cursor.fetchone():
            raise HTTPException(status_code=404, detail="Gönderi bulunamadı.")

        cursor.execute(
            """
            SELECT TOP 1 like_id
            FROM Likes
            WHERE user_id = ? AND post_id = ?
            """,
            (like.user_id, like.post_id),
        )
        existing = cursor.fetchone()

        if existing:
            cursor.execute(
                "DELETE FROM Likes WHERE user_id = ? AND post_id = ?",
                (like.user_id, like.post_id),
            )
            count = get_like_count(cursor, like.post_id)
            conn.commit()
            conn.close()
            conn = None

            return {
                "message": "Beğeni geri çekildi.",
                "user_id": like.user_id,
                "post_id": like.post_id,
                "is_liked": False,
                "like_count": count,
            }

        try:
            cursor.execute(
                "INSERT INTO Likes (user_id, post_id) VALUES (?, ?)",
                (like.user_id, like.post_id),
            )
            count = get_like_count(cursor, like.post_id)
            conn.commit()
            conn.close()
            conn = None

            return {
                "message": "Gönderi beğenildi!",
                "user_id": like.user_id,
                "post_id": like.post_id,
                "is_liked": True,
                "like_count": count,
            }

        except Exception as insert_err:
            err_msg = str(insert_err)
            if is_duplicate_error(err_msg):
                conn.rollback()
                count = get_like_count(cursor, like.post_id)
                conn.close()
                conn = None
                return {
                    "message": "Gönderi zaten beğenilmiş.",
                    "user_id": like.user_id,
                    "post_id": like.post_id,
                    "is_liked": True,
                    "like_count": count,
                }
            if is_self_like_trigger_error(err_msg):
                conn.rollback()
                conn.close()
                conn = None
                raise HTTPException(
                    status_code=400,
                    detail="SQL Server'daki dbo.Likes trigger'ı kendi gönderini beğenmeyi engelliyor. SSMS'te 'DISABLE TRIGGER ALL ON dbo.Likes;' çalıştırın.",
                )
            raise

    except HTTPException:
        if conn:
            conn.rollback()
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()
        raise HTTPException(status_code=400, detail=str(e))


@app.post("/likes", status_code=201)
def create_like(like: LikeCreate):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            SELECT TOP 1 like_id
            FROM Likes
            WHERE user_id = ? AND post_id = ?
            """,
            (like.user_id, like.post_id),
        )
        existing = cursor.fetchone()

        if existing:
            count = get_like_count(cursor, like.post_id)
            conn.close()
            conn = None
            return JSONResponse(
                status_code=200,
                content={
                    "message": "Bu gönderi zaten beğenilmiş.",
                    "like_id": existing[0],
                    "user_id": like.user_id,
                    "post_id": like.post_id,
                    "is_liked": True,
                    "already_liked": True,
                    "like_count": count,
                },
            )

        cursor.execute(
            "INSERT INTO Likes (user_id, post_id) VALUES (?, ?)",
            (like.user_id, like.post_id),
        )
        cursor.execute(
            """
            SELECT TOP 1 like_id
            FROM Likes
            WHERE user_id = ? AND post_id = ?
            ORDER BY like_id DESC
            """,
            (like.user_id, like.post_id),
        )
        row = cursor.fetchone()
        count = get_like_count(cursor, like.post_id)

        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Begeni eklendi",
            "like_id": row[0] if row else None,
            "user_id": like.user_id,
            "post_id": like.post_id,
            "is_liked": True,
            "already_liked": False,
            "like_count": count,
        }

    except Exception as e:
        err_msg = str(e)
        if is_duplicate_error(err_msg) and conn:
            conn.rollback()
            cursor = conn.cursor()
            count = get_like_count(cursor, like.post_id)
            conn.close()
            conn = None
            return JSONResponse(
                status_code=200,
                content={
                    "message": "Bu gönderi zaten beğenilmiş.",
                    "user_id": like.user_id,
                    "post_id": like.post_id,
                    "is_liked": True,
                    "already_liked": True,
                    "like_count": count,
                },
            )
        if conn:
            conn.rollback()
            conn.close()
        if is_self_like_trigger_error(err_msg):
            raise HTTPException(
                status_code=400,
                detail="SQL Server'daki dbo.Likes trigger'ı kendi gönderini beğenmeyi engelliyor. SSMS'te 'DISABLE TRIGGER ALL ON dbo.Likes;' çalıştırın.",
            )
        raise HTTPException(status_code=400, detail=err_msg)


@app.delete("/likes", status_code=200)
def delete_like(user_id: int, post_id: int):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            "DELETE FROM Likes WHERE user_id = ? AND post_id = ?",
            (user_id, post_id),
        )
        deleted_count = cursor.rowcount
        count = get_like_count(cursor, post_id)

        conn.commit()
        conn.close()
        conn = None

        return {
            "message": (
                "Beğeni geri çekildi."
                if deleted_count > 0
                else "Beğeni zaten kaldırılmış."
            ),
            "user_id": user_id,
            "post_id": post_id,
            "is_liked": False,
            "like_count": count,
        }

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()
        raise HTTPException(status_code=400, detail=str(e))


# ==========================================
# TAKİP ETME & TAKİPÇİ LİSTELERİ
# ==========================================

@app.post("/follows", status_code=201)
def create_follow(follow: FollowCreate):
    conn = None
    try:
        if follow.follower_id == follow.following_id:
            raise HTTPException(
                status_code=400,
                detail="Kendinizi takip edemezsiniz.",
            )

        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            SELECT TOP 1 follow_id
            FROM Followers
            WHERE follower_id = ? AND following_id = ?
            """,
            (follow.follower_id, follow.following_id),
        )
        existing = cursor.fetchone()

        if existing:
            conn.close()
            conn = None
            return {
                "message": "Bu kullanıcı zaten takip ediliyor.",
                "follow_id": existing[0],
                "follower_id": follow.follower_id,
                "following_id": follow.following_id,
                "already_following": True,
            }

        cursor.execute(
            "INSERT INTO Followers (follower_id, following_id) VALUES (?, ?)",
            (follow.follower_id, follow.following_id),
        )
        cursor.execute(
            """
            SELECT TOP 1 follow_id
            FROM Followers
            WHERE follower_id = ? AND following_id = ?
            ORDER BY follow_id DESC
            """,
            (follow.follower_id, follow.following_id),
        )
        created = cursor.fetchone()

        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Takip islemi basarili",
            "follow_id": created[0] if created else None,
            "follower_id": follow.follower_id,
            "following_id": follow.following_id,
            "already_following": False,
        }

    except HTTPException:
        if conn:
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()

        if is_duplicate_error(str(e)):
            return {
                "message": "Bu kullanıcı zaten takip ediliyor.",
                "follower_id": follow.follower_id,
                "following_id": follow.following_id,
                "already_following": True,
            }

        raise HTTPException(status_code=400, detail=str(e))


@app.delete("/follows", status_code=200)
def delete_follow(follower_id: int, following_id: int):
    conn = None
    try:
        if follower_id == following_id:
            raise HTTPException(status_code=400, detail="Geçersiz takip işlemi.")

        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            "DELETE FROM Followers WHERE follower_id = ? AND following_id = ?",
            (follower_id, following_id),
        )
        deleted_count = cursor.rowcount

        conn.commit()
        conn.close()
        conn = None

        if deleted_count == 0:
            raise HTTPException(status_code=404, detail="Takip kaydı bulunamadı.")

        return {
            "message": "Takipten başarıyla çıkıldı.",
            "follower_id": follower_id,
            "following_id": following_id,
            "is_following": False,
        }

    except HTTPException:
        if conn:
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()
        raise HTTPException(status_code=400, detail=str(e))


@app.get("/follows/{user_id}")
def get_following_users(user_id: int):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            SELECT
                f.follow_id,
                f.follower_id,
                f.following_id,
                u.username,
                u.avatar_url,
                u.bio
            FROM Followers f
            INNER JOIN Users u ON u.user_id = f.following_id
            WHERE f.follower_id = ?
            ORDER BY f.follow_id DESC
            """,
            (user_id,),
        )

        rows = cursor.fetchall()
        conn.close()
        conn = None

        return [
            {
                "follow_id": row.follow_id,
                "user_id": row.following_id,
                "follower_id": row.follower_id,
                "following_id": row.following_id,
                "username": row.username,
                "avatar_url": row.avatar_url or "",
                "bio": row.bio or "",
            }
            for row in rows
        ]

    except Exception as e:
        if conn:
            conn.close()
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/followers/{user_id}")
def get_followers(user_id: int):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            SELECT
                f.follow_id,
                f.follower_id,
                f.following_id,
                u.username,
                u.avatar_url,
                u.bio
            FROM Followers f
            INNER JOIN Users u ON u.user_id = f.follower_id
            WHERE f.following_id = ?
            ORDER BY f.follow_id DESC
            """,
            (user_id,),
        )

        rows = cursor.fetchall()
        conn.close()
        conn = None

        return [
            {
                "follow_id": row.follow_id,
                "user_id": row.follower_id,
                "follower_id": row.follower_id,
                "following_id": row.following_id,
                "username": row.username,
                "avatar_url": row.avatar_url or "",
                "bio": row.bio or "",
            }
            for row in rows
        ]

    except Exception as e:
        if conn:
            conn.close()
        raise HTTPException(status_code=500, detail=str(e))


# ==========================================
# TAKİP EDİLENLERİN GÖNDERİ AKIŞI
# ==========================================

@app.get("/feed/{user_id}")
def get_following_feed(user_id: int, q: Optional[str] = None):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        search_term = q.strip() if q else ""

        if search_term:
            like_pattern = f"%{search_term}%"
            cursor.execute(
                """
                SELECT
                    p.post_id,
                    p.user_id,
                    u.username AS author_username,
                    u.avatar_url,
                    p.content,
                    p.image_url,
                    p.created_date,
                    (SELECT COUNT(*) FROM Likes l WHERE l.post_id = p.post_id) AS like_count,
                    (SELECT COUNT(*) FROM Comments c WHERE c.post_id = p.post_id) AS comment_count,
                    CASE
                        WHEN EXISTS (
                            SELECT 1 FROM Likes l2
                            WHERE l2.post_id = p.post_id AND l2.user_id = ?
                        ) THEN 1 ELSE 0
                    END AS is_liked
                FROM Posts p
                INNER JOIN Followers f ON f.following_id = p.user_id
                INNER JOIN Users u ON u.user_id = p.user_id
                WHERE f.follower_id = ?
                  AND (p.content LIKE ? OR u.username LIKE ?)
                ORDER BY p.created_date DESC, p.post_id DESC
                """,
                (user_id, user_id, like_pattern, like_pattern),
            )
        else:
            cursor.execute(
                """
                SELECT
                    p.post_id,
                    p.user_id,
                    u.username AS author_username,
                    u.avatar_url,
                    p.content,
                    p.image_url,
                    p.created_date,
                    (SELECT COUNT(*) FROM Likes l WHERE l.post_id = p.post_id) AS like_count,
                    (SELECT COUNT(*) FROM Comments c WHERE c.post_id = p.post_id) AS comment_count,
                    CASE
                        WHEN EXISTS (
                            SELECT 1 FROM Likes l2
                            WHERE l2.post_id = p.post_id AND l2.user_id = ?
                        ) THEN 1 ELSE 0
                    END AS is_liked
                FROM Posts p
                INNER JOIN Followers f ON f.following_id = p.user_id
                INNER JOIN Users u ON u.user_id = p.user_id
                WHERE f.follower_id = ?
                ORDER BY p.created_date DESC, p.post_id DESC
                """,
                (user_id, user_id),
            )

        rows = cursor.fetchall()
        conn.close()
        conn = None

        return [
            {
                "post_id": row.post_id,
                "user_id": row.user_id,
                "username": row.author_username,
                "author_username": row.author_username,
                "avatar_url": row.avatar_url or "",
                "content": row.content,
                "image_url": row.image_url,
                "created_date": str(row.created_date),
                "like_count": row.like_count,
                "comment_count": row.comment_count,
                "is_liked": bool(row.is_liked),
            }
            for row in rows
        ]

    except Exception as e:
        if conn:
            conn.close()
        raise HTTPException(status_code=500, detail=str(e))


# ==========================================
# MESAJLAR
# ==========================================

@app.post("/messages", status_code=201)
def send_message(message: MessageCreate):
    conn = None
    try:
        content = message.content.strip()

        if not content:
            raise HTTPException(status_code=400, detail="Mesaj boş olamaz.")

        if message.sender_id == message.receiver_id:
            raise HTTPException(
                status_code=400,
                detail="Kendinize mesaj gönderemezsiniz.",
            )

        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            INSERT INTO Messages (sender_id, receiver_id, content)
            OUTPUT
                INSERTED.message_id,
                INSERTED.created_date,
                INSERTED.is_read
            VALUES (?, ?, ?)
            """,
            (message.sender_id, message.receiver_id, content),
        )

        created = cursor.fetchone()
        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Mesaj başarıyla gönderildi.",
            "message_id": created.message_id,
            "sender_id": message.sender_id,
            "receiver_id": message.receiver_id,
            "content": content,
            "created_date": str(created.created_date),
            "is_read": created.is_read,
        }

    except HTTPException:
        if conn:
            conn.rollback()
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()
        raise HTTPException(status_code=400, detail=str(e))


@app.get("/messages/{user_id}/{other_user_id}")
def get_messages(user_id: int, other_user_id: int):
    conn = None
    try:
        if user_id == other_user_id:
            raise HTTPException(status_code=400, detail="Geçersiz kullanıcı seçimi.")

        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            SELECT
                m.message_id,
                m.sender_id,
                m.receiver_id,
                m.content,
                m.created_date,
                m.is_read,
                sender.username AS sender_username,
                receiver.username AS receiver_username
            FROM Messages m
            INNER JOIN Users sender ON sender.user_id = m.sender_id
            INNER JOIN Users receiver ON receiver.user_id = m.receiver_id
            WHERE
                (m.sender_id = ? AND m.receiver_id = ?)
                OR
                (m.sender_id = ? AND m.receiver_id = ?)
            ORDER BY m.created_date ASC, m.message_id ASC
            """,
            (user_id, other_user_id, other_user_id, user_id),
        )

        rows = cursor.fetchall()
        conn.close()
        conn = None

        return [
            {
                "message_id": row.message_id,
                "sender_id": row.sender_id,
                "receiver_id": row.receiver_id,
                "content": row.content,
                "created_date": str(row.created_date),
                "is_read": bool(row.is_read),
                "sender_username": row.sender_username,
                "receiver_username": row.receiver_username,
            }
            for row in rows
        ]

    except HTTPException:
        if conn:
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.close()
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/conversations/{user_id}")
def get_conversations(user_id: int):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            WITH ConversationMessages AS
            (
                SELECT
                    CASE
                        WHEN sender_id = ?
                        THEN receiver_id
                        ELSE sender_id
                    END AS other_user_id,
                    message_id,
                    sender_id,
                    receiver_id,
                    content,
                    created_date,
                    ROW_NUMBER() OVER (
                        PARTITION BY
                            CASE
                                WHEN sender_id = ?
                                THEN receiver_id
                                ELSE sender_id
                            END
                        ORDER BY created_date DESC, message_id DESC
                    ) AS rn
                FROM Messages
                WHERE sender_id = ? OR receiver_id = ?
            )
            SELECT
                cm.other_user_id,
                u.username,
                u.avatar_url,
                cm.message_id,
                cm.sender_id,
                cm.receiver_id,
                cm.content,
                cm.created_date,
                (
                    SELECT COUNT(*)
                    FROM Messages unread
                    WHERE unread.sender_id = cm.other_user_id
                      AND unread.receiver_id = ?
                      AND unread.is_read = 0
                ) AS unread_count
            FROM ConversationMessages cm
            INNER JOIN Users u ON u.user_id = cm.other_user_id
            WHERE cm.rn = 1
            ORDER BY cm.created_date DESC, cm.message_id DESC
            """,
            (user_id, user_id, user_id, user_id, user_id),
        )

        rows = cursor.fetchall()
        conn.close()
        conn = None

        return [
            {
                "other_user_id": row.other_user_id,
                "username": row.username,
                "avatar_url": row.avatar_url or "",
                "last_message_id": row.message_id,
                "last_sender_id": row.sender_id,
                "last_receiver_id": row.receiver_id,
                "last_message": row.content,
                "last_message_date": str(row.created_date),
                "unread_count": row.unread_count,
            }
            for row in rows
        ]

    except Exception as e:
        if conn:
            conn.close()
        raise HTTPException(status_code=500, detail=str(e))


@app.put("/messages/read/{user_id}/{other_user_id}")
def mark_messages_as_read(user_id: int, other_user_id: int):
    conn = None
    try:
        if user_id == other_user_id:
            raise HTTPException(status_code=400, detail="Geçersiz kullanıcı seçimi.")

        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            UPDATE Messages
            SET is_read = 1
            WHERE sender_id = ?
              AND receiver_id = ?
              AND is_read = 0
            """,
            (other_user_id, user_id),
        )

        updated_count = cursor.rowcount
        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Mesajlar okundu olarak işaretlendi.",
            "updated_count": updated_count,
            "user_id": user_id,
            "other_user_id": other_user_id,
        }

    except HTTPException:
        if conn:
            conn.rollback()
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()
        raise HTTPException(status_code=400, detail=str(e))


# ==========================================
# YORUMLAR
# ==========================================

@app.get("/posts/{post_id}/comments")
def get_post_comments(post_id: int):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            SELECT
                c.comment_id,
                c.post_id,
                c.user_id,
                u.username,
                u.avatar_url,
                c.content,
                c.created_date
            FROM Comments c
            INNER JOIN Users u ON u.user_id = c.user_id
            WHERE c.post_id = ?
            ORDER BY c.created_date ASC, c.comment_id ASC
            """,
            (post_id,),
        )

        rows = cursor.fetchall()
        conn.close()
        conn = None

        return [
            {
                "comment_id": row.comment_id,
                "post_id": row.post_id,
                "user_id": row.user_id,
                "username": row.username,
                "avatar_url": row.avatar_url or "",
                "content": row.content,
                "created_date": str(row.created_date),
            }
            for row in rows
        ]

    except Exception as e:
        if conn:
            conn.close()
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/comments", status_code=201)
def create_comment(comment: CommentCreate):
    conn = None
    try:
        content = comment.content.strip()

        if not content:
            raise HTTPException(status_code=400, detail="Yorum boş olamaz.")

        if len(content) > 1000:
            raise HTTPException(
                status_code=400,
                detail="Yorum en fazla 1000 karakter olabilir.",
            )

        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            """
            INSERT INTO Comments (post_id, user_id, content)
            OUTPUT INSERTED.comment_id, INSERTED.created_date
            VALUES (?, ?, ?)
            """,
            (comment.post_id, comment.user_id, content),
        )

        created = cursor.fetchone()
        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Yorum başarıyla eklendi.",
            "comment_id": created.comment_id,
            "post_id": comment.post_id,
            "user_id": comment.user_id,
            "content": content,
            "created_date": str(created.created_date),
        }

    except HTTPException:
        if conn:
            conn.rollback()
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()
        raise HTTPException(status_code=400, detail=str(e))


@app.delete("/comments/{comment_id}")
def delete_comment(comment_id: int, req: CommentDelete):
    conn = None
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute(
            "SELECT comment_id, user_id FROM Comments WHERE comment_id = ?",
            (comment_id,),
        )
        existing = cursor.fetchone()

        if not existing:
            raise HTTPException(status_code=404, detail="Yorum bulunamadı.")

        if existing.user_id != req.user_id:
            raise HTTPException(
                status_code=403,
                detail="Yalnızca kendi yorumunuzu silebilirsiniz.",
            )

        cursor.execute("DELETE FROM Comments WHERE comment_id = ?", (comment_id,))

        conn.commit()
        conn.close()
        conn = None

        return {
            "message": "Yorum başarıyla silindi.",
            "comment_id": comment_id,
        }

    except HTTPException:
        if conn:
            conn.rollback()
            conn.close()
        raise

    except Exception as e:
        if conn:
            conn.rollback()
            conn.close()
        raise HTTPException(status_code=400, detail=str(e))