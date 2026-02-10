from fastapi import APIRouter, Depends, Query
from fastapi.responses import JSONResponse

from app.dependencies import get_cache_service, get_tdx_client
from app.models.error import ERROR_MESSAGES, ErrorCode, ErrorResponse
from app.models.route import RouteResponse
from app.services.cache import STATIC_TTL, CacheService
from app.services.tdx_client import TDXClient

router = APIRouter(prefix="/routes", tags=["routes"])

VALID_CITIES = {"Taipei", "NewTaipei", "Taoyuan", "InterCity"}


@router.get("/{city}", response_model=list[RouteResponse])
async def get_routes(
    city: str,
    keyword: str | None = Query(default=None),
    limit: int = Query(default=30, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    tdx_client: TDXClient = Depends(get_tdx_client),
    cache_service: CacheService = Depends(get_cache_service),
):
    if city not in VALID_CITIES:
        body = ErrorResponse(
            error_code=ErrorCode.INVALID_REQUEST,
            message=ERROR_MESSAGES[ErrorCode.INVALID_REQUEST],
        )
        return JSONResponse(status_code=400, content=body.model_dump(exclude_none=True))

    cache_key = f"tdx:routes:{city}"
    tdx_routes = await cache_service.get_or_fetch(
        cache_key,
        lambda: tdx_client.get_routes(city),
        ttl=STATIC_TTL,
    )

    # Convert from TDX format if needed (cache stores raw dicts after first serialization)
    from pydantic import TypeAdapter

    from app.models.tdx import TDXRoute

    if tdx_routes and isinstance(tdx_routes[0], dict):
        adapter = TypeAdapter(list[TDXRoute])
        tdx_routes = adapter.validate_python(tdx_routes)

    routes = [RouteResponse.from_tdx(r) for r in tdx_routes]

    if keyword:
        routes = [r for r in routes if keyword in r.route_name or keyword in r.route_number]

    total = len(routes)
    paginated = routes[offset : offset + limit]

    return JSONResponse(
        content=[r.model_dump() for r in paginated],
        headers={
            "Cache-Control": "max-age=3600",
            "X-Total-Count": str(total),
        },
    )
