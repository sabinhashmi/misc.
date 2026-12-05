"""Avira Payment Server — FastAPI backend brokering TrustAp escrow transactions."""

import asyncio
import base64
import hmac
import logging
import os
import time
import urllib.parse
import uuid
from contextlib import asynccontextmanager
from datetime import datetime, timezone

import httpx
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field
from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded
from slowapi.util import get_remote_address
from supabase import Client, create_client

load_dotenv()

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s %(message)s",
)
logger = logging.getLogger("avira.payment")

# ---------------------------------------------------------------------------
# Config
# ---------------------------------------------------------------------------

_ENV = os.environ.get("ENV", "development").lower()
_IS_PROD = _ENV == "production"

TRUSTAP_API_KEY = os.environ.get("TRUSTAP_API_KEY", "")
TRUSTAP_BASE_URL = os.environ.get("TRUSTAP_BASE_URL", "https://dev.stage.trustap.com/api/v1")
TRUSTAP_ACTIONS_URL = os.environ.get("TRUSTAP_ACTIONS_URL", "https://actions.stage.trustap.com")
TRUSTAP_REDIRECT_URI = os.environ.get("TRUSTAP_REDIRECT_URI", "https://aviraaviation.com")
TRUSTAP_WEBHOOK_SECRET: str | None = os.environ.get("TRUSTAP_WEBHOOK_SECRET") or None
TRUSTAP_WEBHOOK_USERNAME = os.environ.get("TRUSTAP_WEBHOOK_USERNAME", "trustap")

SUPABASE_URL = os.environ.get("SUPABASE_URL", "")
SUPABASE_SERVICE_KEY = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")

ALLOWED_ORIGINS = os.environ.get("ALLOWED_ORIGIN", "*").split(",")
STALE_ORDER_TIMEOUT = int(os.environ.get("STALE_ORDER_TIMEOUT", "1800"))
SYNC_INTERVAL = int(os.environ.get("SYNC_INTERVAL", "60"))
SWEEP_BATCH_SIZE = int(os.environ.get("SWEEP_BATCH_SIZE", "50"))
SWEEP_CONCURRENCY = int(os.environ.get("SWEEP_CONCURRENCY", "5"))

# Production startup guard — refuse to start with missing secrets.
if _IS_PROD:
    _missing = [
        name for name, val in [
            ("TRUSTAP_API_KEY", TRUSTAP_API_KEY),
            ("SUPABASE_URL", SUPABASE_URL),
            ("SUPABASE_SERVICE_ROLE_KEY", SUPABASE_SERVICE_KEY),
            ("TRUSTAP_WEBHOOK_SECRET", TRUSTAP_WEBHOOK_SECRET or ""),
        ] if not val
    ]
    if _missing:
        raise RuntimeError(
            f"Production mode requires these env vars: {', '.join(_missing)}"
        )
    logger.info("[startup] Production mode — TrustAp: %s", TRUSTAP_BASE_URL)
else:
    if not all([TRUSTAP_API_KEY, SUPABASE_URL, SUPABASE_SERVICE_KEY]):
        logger.warning(
            "Missing env vars — set TRUSTAP_API_KEY, SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY"
        )
    logger.info("[startup] Staging mode — TrustAp: %s", TRUSTAP_BASE_URL)

supabase: Client = create_client(SUPABASE_URL, SUPABASE_SERVICE_KEY)

# ---------------------------------------------------------------------------
# TrustAp F2F status constants
# ---------------------------------------------------------------------------

_DEPOSIT_PAID = "deposit_paid"
_HELD_STATUSES = frozenset({
    "deposit_accepted", "remainder_skipped", "buyer_handover_confirmed",
    "seller_handover_confirmed", "complaint_period_ended", "complained",
})
_COMPLETE_STATUSES = frozenset({"funds_released"})
_CANCEL_STATUSES = frozenset({
    "cancelled", "cancelled_with_deposit", "deposit_refunded", "funds_refunded",
})

# ---------------------------------------------------------------------------
# Pydantic models
# ---------------------------------------------------------------------------


class TransactionRequest(BaseModel):
    order_id: str = Field(..., min_length=1)


