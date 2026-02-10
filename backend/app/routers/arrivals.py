from fastapi import APIRouter, Depends, Query
from fastapi.responses import JSONResponse

from app.dependencies import get_cache_service, get_tdx_client
from app.models.arrival import ArrivalResponse
from app.models.error import ERROR_MESSAGES, ErrorCode, ErrorResponse
from app.services.cache import DYNAMIC_TTL, CacheService
from app.services.tdx_client import TDXClient

router = APIRouter(prefix="/arrivals", tags=["arrivals"])


@router.get("/{city}/{route_name}", response_model=list[ArrivalResponse])
async def get_arrivals(
    city: str,
    route_name: str,
    stop_id: str | None = Query(default=None),
    direction: int | None = Query(default=None),
    tdx_client: TDXClient = Depends(get_tdx_client),
    cache_service: CacheService = Depends(get_cache_service),
):
    cache_key = f"tdx:eta:{city}:{route_name}"
    tdx_arrivals = await cache_service.get_or_fetch(
        cache_key,
        lambda: tdx_client.get_arrivals(city, route_name),
        ttl=DYNAMIC_TTL,
    )

    from pydantic import TypeAdapter

    from app.models.tdx import TDXEstimatedArrival

    if tdx_arrivals and isinstance(tdx_arrivals[0], dict):
        adapter = TypeAdapter(list[TDXEstimatedArrival])
        tdx_arrivals = adapter.validate_python(tdx_arrivals)

    if not tdx_arrivals:
        body = ErrorResponse(
            error_code=ErrorCode.ROUTE_NOT_FOUND,
            message=ERROR_MESSAGES[ErrorCode.ROUTE_NOT_FOUND],
        )
        return JSONResponse(status_code=404, content=body.model_dump(exclude_none=True))

    results = [ArrivalResponse.from_tdx(a) for a in tdx_arrivals]

    if stop_id:
        results = [r for r in results if r.stop_id == stop_id]
    if direction is not None:
        results = [r for r in results if r.direction == direction]

    return JSONResponse(
        content=[r.model_dump() for r in results],
        headers={"Cache-Control": "max-age=15, must-revalidate"},
    )
