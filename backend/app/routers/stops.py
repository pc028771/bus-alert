from fastapi import APIRouter, Depends
from fastapi.responses import JSONResponse

from app.dependencies import get_cache_service, get_tdx_client
from app.models.error import ERROR_MESSAGES, ErrorCode, ErrorResponse
from app.models.stop import StopOfRouteResponse
from app.services.cache import STATIC_TTL, CacheService
from app.services.tdx_client import TDXClient

router = APIRouter(prefix="/routes", tags=["stops"])


@router.get("/{city}/{route_name}/stops", response_model=list[StopOfRouteResponse])
async def get_stops(
    city: str,
    route_name: str,
    tdx_client: TDXClient = Depends(get_tdx_client),
    cache_service: CacheService = Depends(get_cache_service),
):
    cache_key = f"tdx:stops:{city}:{route_name}"
    tdx_stops = await cache_service.get_or_fetch(
        cache_key,
        lambda: tdx_client.get_stops(city, route_name),
        ttl=STATIC_TTL,
    )

    from pydantic import TypeAdapter

    from app.models.tdx import TDXStopOfRoute

    if tdx_stops and isinstance(tdx_stops[0], dict):
        adapter = TypeAdapter(list[TDXStopOfRoute])
        tdx_stops = adapter.validate_python(tdx_stops)

    if not tdx_stops:
        body = ErrorResponse(
            error_code=ErrorCode.ROUTE_NOT_FOUND,
            message=ERROR_MESSAGES[ErrorCode.ROUTE_NOT_FOUND],
        )
        return JSONResponse(status_code=404, content=body.model_dump(exclude_none=True))

    results = [StopOfRouteResponse.from_tdx(s) for s in tdx_stops]

    return JSONResponse(
        content=[r.model_dump() for r in results],
        headers={"Cache-Control": "max-age=3600"},
    )