class CancelTransactionRequest(BaseModel):
    order_id: str = Field(..., min_length=1)


class ConfirmDeliveryRequest(BaseModel):
    order_id: str = Field(..., min_length=1)


class TransactionResponse(BaseModel):
    trustap_transaction_id: str
    payment_url: str


class PaymentStatusResponse(BaseModel):
    payment_status: str
    status: str


class WebhookPayload(BaseModel):
    # TrustAp uses both old and new field names across API versions.
    code: str | None = None
    event: str | None = None
    target_id: str | None = None
    transaction_id: str | None = None

    @property
    def event_code(self) -> str | None:
        return self.code or self.event

    @property
    def txn_id(self) -> str | None:
        return self.target_id or self.transaction_id


# ---------------------------------------------------------------------------
# Per-order asyncio locks (prevents concurrent syncs racing on the same row)
# ---------------------------------------------------------------------------

_sync_locks: dict[str, asyncio.Lock] = {}

# Background sweep liveness — read by /health.
_sweep_state: dict[str, object] = {"running": False, "last_sweep_at": None}


def _get_sync_lock(order_id: str) -> asyncio.Lock:
    if order_id not in _sync_locks:
        _sync_locks[order_id] = asyncio.Lock()
    return _sync_locks[order_id]


# ---------------------------------------------------------------------------
# Database helpers
# ---------------------------------------------------------------------------


async def _db_execute(fn):
    return await asyncio.to_thread(fn)


async def _select_order(order_id: str, columns: str = "*"):
    return await _db_execute(
        lambda: supabase.table("fuel_requests").select(columns).eq("id", order_id).maybe_single().execute()
    )


async def _update_order(order_id: str, **fields):
    await _db_execute(
        lambda: supabase.table("fuel_requests").update(fields).eq("id", order_id).execute()
    )


# ---------------------------------------------------------------------------
# Error helper
# ---------------------------------------------------------------------------


def _error(http_status: int, error: str, detail: str, code: str) -> HTTPException:
    return HTTPException(
        status_code=http_status,
        detail={"error": error, "detail": detail, "code": code},
    )


# ---------------------------------------------------------------------------
# Retry helper
# ---------------------------------------------------------------------------


async def _retry(coro, max_attempts: int = 3, backoff: tuple[float, float] = (1.0, 2.0)):
    """Retry a coroutine on transient network errors or 5xx responses."""
    last_exc = None
    for attempt in range(max_attempts):
        try:
            return await coro()
        except httpx.RequestError as exc:
            logger.warning("[retry] attempt %d/%d: %s", attempt + 1, max_attempts, exc)
            last_exc = exc
        except HTTPException:
            raise
        except Exception as exc:
            if exc.args and "500" in str(exc.args[0]):
                logger.warning("[retry] attempt %d/%d: %s", attempt + 1, max_attempts, exc)
                last_exc = exc
            else:
                raise
        if attempt < max_attempts - 1:
            await asyncio.sleep(backoff[0] * (backoff[1] ** attempt))
    if last_exc:
        raise last_exc


# ---------------------------------------------------------------------------
# TrustAp API client
# ---------------------------------------------------------------------------


