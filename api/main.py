import base64
import hashlib
import hmac
import logging
from html import escape
import os
import secrets
import smtplib
import ssl
import unicodedata
from datetime import timedelta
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
                         "/auth/profile", "/auth/rankings", "/auth/battle-start", "/auth/delete-account",
                         "/auth/review-login"}:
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


def lock_email(conn, email):
    # Serialize link creation, verification and deletion for this email.
    # A link created before deletion must never recreate the deleted account.
    conn.execute("SELECT pg_advisory_xact_lock(hashtextextended(%s, 0))", (email,))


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



# Review identities cannot originate from the ordinary EmailStr flow.
REVIEW_PREFIX = "play-review:"


def review_code():
    value = os.getenv("PLAY_REVIEW_CODE", "")
    if (os.getenv("PLAY_REVIEW_ENABLED") == "1" and
            32 <= len(value) <= 128 and value.isascii() and value.isalnum()):
        return value
    return None


def review_namespace(code):
    key = hmac.digest(code.encode(), b"lucky-defence/play-review/v1", "sha256")
    return REVIEW_PREFIX + key.hex() + ":"


def check_review_session(email):
    if email.startswith(REVIEW_PREFIX):
        code = review_code()
        if not code or not email.startswith(review_namespace(code)):
            raise HTTPException(401)


class ReviewLogin(BaseModel):
    code: str = Field(min_length=1, max_length=128, pattern=r"^[A-Za-z0-9]+$")


@app.post("/auth/review-login")
def review_login(body: ReviewLogin, request: Request):
    expected = review_code()
    if not expected:
        raise HTTPException(404)
    with db() as conn:
        conn.execute("DELETE FROM ld_mail_limits WHERE started_at <= now() - interval '1 hour'")
        limit(conn, "review-ip:" + (request.client.host if request.client else "unknown"), 25, 0)
    if not secrets.compare_digest(body.code, expected):
        raise HTTPException(403)
    device = secrets.token_urlsafe(32)
    email = review_namespace(expected) + secrets.token_hex(16)
    with db() as conn:
        user = conn.execute("""
            INSERT INTO ld_accounts(email) VALUES (%s) RETURNING id
        """, (email,)).fetchone()[0]
        conn.execute("""
            INSERT INTO ld_sessions (device_hash,email,account_id,expires_at)
            VALUES (%s,%s,%s,now()+interval '30 days')
        """, (digest(device), email, user))
    return {"device": device, "id": user, "email": "Play review", "review": True}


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
        lock_email(conn, email)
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
        link = digest(body.token)
        candidate = conn.execute("""
            SELECT email FROM ld_sessions
            WHERE link_hash=%s AND expires_at>now() AND attempts<5
        """, (link,)).fetchone()
        if not candidate:
            raise HTTPException(410)
        lock_email(conn, candidate[0])
        row = conn.execute("""
            SELECT device_hash,email FROM ld_sessions
            WHERE link_hash=%s AND expires_at>now() AND attempts<5 FOR UPDATE
        """, (link,)).fetchone()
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
    check_review_session(row[1])
    review = row[1].startswith(REVIEW_PREFIX)
    return {"verified": row[0] is not None, "id": row[0],
            "email": "Play review" if review else row[1], "review": review}


@app.post("/auth/logout")
def logout(authorization: str = Header(default="")):
    key = device_key(authorization)
    with db() as conn:
        conn.execute("DELETE FROM ld_sessions WHERE device_hash=%s", (key,))
    return {"ok": True}


def verified_account(conn, authorization):
    row = conn.execute("""
        SELECT account_id,email FROM ld_sessions
        WHERE device_hash=%s AND account_id IS NOT NULL
          AND expires_at>now() AND attempts<5
        FOR SHARE
    """, (device_key(authorization),)).fetchone()
    if not row:
        raise HTTPException(401)
    check_review_session(row[1])
    return row[0]


class DeleteAccount(BaseModel):
    confirm: bool = Field(strict=True)


@app.post("/auth/delete-account")
def delete_account(body: DeleteAccount, authorization: str = Header(default="")):
    # Authenticate the caller; never accept an account ID or email from the body.
    if not body.confirm:
        raise HTTPException(400, "confirmation_required")
    with db() as conn:
        key = device_key(authorization)
        row = conn.execute("""
            SELECT email FROM ld_sessions WHERE device_hash=%s
            AND account_id IS NOT NULL AND expires_at>now() AND attempts<5
        """, (key,)).fetchone()
        if not row:
            raise HTTPException(401)
        lock_email(conn, row[0])
        # Re-check the session under the email lock. Delete sessions before the
        # account so concurrent profile requests can finish without an inverted lock order.
        row = conn.execute("""
            SELECT email, account_id FROM ld_sessions WHERE device_hash=%s
            AND account_id IS NOT NULL AND expires_at>now() AND attempts<5
        """, (key,)).fetchone()
        if not row:
            raise HTTPException(401)
        email, account = row
        check_review_session(email)
        conn.execute("DELETE FROM ld_sessions WHERE email=%s", (email,))
        conn.execute("DELETE FROM ld_accounts WHERE id=%s", (account,))
        # The FK also removes linked sessions and game records.
        # Mail-abuse rate limits remain until the normal expiration/cleanup.
    return {"deleted": True}


