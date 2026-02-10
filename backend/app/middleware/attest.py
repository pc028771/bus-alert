import secrets

import structlog
from fastapi import APIRouter, Depends, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel
from redis.asyncio import Redis

from app.config import settings
from app.dependencies import get_redis
from app.models.error import ERROR_MESSAGES, ErrorCode, ErrorResponse

logger = structlog.get_logger()

router = APIRouter(prefix="/attest", tags=["attest"])


class AttestRegistrationRequest(BaseModel):
    device_id: str
    attestation_object: str
    challenge: str


class AttestRegistrationResponse(BaseModel):
    registered: bool
    device_id: str


class ChallengeResponse(BaseModel):
    challenge: str


@router.get("/challenge", response_model=ChallengeResponse)
async def get_challenge(
    device_id: str,
    redis: Redis = Depends(get_redis),
):
    challenge = secrets.token_urlsafe(32)
    await redis.set(f"attest:challenge:{device_id}", challenge, ex=300)
    return ChallengeResponse(challenge=challenge)


@router.post("/register", response_model=AttestRegistrationResponse)
async def register_device(
    request: AttestRegistrationRequest,
    redis: Redis = Depends(get_redis),
):
    if settings.attest_bypass:
        await redis.set(f"attest:device:{request.device_id}", "bypass", ex=86400 * 30)
        return AttestRegistrationResponse(registered=True, device_id=request.device_id)

    # Production: verify CBOR attestation object, cert chain, nonce
    # For now, store the registration
    stored_challenge = await redis.get(f"attest:challenge:{request.device_id}")
    if stored_challenge is None or stored_challenge != request.challenge:
        body = ErrorResponse(
            error_code=ErrorCode.ATTEST_INVALID,
            message=ERROR_MESSAGES[ErrorCode.ATTEST_INVALID],
        )
        return JSONResponse(status_code=403, content=body.model_dump(exclude_none=True))

    await redis.set(f"attest:device:{request.device_id}", "registered", ex=86400 * 30)
    await redis.set(f"attest:counter:{request.device_id}", "0")
    await redis.delete(f"attest:challenge:{request.device_id}")

    return AttestRegistrationResponse(registered=True, device_id=request.device_id)


async def verify_attest_assertion(request: Request, redis: Redis) -> bool:
    """Verify App Attest assertion headers on a request."""
    if settings.attest_bypass:
        return True

    device_id = request.headers.get("X-Device-ID")
    assertion = request.headers.get("X-Attest-Assertion")
    challenge = request.headers.get("X-Attest-Challenge")

    if not all([device_id, assertion, challenge]):
        return False

    # Check device is registered
    # In production: also verify ECDSA signature, check counter increment
    device_status = await redis.get(f"attest:device:{device_id}")
    return device_status is not None