class TrustApClient:
    def __init__(self, http: httpx.AsyncClient):
        self._http = http
        self._auth = (TRUSTAP_API_KEY, "")

    async def create_guest_user(self, email: str, name: str) -> str:
        parts = name.split(" ", 1)
        payload = {
            "email": email,
            "first_name": parts[0],
            "last_name": parts[1] if len(parts) > 1 else "User",
            "country_code": "gb",
            "tos_acceptance": {"unix_timestamp": int(time.time()), "ip": "127.0.0.1"},
        }
        url = f"{TRUSTAP_BASE_URL}/guest_users"
        try:
            resp = await _retry(
                lambda: self._http.post(url, json=payload, auth=self._auth, timeout=20.0)
            )
        except httpx.RequestError as exc:
            raise _error(503, "trustap_unreachable", f"Cannot reach TrustAp: {exc}", "TRUSTAP_NETWORK_ERROR")

        if resp.status_code in (200, 201):
            return resp.json()["id"]
        if resp.status_code == 409:
            raise _error(
                409, "trustap_user_conflict",
                f"Guest user already exists for '{email}' but no stored ID found. "
                "Populate trustap_buyer_id / trustap_seller_id on the row manually.",
                "TRUSTAP_USER_CONFLICT",
            )
        logger.error("[trustap] create_guest_user failed (%s): %s", email, resp.text)
        raise _error(resp.status_code, "trustap_error", f"TrustAp error: {resp.text}", "TRUSTAP_API_ERROR")

    async def get_charge(self, price_cents: int) -> dict:
        url = f"{TRUSTAP_BASE_URL}/p2p/charge"
        resp = await _retry(
            lambda: self._http.get(
                url,
                params={"price": price_cents, "currency": "gbp", "payment_method": "card"},
                auth=self._auth,
                timeout=15.0,
            )
        )
        if resp.status_code != 200:
            raise _error(
                resp.status_code, "trustap_charge_error",
                f"TrustAp charge error: {resp.text}", "TRUSTAP_CHARGE_ERROR",
            )
        return resp.json()

    async def create_transaction(
        self, seller_id: str, buyer_id: str, price_cents: int, charge_data: dict, description: str
    ) -> str:
        url = f"{TRUSTAP_BASE_URL}/p2p/me/transactions/create_with_guest_user"
        resp = await _retry(
            lambda: self._http.post(
                url,
                json={
                    "seller_id": seller_id,
                    "buyer_id": buyer_id,
                    "creator_role": "seller",
                    "currency": "gbp",
                    "description": description,
                    "deposit_price": price_cents,
                    "deposit_charge": charge_data["charge"],
                    "charge_calculator_version": charge_data["charge_calculator_version"],
                    "skip_remainder": True,
                },
                headers={"Trustap-User": seller_id},
                auth=self._auth,
                timeout=25.0,
            )
        )
        if resp.status_code not in (200, 201):
            raise _error(
                resp.status_code, "trustap_transaction_error",
                f"TrustAp transaction error: {resp.text}", "TRUSTAP_TXN_ERROR",
            )
        return str(resp.json()["id"])

    async def get_transaction(self, txn_id: str) -> dict | None:
        url = f"{TRUSTAP_BASE_URL}/p2p/transactions/{txn_id}"
        try:
            resp = await self._http.get(url, auth=self._auth, timeout=10.0)
            return resp.json() if resp.status_code == 200 else None
        except httpx.RequestError:
            logger.warning("[trustap] Network error fetching txn %s", txn_id, exc_info=True)
            return None

    async def accept_deposit(self, txn_id: str, seller_id: str) -> bool:
        url = f"{TRUSTAP_BASE_URL}/p2p/transactions/{txn_id}/accept_deposit_with_guest_seller"
        try:
            resp = await _retry(
                lambda: self._http.post(
                    url, json={}, headers={"Trustap-User": seller_id}, auth=self._auth, timeout=10.0,
                )
            )
            if resp.status_code not in (200, 201, 204):
                logger.error("[trustap] accept_deposit failed txn=%s: %s", txn_id, resp.text)
                return False
            return True
        except httpx.RequestError:
            logger.error("[trustap] accept_deposit network error txn=%s", txn_id, exc_info=True)
            return False

    async def cancel_transaction(self, txn_id: str, seller_id: str) -> bool:
        url = f"{TRUSTAP_BASE_URL}/p2p/transactions/{txn_id}/cancel"
        try:
            resp = await self._http.post(
                url, json={}, headers={"Trustap-User": seller_id}, auth=self._auth, timeout=10.0,
            )
            if resp.status_code not in (200, 204):
                logger.warning("[trustap] cancel txn=%s returned %s: %s", txn_id, resp.status_code, resp.text)
                return False
            return True
        except httpx.RequestError:
            logger.error("[trustap] cancel txn=%s network error", txn_id, exc_info=True)
            return False

    async def confirm_handover(self, txn_id: str, user_id: str) -> bool:
        url = f"{TRUSTAP_BASE_URL}/p2p/transactions/{txn_id}/confirm_handover_with_guest_user"
        try:
            resp = await self._http.post(
                url, json={}, headers={"Trustap-User": user_id}, auth=self._auth, timeout=10.0,
            )
            return resp.status_code in (200, 201, 204)
        except httpx.RequestError:
            logger.error("[trustap] confirm_handover error txn=%s user=%s", txn_id, user_id, exc_info=True)
            return False


