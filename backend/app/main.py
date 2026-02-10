from contextlib import asynccontextmanager

import httpx
import redis.asyncio as aioredis
import structlog
from fastapi import APIRouter, FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from app.config import settings
from app.middleware.attest import router as attest_router
from app.models.error import ERROR_MESSAGES, ErrorCode, ErrorResponse
from app.routers import arrivals, health, routes, stops
from app.services.tdx_auth import TDXTokenManager
from app.services.tdx_client import TDXClient, TDXError

LOG_LEVELS = {"debug": 10, "info": 20, "warning": 30, "error": 40, "critical": 50}

structlog.configure(
    processors=[
        structlog.contextvars.merge_contextvars,
        structlog.processors.add_log_level,
        structlog.processors.TimeStamper(fmt="iso"),
        structlog.processors.JSONRenderer(),
    ],
    wrapper_class=structlog.make_filtering_bound_logger(
        LOG_LEVELS.get(settings.log_level.lower(), 20)
    ),
)

logger = structlog.get_logger()


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup
    app.state.http_client = httpx.AsyncClient(
        timeout=httpx.Timeout(connect=5.0, read=10.0, write=5.0, pool=5.0),
        limits=httpx.Limits(max_connections=100, max_keepalive_connections=20),
    )
    app.state.token_manager = TDXTokenManager(
        client_id=settings.tdx_client_id,
        client_secret=settings.tdx_client_secret,
    )
    app.state.redis = aioredis.from_url(settings.redis_url, decode_responses=True)
    app.state.tdx_client = TDXClient(
        token_manager=app.state.token_manager,
        http_client=app.state.http_client,
    )
    logger.info("application_startup", version=settings.version)
    yield
    # Shutdown
    await app.state.http_client.aclose()
    await app.state.redis.aclose()
    logger.info("application_shutdown")


app = FastAPI(
    title="BusAlert API",
    version=settings.version,
    lifespan=lifespan,
)

# Register routers with /api/v1 prefix
api_v1 = APIRouter(prefix="/api/v1")
api_v1.include_router(routes.router)
api_v1.include_router(stops.router)
api_v1.include_router(arrivals.router)
api_v1.include_router(health.router)
api_v1.include_router(attest_router)
app.include_router(api_v1)


@app.exception_handler(RequestValidationError)
async def validation_exception_handler(request: Request, exc: RequestValidationError):
    detail = str(exc) if settings.debug else None
    body = ErrorResponse(
        error_code=ErrorCode.INVALID_REQUEST,
        message=ERROR_MESSAGES[ErrorCode.INVALID_REQUEST],
        detail=detail,
    )
    return JSONResponse(status_code=400, content=body.model_dump(exclude_none=True))


@app.exception_handler(TDXError)
async def tdx_exception_handler(request: Request, exc: TDXError):
    detail = str(exc) if settings.debug else None
    body = ErrorResponse(
        error_code=ErrorCode.TDX_UNAVAILABLE,
        message=ERROR_MESSAGES[ErrorCode.TDX_UNAVAILABLE],
        detail=detail,
    )
    return JSONResponse(status_code=502, content=body.model_dump(exclude_none=True))


@app.exception_handler(Exception)
async def general_exception_handler(request: Request, exc: Exception):
    logger.error("unhandled_exception", error=str(exc), path=request.url.path)
    detail = str(exc) if settings.debug else None
    body = ErrorResponse(
        error_code=ErrorCode.SERVER_ERROR,
        message=ERROR_MESSAGES[ErrorCode.SERVER_ERROR],
        detail=detail,
    )
    return JSONResponse(status_code=500, content=body.model_dump(exclude_none=True))
