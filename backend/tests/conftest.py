from unittest.mock import AsyncMock, MagicMock

import pytest
from httpx import ASGITransport, AsyncClient

from app.dependencies import get_cache_service, get_redis, get_tdx_client
from app.main import app
from app.models.tdx import (
    NameType,
    StopPosition,
    TDXEstimatedArrival,
    TDXRoute,
    TDXStop,
    TDXStopOfRoute,
)
from app.services.cache import CacheService


@pytest.fixture
def mock_tdx_client():
    client = AsyncMock()
    client.get_routes = AsyncMock(return_value=[
        TDXRoute(
            route_uid="TPE10684",
            route_id="10684",
            route_name=NameType(zh_tw="307", en="307"),
            departure_stop_name_zh="撫遠街",
            destination_stop_name_zh="板橋",
            city="Taipei",
        ),
        TDXRoute(
            route_uid="TPE10685",
            route_id="10685",
            route_name=NameType(zh_tw="307區", en="307Express"),
            departure_stop_name_zh="撫遠街",
            destination_stop_name_zh="板橋",
            city="Taipei",
        ),
    ])
    client.get_stops = AsyncMock(return_value=[
        TDXStopOfRoute(
            route_uid="TPE10684",
            direction=0,
            stops=[
                TDXStop(
                    stop_uid="TPE15001",
                    stop_id="15001",
                    stop_name=NameType(zh_tw="捷運市政府站"),
                    stop_sequence=1,
                    stop_position=StopPosition(position_lon=121.567904, position_lat=25.040857),
                ),
                TDXStop(
                    stop_uid="TPE15002",
                    stop_id="15002",
                    stop_name=NameType(zh_tw="信義光復路口"),
                    stop_sequence=2,
                    stop_position=StopPosition(position_lon=121.568, position_lat=25.041),
                ),
            ],
        ),
        TDXStopOfRoute(
            route_uid="TPE10684",
            direction=1,
            stops=[
                TDXStop(
                    stop_uid="TPE15003",
                    stop_id="15003",
                    stop_name=NameType(zh_tw="板橋站"),
                    stop_sequence=1,
                    stop_position=StopPosition(position_lon=121.460, position_lat=25.014),
                ),
            ],
        ),
    ])
    client.get_arrivals = AsyncMock(return_value=[
        TDXEstimatedArrival(
            stop_uid="TPE15001",
            stop_id="15001",
            route_uid="TPE10684",
            direction=0,
            estimate_time=180,
            stop_status=0,
            current_stop="信義光復路口",
            plate_numb="123-AB",
            stop_sequence=5,
            update_time="2025-02-08T10:02:05+08:00",
        ),
    ])
    return client


@pytest.fixture
def mock_redis():
    redis = AsyncMock()
    redis.get.return_value = None
    redis.set.return_value = True
    redis.ping.return_value = True
    return redis


@pytest.fixture
def mock_cache_service(mock_redis):
    cache = CacheService(redis=mock_redis)
    return cache


@pytest.fixture
async def client(mock_tdx_client, mock_redis, mock_cache_service):
    app.dependency_overrides[get_tdx_client] = lambda: mock_tdx_client
    app.dependency_overrides[get_redis] = lambda: mock_redis
    app.dependency_overrides[get_cache_service] = lambda: mock_cache_service

    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as ac:
        yield ac

    app.dependency_overrides.clear()