# ---------------------------------------------------------------------------
# Order state machine
# ---------------------------------------------------------------------------


def _payment_url(txn_id: str) -> str:
    redirect = urllib.parse.quote(TRUSTAP_REDIRECT_URI, safe="")
    return f"{TRUSTAP_ACTIONS_URL}/f2f/transactions/{txn_id}/pay_deposit?redirect_uri={redirect}"


def _order_age_seconds(created_at_str: str) -> float:
    dt = datetime.fromisoformat(created_at_str.replace("Z", "+00:00"))
    return (datetime.now(timezone.utc) - dt).total_seconds()


async def sync_order(http: httpx.AsyncClient, order_id: str) -> str:
    """Thread-safe sync of a single order against TrustAp."""
    async with _get_sync_lock(order_id):
        return await _sync_order_inner(http, order_id)


async def _sync_order_inner(http: httpx.AsyncClient, order_id: str) -> str:
    resp = await _select_order(
        order_id,
        "payment_status, status, trustap_transaction_id, trustap_seller_id, created_at",
    )
    if not resp.data:
        return "not_found"

    order = resp.data
    current_pay: str = order["payment_status"]
    txn_id: str = str(order.get("trustap_transaction_id") or "")
    seller_id: str = str(order.get("trustap_seller_id") or "")
    created_at: str | None = order.get("created_at")

    if current_pay in ("released", "held_escrow"):
        return current_pay
    if not txn_id:
        return current_pay

    client = TrustApClient(http)
    txn = await client.get_transaction(txn_id)
    if not txn:
        return current_pay

    txn_status: str = txn.get("status", "")
    logger.info("[sync] order=%s txn=%s trustap=%s local_pay=%s", order_id, txn_id, txn_status, current_pay)

    # Guard: never regress from 'releasing' back to 'held_escrow'.
    if current_pay == "releasing":
        if txn_status in _COMPLETE_STATUSES:
            await _update_order(order_id, payment_status="released")
            logger.info("[sync] order=%s releasing→released", order_id)
            return "released"
        return "releasing"

    if txn_status == _DEPOSIT_PAID:
        if not seller_id or not await client.accept_deposit(txn_id, seller_id):
            # Leave as payment_pending+processing so sweep retries accept_deposit.
            logger.warning("[sync] accept_deposit failed for order %s — will retry via sweep", order_id)
            return current_pay
        await _update_order(order_id, status="supplier_notified", payment_status="held_escrow")
        return "held_escrow"

    if txn_status in _HELD_STATUSES:
        await _update_order(order_id, status="supplier_notified", payment_status="held_escrow")
        return "held_escrow"

    if txn_status in _COMPLETE_STATUSES:
        await _update_order(
            order_id, status="completed", payment_status="released",
            completed_at=datetime.now(timezone.utc).isoformat(),
        )
        return "released"

    if txn_status in _CANCEL_STATUSES:
        await _update_order(order_id, status="cancelled", payment_status="failed")
        return "failed"

    if created_at and _order_age_seconds(created_at) > STALE_ORDER_TIMEOUT:
        if txn_status in {"pending", "processing", "offer_made", "joined"}:
            logger.info("[sync] Cancelling stale order %s", order_id)
            if not await client.cancel_transaction(txn_id, seller_id):
                logger.warning("[sync] TrustAp cancel failed for %s — deferring", order_id)
                return current_pay
            await _update_order(order_id, status="cancelled", payment_status="failed")
            return "failed"

    return current_pay


# ---------------------------------------------------------------------------
# Background sweep — recovers orders that missed a TrustAp webhook
# ---------------------------------------------------------------------------