class EnergySeed(BaseModel):
    legacyEnergy: int = Field(default=10, strict=True, ge=0, le=10)
    legacyElapsedSeconds: int = Field(default=0, strict=True, ge=0, lt=600)


class ProfileUpdate(EnergySeed):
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


MAX_ENERGY = 10
RECOVERY = timedelta(minutes=10)


def account_state(conn, account, body, *, spend=False, name=None, legacy_name=None):
    # Serialize energy, nickname and record changes for this account across devices.
    old_name, balance, anchor = conn.execute("""
        SELECT nickname, energy, energy_updated_at FROM ld_accounts
        WHERE id=%s FOR UPDATE
    """, (account,)).fetchone()
    now = conn.execute("SELECT clock_timestamp()").fetchone()[0]
    nickname = name or old_name or legacy_name
    if anchor is None:
        # Import the device balance once. Never trust a device timestamp.
        balance = body.legacyEnergy
        anchor = now - timedelta(seconds=body.legacyElapsedSeconds)
    ticks = max(0, (now - anchor) // RECOVERY)
    balance = min(MAX_ENERGY, balance + ticks)
    anchor = now if balance == MAX_ENERGY else anchor + ticks * RECOVERY
    started = spend and balance > 0
    if started:
        balance -= 1
    conn.execute("""
        UPDATE ld_accounts SET nickname=%s, energy=%s, energy_updated_at=%s WHERE id=%s
    """, (nickname, balance, anchor, account))
    elapsed = max(0, int((now - anchor).total_seconds()))
    return {"nickname": nickname, "energy": balance, "energyElapsedSeconds": elapsed,
            "started": started}


@app.post("/auth/battle-start")
def battle_start(body: EnergySeed, authorization: str = Header(default="")):
    with db() as conn:
        account = verified_account(conn, authorization)
        return account_state(conn, account, body, spend=True)


@app.post("/auth/profile")
def profile(body: ProfileUpdate, authorization: str = Header(default="")):
    with db() as conn:
        account = verified_account(conn, authorization)
        name = public_name(body.nickname)
        if body.nickname is not None and name is None:
            raise HTTPException(422, "invalid_nickname")
        if not body.wave and body.seconds:
            raise HTTPException(422, "invalid_record")
        state = account_state(conn, account, body, name=name,
                              legacy_name=public_name(body.legacyNickname))
        if body.wave:
            conn.execute("""
                INSERT INTO ld_game_records AS g (account_id, best_wave, best_seconds)
                VALUES (%s, %s, %s)
                ON CONFLICT (account_id) DO UPDATE SET
                    best_wave = EXCLUDED.best_wave, best_seconds = EXCLUDED.best_seconds
                WHERE (EXCLUDED.best_wave, EXCLUDED.best_seconds) > (g.best_wave, g.best_seconds)
            """, (account, body.wave, body.seconds))
        record = conn.execute("""
            SELECT best_wave, best_seconds FROM ld_game_records WHERE account_id=%s
        """, (account,)).fetchone() or (0, 0)
    return {**state, "wave": record[0], "seconds": record[1]}


@app.post("/auth/rankings")
def rankings(authorization: str = Header(default="")):
    with db() as conn:
        account = verified_account(conn, authorization)
        rows = conn.execute("""
            WITH ranked AS (
                SELECT account_id, best_wave, best_seconds,
                       rank() OVER (ORDER BY best_wave DESC, best_seconds DESC) AS place,
                       row_number() OVER (ORDER BY best_wave DESC, best_seconds DESC, account_id) AS num
                FROM ld_game_records g
                WHERE (g.account_id = %s OR EXISTS (
                    SELECT 1 FROM ld_accounts owner
                    WHERE owner.id = g.account_id AND left(owner.email, %s) <> %s
                )) AND (NOT EXISTS (
                    SELECT 1 FROM ld_accounts viewer
                    WHERE viewer.id = %s AND left(viewer.email, %s) = %s
                ) OR g.account_id = %s)
            )
            SELECT r.account_id, a.nickname, r.best_wave, r.best_seconds, r.place
            FROM ranked r JOIN ld_accounts a ON a.id = r.account_id
            WHERE r.num <= 100 OR r.account_id = %s ORDER BY r.num
        """, (account, len(REVIEW_PREFIX), REVIEW_PREFIX, account,
                    len(REVIEW_PREFIX), REVIEW_PREFIX, account, account)).fetchall()
    entries = [{"playerId": user, "nickname": name, "wave": wave, "seconds": seconds, "rank": place}
               for user, name, wave, seconds, place in rows]
    mine = next((entry for entry in entries if entry["playerId"] == account), None)
    return {"entries": entries[:100], "me": mine}
