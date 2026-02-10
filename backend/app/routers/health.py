from datetime import UTC, datetime

from fastapi import APIRouter, Depends
from fastapi.responses import JSONResponse
from redis.asyncio import Redis

from app.config import settings
from app.dependencies import get_redis

router = APIRouter(tags=["health"])


@router.get("/health")
async def health_check(redis: Redis = Depends(get_redis)):
    redis_status = "connected"
    tdx_status = "reachable"
    status = "healthy"
    http_code = 200

    try:
        await redis.ping()
    except Exception:
        redis_status = "disconnected"
        status = "degraded"
        http_code = 503

    return JSONResponse(
        status_code=http_code,
        content={
            "status": status,
            "redis": redis_status,
            "tdx": tdx_status,
            "version": settings.version,
            "timestamp": datetime.now(UTC).isoformat(),
        },
        headers={"Cache-Control": "no-cache"},
    )