async def _background_sync_loop(app: FastAPI) -> None:
    logger.info(
        "[sweep] Started (interval=%ds batch=%d concurrency=%d)",
        SYNC_INTERVAL, SWEEP_BATCH_SIZE, SWEEP_CONCURRENCY,
    )
    _sweep_state["running"] = True
    sweep_count = 0
    semaphore = asyncio.Semaphore(SWEEP_CONCURRENCY)

    while True:
        try:
            await asyncio.sleep(SYNC_INTERVAL)
            sweep_count += 1

            try:
                rows = await _db_execute(
                    lambda: supabase.table("fuel_requests")
                    .select("id")
                    .in_("status", ["payment_pending", "completed"])
                    .in_("payment_status", ["processing", "releasing"])
                    .not_.is_("trustap_transaction_id", "null")
                    .limit(SWEEP_BATCH_SIZE)
                    .execute()
                )
            except Exception:
                logger.error(
                    "[sweep] #%d DB connection error — skipping, retrying in %ds",
                    sweep_count, SYNC_INTERVAL, exc_info=True,
                )
                continue

            _sweep_state["last_sweep_at"] = datetime.now(timezone.utc).isoformat()

            if not rows.data:
                if sweep_count % 10 == 0:
                    logger.info("[sweep] #%d idle", sweep_count)
                continue

            logger.info("[sweep] #%d syncing %d order(s)", sweep_count, len(rows.data))

            async def _sync_one(order_id: str) -> None:
                async with semaphore:
                    try:
                        await sync_order(app.state.http_client, order_id)
                    except Exception:
                        logger.error("[sweep] Error syncing order %s", order_id, exc_info=True)

            await asyncio.gather(*(_sync_one(row["id"]) for row in rows.data))

        except asyncio.CancelledError:
            _sweep_state["running"] = False
            logger.info("[sweep] Shutting down")
            raise
        except Exception:
            logger.error("[sweep] Unhandled error", exc_info=True)


# ---------------------------------------------------------------------------
# App lifespan
# ---------------------------------------------------------------------------


@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.http_client = httpx.AsyncClient(
        timeout=httpx.Timeout(30.0, connect=10.0),
        limits=httpx.Limits(max_connections=20, max_keepalive_connections=10),
    )
    sync_task = asyncio.create_task(_background_sync_loop(app), name="background-sync")
    logger.info("[startup] Avira Payment Server v2 ready")
    try:
        yield
    finally:
        sync_task.cancel()
        try:
            await sync_task
        except asyncio.CancelledError:
            pass
        await app.state.http_client.aclose()
        logger.info("[shutdown] Clean shutdown complete")


# ---------------------------------------------------------------------------
# App factory
# ---------------------------------------------------------------------------

limiter = Limiter(key_func=get_remote_address)

app = FastAPI(title="Avira Payment Server", version="2.0.0", lifespan=lifespan)
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)
app.add_middleware(CORSMiddleware, allow_origins=ALLOWED_ORIGINS, allow_methods=["*"], allow_headers=["*"])


@app.exception_handler(Exception)
async def _global_exc_handler(request: Request, exc: Exception) -> JSONResponse:
    logger.exception("Unhandled exception on %s %s", request.method, request.url.path)
    return JSONResponse(
        status_code=500,
        content={"error": "internal_server_error", "detail": "An unexpected error occurred.", "code": "INTERNAL_ERROR"},
    )


@app.exception_handler(HTTPException)
async def _http_exc_handler(request: Request, exc: HTTPException) -> JSONResponse:
    if isinstance(exc.detail, dict):
        return JSONResponse(status_code=exc.status_code, content=exc.detail)
    return JSONResponse(
        status_code=exc.status_code,
        content={"error": "request_error", "detail": exc.detail, "code": "HTTP_ERROR"},
    )


# ---------------------------------------------------------------------------
# Webhook helpers
# ---------------------------------------------------------------------------


def _verify_webhook_auth(request: Request) -> None:
    if not TRUSTAP_WEBHOOK_SECRET:
        return
    auth_header = request.headers.get("Authorization", "")
    expected = "Basic " + base64.b64encode(
        f"{TRUSTAP_WEBHOOK_USERNAME}:{TRUSTAP_WEBHOOK_SECRET}".encode()
    ).decode()
    if not hmac.compare_digest(auth_header, expected):
        logger.warning("[webhook] Rejected — invalid Authorization header")
        raise _error(401, "unauthorized", "Unauthorized", "WEBHOOK_AUTH_FAILED")


