import base64
import hashlib
import logging
from html import escape
import os
import secrets
import smtplib
import ssl
import unicodedata
from email.message import EmailMessage
from pathlib import Path

import psycopg
from fastapi import FastAPI, Header, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
from pydantic import BaseModel, EmailStr, Field

logger = logging.getLogger("uvicorn.error")
app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)
app.add_middleware(CORSMiddleware,
    allow_origins=["https://app.bluewaikiki.top"],
    allow_methods=["POST"], allow_headers=["Authorization", "Content-Type"])
folder = Path(__file__).parent
icon_path = folder / "Icon-192.png"
if not icon_path.exists():
    icon_path = folder.parent / "web/icons/Icon-192.png"
icon = icon_path.read_bytes()
page = (folder / "verify.html").read_text().replace("ICON_DATA", base64.b64encode(icon).decode())
mail = (folder / "email.html").read_text()
base = os.getenv("PUBLIC_API_URL", "https://api.bluewaikiki.top/lucky_defence").rstrip("/")


@app.middleware("http")
async def protect(request: Request, call_next):
    # The platform proxy forwards the project prefix. Keep unprefixed routes
    # available for the container health check and local deployments.
    prefix = "/lucky_defence"
    path = request.scope["path"]
    if path == prefix or path.startswith(prefix + "/"):
        request.scope["path"] = path[len(prefix):] or "/"
        request.scope["raw_path"] = request.scope["path"].encode("utf-8")
    try:
        response = await call_next(request)
    except Exception:
        logger.exception("API request failed: %s", request.method)
        raise
    if response.status_code >= 400:
        route = request.scope["path"]
        if route not in {"/auth/email-link", "/auth/verify", "/auth/status", "/auth/logout",
                         "/auth/profile", "/auth/rankings"}:
            route = "other"
        logger.warning("API request failed: %s %s status=%d", request.method,
                       route, response.status_code)
    response.headers["Cache-Control"] = "no-store"
    response.headers["Referrer-Policy"] = "no-referrer"
    response.headers["X-Content-Type-Options"] = "nosniff"
    return response


def db():
    return psycopg.connect(os.environ["DATABASE_URL"], connect_timeout=5)


def digest(value):
    return hashlib.sha256(value.encode()).digest()


def device_key(header):
    if not header.startswith("Bearer ") or len(header) != 50:
        raise HTTPException(401)
    return digest(header[7:])


class Login(BaseModel):
    email: EmailStr


class Proof(BaseModel):
    token: str = Field(pattern=r"^[a-zA-Z0-9_-]{43}$")


@app.get("/")
@app.get("/healthz")
def health():
    return {"ok": True}


def send(email, token):
    msg = EmailMessage()
    msg["From"] = os.environ["SMTP_FROM"]
    msg["To"] = email
    msg["Subject"] = "[운빨디펜스] 이메일 로그인 인증"
    url = f"{base}/auth/verify#token={token}"
    msg.set_content(f"""아래 링크를 열면 게임에 로그인됩니다.

{url}

이 링크는 15분 동안 한 번만 사용할 수 있습니다.
직접 요청하지 않았다면 링크를 열지 말고 이 메일을 무시해 주세요.""")
    msg.add_alternative(mail.replace("LOGIN_URL", escape(url)), subtype="html")
    msg.get_payload()[-1].add_related(
        icon, maintype="image", subtype="png", cid="<knight@bluewaikiki.top>",
        disposition="inline")
    with smtplib.SMTP_SSL("smtp.resend.com", 465, timeout=10,
                          context=ssl.create_default_context()) as smtp:
        smtp.login("resend", os.environ["SMTP_PASSWORD"])
        smtp.send_message(msg)


def limit(conn, key, maximum, gap):
    allowed = conn.execute("""
        INSERT INTO ld_mail_limits AS m (bucket) VALUES (%s)
        ON CONFLICT (bucket) DO UPDATE SET
            last_sent = now(), sent = m.sent + 1
        WHERE m.sent < %s AND m.last_sent <= now() - %s * interval '1 second'
        RETURNING sent
    """, (digest(key), maximum, gap)).fetchone()
    if not allowed:
        raise HTTPException(429)


@app.post("/auth/email-link")
def request_link(body: Login, request: Request):
    if not os.getenv("SMTP_FROM") or not os.getenv("SMTP_PASSWORD"):
        raise HTTPException(503)
    email = body.email.lower()
    token, device = secrets.token_urlsafe(32), secrets.token_urlsafe(32)
    code = f"{secrets.randbelow(10000):04d}"
    with db() as conn:
        conn.execute("DELETE FROM ld_sessions WHERE expires_at <= now()")
        conn.execute("DELETE FROM ld_mail_limits WHERE started_at <= now() - interval '1 hour'")
        limit(conn, "email:" + email, 5, 60)
        limit(conn, "ip:" + (request.client.host if request.client else "unknown"), 60, 0)
        conn.execute("""
            INSERT INTO ld_sessions (device_hash,email,link_hash,code_hash)
            VALUES (%s,%s,%s,%s)
        """, (digest(device), email, digest(token), digest(token + code)))
    try:
        send(email, token)
    except (OSError, ValueError, smtplib.SMTPException) as exc:
        logger.error("Authentication email delivery failed: %s", type(exc).__name__)
        with db() as conn:
            conn.execute("DELETE FROM ld_sessions WHERE device_hash=%s", (digest(device),))
        raise HTTPException(503) from None
    return {"device": device, "code": code, "expiresInSeconds": 900}