async def _get_webhook_order(txn_id: str) -> dict | None:
    """Single DB call: returns {id, payment_status, status} or None."""
    result = await _db_execute(
        lambda: supabase.table("fuel_requests")
        .select("id, payment_status, status")
        .eq("trustap_transaction_id", txn_id)
        .maybe_single()
        .execute()
    )
    return result.data


def _is_already_processed(order: dict, event_code: str) -> bool:
    """Pure idempotency check against DB state — no extra round-trip."""
    ps = order.get("payment_status", "")
    ev = event_code.removeprefix("p2p_tx.")
    return (
        (ev == _DEPOSIT_PAID and ps == "held_escrow")
        or (ev in _HELD_STATUSES and ps == "held_escrow")
        or (ev in _COMPLETE_STATUSES and ps == "released")
        or (ev in _CANCEL_STATUSES and ps in ("failed", "refunded"))
    )


# ---------------------------------------------------------------------------
# Endpoints
# ---------------------------------------------------------------------------


@app.get("/")
def read_root():
    return {"status": "Avira Payment Server Running", "version": "2.0.0"}


@app.get("/health")
async def health_check(request: Request):
    """Liveness + readiness probe — checks Supabase, TrustAp, and sweep state."""
    supabase_ok = False
    trustap_ok = False

    try:
        await _db_execute(lambda: supabase.table("fuel_requests").select("id").limit(1).execute())
        supabase_ok = True
    except Exception:
        logger.warning("[health] Supabase check failed", exc_info=True)

    try:
        resp = await request.app.state.http_client.get(
            f"{TRUSTAP_BASE_URL}/p2p/charge",
            params={"price": 100, "currency": "gbp", "payment_method": "card"},
            auth=(TRUSTAP_API_KEY, ""),
            timeout=5.0,
        )
        trustap_ok = resp.status_code in (200, 400, 401, 422)
    except Exception:
        logger.warning("[health] TrustAp check failed", exc_info=True)

    payload = {
        "status": "ok" if (supabase_ok and trustap_ok) else "degraded",
        "version": "2.0.0",
        "env": _ENV,
        "supabase": "ok" if supabase_ok else "error",
        "trustap": "ok" if trustap_ok else "error",
        "background_sweep": "running" if _sweep_state["running"] else "stopped",
        "last_sweep_at": _sweep_state.get("last_sweep_at"),
    }
    if not (supabase_ok and trustap_ok):
        return JSONResponse(status_code=503, content=payload)
    return payload


@app.post("/api/trustap/create-transaction", response_model=TransactionResponse)
@limiter.limit("10/minute")
async def create_transaction(request: Request, req: TransactionRequest):
    """
    Creates a TrustAp F2F escrow transaction.
    Idempotent: returns cached URL if a transaction already exists for the order.
    """
    request_id = str(uuid.uuid4())
    logger.info("[create-txn] request_id=%s order_id=%s", request_id, req.order_id)

    async with _get_sync_lock(req.order_id):
        try:
            resp = await _db_execute(
                lambda: supabase.table("v_pilot_orders").select("*").eq("id", req.order_id).maybe_single().execute()
            )
            order = resp.data
            if not order:
                raise _error(404, "not_found", "Order not found", "ORDER_NOT_FOUND")

            existing_tid = order.get("trustap_transaction_id")
            if existing_tid:
                logger.info("[create-txn] request_id=%s returning cached txn=%s", request_id, existing_tid)
                return TransactionResponse(
                    trustap_transaction_id=existing_tid,
                    payment_url=_payment_url(existing_tid),
                )

            pilot_email = order.get("pilot_email")
            supplier_email = order.get("supplier_email")
            if not pilot_email or not supplier_email:
                raise _error(400, "missing_emails", "Order is missing pilot or supplier email", "ORDER_MISSING_EMAILS")

            client = TrustApClient(request.app.state.http_client)
            buyer_id = order.get("trustap_buyer_id") or await client.create_guest_user(
                pilot_email, order.get("pilot_name", "Pilot")
            )
            seller_id = order.get("trustap_seller_id") or await client.create_guest_user(
                supplier_email, order.get("supplier_name", "Supplier")
            )

            price_cents = round(float(order["total_gbp"]) * 100)
            charge_data = await client.get_charge(price_cents)
            txn_id = await client.create_transaction(
                seller_id=seller_id,
                buyer_id=buyer_id,
                price_cents=price_cents,
                charge_data=charge_data,
                description=f"Fuel Request {order['reference_code']}",
            )

            await _update_order(
                req.order_id,
                trustap_transaction_id=txn_id,
                trustap_buyer_id=buyer_id,
                trustap_seller_id=seller_id,
                status="payment_pending",
                payment_status="processing",
            )

            logger.info("[create-txn] request_id=%s created txn=%s order=%s", request_id, txn_id, req.order_id)
            return TransactionResponse(trustap_transaction_id=txn_id, payment_url=_payment_url(txn_id))

        except HTTPException:
            raise
        except Exception:
            logger.error("[create-txn] request_id=%s unhandled error", request_id, exc_info=True)
            raise _error(500, "internal_error", "Internal server error", "INTERNAL_ERROR")


@app.post("/api/trustap/webhook")
@limiter.limit("60/minute")
async def trustap_webhook(request: Request, payload: WebhookPayload):
    """
    Receives TrustAp lifecycle events and syncs order status.
    Always responds 200 — TrustAp expects a fast ACK.
    """
    _verify_webhook_auth(request)

    event = payload.event_code
    tid = payload.txn_id

    if not event or not tid:
        return {"status": "ignored", "reason": "missing_fields"}

    if event in ("p2p_tx.joined", "p2p_tx.created"):
        return {"status": "acknowledged"}

    logger.info("[webhook] event=%s txn=%s", event, tid)

    order = await _get_webhook_order(str(tid))
    if not order:
        # TrustAp can fire before our DB write completes — wait and retry once.
        logger.info("[webhook] txn=%s not in DB yet — retrying in 3s", tid)
        await asyncio.sleep(3)
        order = await _get_webhook_order(str(tid))

    if not order:
        logger.warning("[webhook] txn=%s not found after retry — dropping event=%s", tid, event)
        return {"status": "ok"}

    if _is_already_processed(order, event):
        logger.info("[webhook] event=%s txn=%s already processed — skipping", event, tid)
        return {"status": "ok", "reason": "already_processed"}

    try:
        await sync_order(request.app.state.http_client, order["id"])
    except Exception:
        logger.error("[webhook] sync error for order %s", order["id"], exc_info=True)

    return {"status": "ok"}


@app.get("/api/trustap/payment-status/{order_id}", response_model=PaymentStatusResponse)
async def get_payment_status(order_id: str):
    """Returns current DB payment and order status for client-side polling."""
    try:
        resp = await _select_order(order_id, "payment_status, status")
        if not resp.data:
            raise _error(404, "not_found", "Order not found", "ORDER_NOT_FOUND")
        return PaymentStatusResponse(payment_status=resp.data["payment_status"], status=resp.data["status"])
    except HTTPException:
        raise
    except Exception:
        logger.error("[payment-status] Error for order %s", order_id, exc_info=True)
        raise _error(500, "internal_error", "Internal server error", "INTERNAL_ERROR")