@app.get("/auth/verify", response_class=HTMLResponse)
def confirm():
    nonce = secrets.token_hex(16)
    return HTMLResponse(page.replace("NONCE", nonce), headers={
        "Content-Security-Policy": f"default-src 'none'; script-src 'nonce-{nonce}'; "
        "img-src data:; style-src 'unsafe-inline'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'"
    })


@app.post("/auth/verify")
def verify(body: Proof):
    with db() as conn:
        row = conn.execute("""
            SELECT device_hash,email FROM ld_sessions
            WHERE link_hash=%s AND expires_at>now() AND attempts<5 FOR UPDATE
        """, (digest(body.token),)).fetchone()
        if not row:
            raise HTTPException(410)
        key, email = row
        user = conn.execute("""
            INSERT INTO ld_accounts(email) VALUES (%s)
            ON CONFLICT(email) DO UPDATE SET verified_at=now() RETURNING id
        """, (email,)).fetchone()[0]
        conn.execute("""
            UPDATE ld_sessions SET account_id=%s,link_hash=NULL,code_hash=NULL,
              expires_at=now()+interval '30 days' WHERE device_hash=%s
        """, (user, key))
    return {"verified": True}


@app.post("/auth/status")
def status(authorization: str = Header(default="")):
    key = device_key(authorization)
    with db() as conn:
        row = conn.execute("""
            SELECT account_id,email FROM ld_sessions WHERE device_hash=%s
            AND expires_at>now() AND attempts<5
        """, (key,)).fetchone()
    if not row:
        raise HTTPException(401)
    return {"verified": row[0] is not None, "id": row[0], "email": row[1]}


@app.post("/auth/logout")
def logout(authorization: str = Header(default="")):
    key = device_key(authorization)
    with db() as conn:
        conn.execute("DELETE FROM ld_sessions WHERE device_hash=%s", (key,))
    return {"ok": True}


def verified_account(conn, authorization):
    row = conn.execute("""
        SELECT account_id FROM ld_sessions
        WHERE device_hash=%s AND account_id IS NOT NULL
          AND expires_at>now() AND attempts<5
        FOR SHARE
    """, (device_key(authorization),)).fetchone()
    if not row:
        raise HTTPException(401)
    return row[0]


class ProfileUpdate(BaseModel):
    wave: int = Field(default=0, strict=True, ge=0, le=50)
    seconds: int = Field(default=0, strict=True, ge=0, le=86400)
    nickname: str | None = Field(default=None, max_length=100)
    legacyNickname: str | None = Field(default=None, max_length=100)


def public_name(value):
    if value is None:
        return None
    name = unicodedata.normalize("NFC", value.strip())
    if not 1 <= len(name) <= 12 or "@" in name or not name.isprintable():
        return None
    return name


@app.post("/auth/profile")
def profile(body: ProfileUpdate, authorization: str = Header(default="")):
    with db() as conn:
        account = verified_account(conn, authorization)
        name = public_name(body.nickname)
        if body.nickname is not None and name is None:
            raise HTTPException(422, "invalid_nickname")
        if not body.wave and body.seconds:
            raise HTTPException(422, "invalid_record")
        # Keep wave and time as a pair, even if two devices submit at once.
        # Only an explicit edit can replace an existing server nickname.
        row = conn.execute("""
            INSERT INTO ld_player_profiles AS p (account_id, nickname, best_wave, best_seconds)
            VALUES (%s, %s, %s, %s)
            ON CONFLICT (account_id) DO UPDATE SET
                nickname = COALESCE(%s::text, p.nickname, EXCLUDED.nickname),
                best_wave = GREATEST(p.best_wave, EXCLUDED.best_wave),
                best_seconds = CASE
                    WHEN EXCLUDED.best_wave > p.best_wave THEN EXCLUDED.best_seconds
                    WHEN EXCLUDED.best_wave = p.best_wave THEN GREATEST(p.best_seconds, EXCLUDED.best_seconds)
                    ELSE p.best_seconds END
            RETURNING nickname, best_wave, best_seconds
        """, (account, name or public_name(body.legacyNickname), body.wave, body.seconds, name)).fetchone()
    return {"nickname": row[0], "wave": row[1], "seconds": row[2]}


@app.post("/auth/rankings")
def rankings(authorization: str = Header(default="")):
    with db() as conn:
        account = verified_account(conn, authorization)
        rows = conn.execute("""
            WITH ranked AS (
                SELECT account_id, nickname, best_wave, best_seconds,
                       rank() OVER (ORDER BY best_wave DESC, best_seconds DESC) AS place,
                       row_number() OVER (ORDER BY best_wave DESC, best_seconds DESC, account_id) AS num
                FROM ld_player_profiles WHERE best_wave > 0
            )
            SELECT account_id, nickname, best_wave, best_seconds, place FROM ranked
            WHERE num <= 100 OR account_id = %s ORDER BY num
        """, (account,)).fetchall()
    entries = [{"playerId": user, "nickname": name, "wave": wave, "seconds": seconds, "rank": place}
               for user, name, wave, seconds, place in rows]
    mine = next((entry for entry in entries if entry["playerId"] == account), None)
    return {"entries": entries[:100], "me": mine}