@app.post("/api/trustap/cancel-transaction")
async def cancel_transaction(req: CancelTransactionRequest, request: Request):
    """
    Cancels a payment_pending order and its TrustAp transaction.
    Idempotent on already-cancelled orders.
    Refuses to cancel orders in held_escrow or released.
    """
    logger.info("[cancel-txn] order_id=%s", req.order_id)
    try:
        resp = await _select_order(req.order_id, "payment_status, status, trustap_transaction_id, trustap_seller_id")
        if not resp.data:
            raise _error(404, "not_found", "Order not found", "ORDER_NOT_FOUND")

        order = resp.data
        current_pay: str = order["payment_status"]

        if current_pay in ("released", "held_escrow"):
            raise _error(
                409, "cancel_not_allowed",
                f"Cannot cancel order with payment status '{current_pay}'", "ORDER_CANCEL_FORBIDDEN",
            )
        if current_pay == "failed":
            return {"status": "already_cancelled"}

        txn_id: str = str(order.get("trustap_transaction_id") or "")
        seller_id: str = str(order.get("trustap_seller_id") or "")

        if not txn_id or not seller_id:
            logger.warning("[cancel-txn] No TrustAp transaction for order %s — cancelling locally", req.order_id)
            await _update_order(req.order_id, status="cancelled", payment_status="failed")
            return {"status": "cancelled", "note": "No TrustAp transaction to cancel"}

        client = TrustApClient(request.app.state.http_client)
        if not await client.cancel_transaction(txn_id, seller_id):
            logger.warning("[cancel-txn] TrustAp cancel failed for %s — proceeding with local cancel", req.order_id)

        await _update_order(req.order_id, status="cancelled", payment_status="failed")
        logger.info("[cancel-txn] Order %s cancelled", req.order_id)
        return {"status": "cancelled"}

    except HTTPException:
        raise
    except Exception:
        logger.error("[cancel-txn] Error for order %s", req.order_id, exc_info=True)
        raise _error(500, "internal_error", "Internal server error", "INTERNAL_ERROR")


@app.post("/api/trustap/confirm-delivery")
async def confirm_delivery(req: ConfirmDeliveryRequest, request: Request):
    """
    Pilot confirms fuel received — triggers the TrustAp escrow release cycle.
    The releasing→released transition is finalised by the funds_released webhook
    (or recovered by the background sweep if the webhook is missed).
    """
    logger.info("[confirm-delivery] order_id=%s", req.order_id)
    async with _get_sync_lock(req.order_id):
        try:
            resp = await _select_order(req.order_id)
            order = resp.data
            if not order:
                raise _error(404, "not_found", "Order not found", "ORDER_NOT_FOUND")

            payment_status: str = order["payment_status"]
            order_status: str = order["status"]

            if payment_status in ("releasing", "released"):
                return {"status": "already_confirmed", "payment_status": payment_status}
            if payment_status != "held_escrow":
                raise _error(
                    409, "invalid_payment_status",
                    f"Order must be in 'held_escrow' to confirm delivery (current: '{payment_status}')",
                    "ORDER_INVALID_STATUS",
                )
            if order_status not in ("accepted", "in_progress"):
                raise _error(
                    409, "invalid_status",
                    f"Cannot confirm delivery for order in status '{order_status}'",
                    "ORDER_INVALID_STATUS",
                )

            txn_id: str = order.get("trustap_transaction_id") or ""
            seller_id: str = order.get("trustap_seller_id") or ""
            buyer_id: str = order.get("trustap_buyer_id") or ""
            if not all([txn_id, seller_id, buyer_id]):
                raise _error(
                    409, "missing_trustap_ids",
                    "Order is missing TrustAp transaction or user IDs",
                    "ORDER_MISSING_TRUSTAP_IDS",
                )
            client = TrustApClient(request.app.state.http_client)

            for uid in [seller_id, buyer_id]:
                if not await client.confirm_handover(txn_id, uid):
                    logger.error("[confirm-delivery] Handover failed for user %s txn %s", uid, txn_id)
                    raise _error(
                        502, "trustap_handover_error",
                        f"TrustAp handover error for user {uid}", "TRUSTAP_HANDOVER_FAILED",
                    )

            now = datetime.now(timezone.utc).isoformat()
            await _update_order(
                req.order_id,
                status="completed",
                payment_status="releasing",
                completed_at=now,
                pilot_confirmed_at=now,
            )

            logger.info("[confirm-delivery] Order %s confirmed — awaiting funds_released webhook", req.order_id)
            return {"status": "success", "message": "Delivery confirmed. Funds will be released shortly."}

        except HTTPException:
            raise
        except Exception:
            logger.error("[confirm-delivery] Error for order %s", req.order_id, exc_info=True)
            raise _error(500, "internal_error", "Internal server error", "INTERNAL_ERROR")


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=int(os.environ.get("PORT", "3000")))
