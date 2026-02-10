from unittest.mock import AsyncMock, MagicMock, patch

import httpx
import pytest

from app.services.tdx_client import TDXClient


@pytest.fixture
def mock_token_manager():
    manager = AsyncMock()
    manager.get_token = AsyncMock(return_value="test_token")
    manager.invalidate = MagicMock()
    return manager


@pytest.fixture
def mock_http_client():
    return AsyncMock(spec=httpx.AsyncClient)


@pytest.fixture
def tdx_client(mock_token_manager, mock_http_client):
    client = TDXClient(token_manager=mock_token_manager, http_client=mock_http_client)
    # Disable retry wait for tests
    client._request_with_retry.retry.wait = lambda *a, **k: 0  # type: ignore[attr-defined]
    return client


def make_response(data, status_code=200):
    response = MagicMock(spec=httpx.Response)
    response.status_code = status_code
    response.json.return_value = data
    response.raise_for_status = MagicMock()
    if status_code >= 400:
        response.raise_for_status.side_effect = httpx.HTTPStatusError(
            f"{status_code}", request=MagicMock(), response=response
        )
    return response


SAMPLE_ROUTE = {
    "RouteUID": "TPE10684",
    "RouteID": "10684",
    "RouteName": {"Zh_tw": "307", "En": "307"},
    "DepartureStopNameZh": "撫遠街",
    "DestinationStopNameZh": "板橋",
    "City": "Taipei",
}

SAMPLE_STOP_OF_ROUTE = {
    "RouteUID": "TPE10684",
    "Direction": 0,
    "Stops": [
        {
            "StopUID": "TPE15001",
            "StopID": "15001",
            "StopName": {"Zh_tw": "捷運市政府站"},
            "StopSequence": 1,
            "StopPosition": {"PositionLon": 121.567, "PositionLat": 25.040},
        }
    ],
}

SAMPLE_ARRIVAL = {
    "StopUID": "TPE15001",
    "StopID": "15001",
    "RouteUID": "TPE10684",
    "Direction": 0,
    "EstimateTime": 180,
    "StopStatus": 0,
    "UpdateTime": "2025-02-08T10:02:05+08:00",
}


class TestTDXClient:
    async def test_get_routes(self, tdx_client, mock_http_client):
        mock_http_client.get.return_value = make_response([SAMPLE_ROUTE])
        routes = await tdx_client.get_routes("Taipei")
        assert len(routes) == 1
        assert routes[0].route_uid == "TPE10684"
        assert routes[0].route_name.zh_tw == "307"

    async def test_get_stops(self, tdx_client, mock_http_client):
        mock_http_client.get.return_value = make_response([SAMPLE_STOP_OF_ROUTE])
        stops = await tdx_client.get_stops("Taipei", "307")
        assert len(stops) == 1
        assert stops[0].direction == 0
        assert len(stops[0].stops) == 1

    async def test_get_arrivals(self, tdx_client, mock_http_client):
        mock_http_client.get.return_value = make_response([SAMPLE_ARRIVAL])
        arrivals = await tdx_client.get_arrivals("Taipei", "307")
        assert len(arrivals) == 1
        assert arrivals[0].estimate_time == 180

    async def test_retry_on_timeout(self, tdx_client, mock_http_client):
        mock_http_client.get.side_effect = [
            httpx.ReadTimeout("timeout"),
            make_response([SAMPLE_ROUTE]),
        ]
        routes = await tdx_client.get_routes("Taipei")
        assert len(routes) == 1
        assert mock_http_client.get.call_count == 2

    async def test_retry_on_5xx(self, tdx_client, mock_http_client):
        error_resp = make_response({"error": "Internal Server Error"}, status_code=500)
        mock_http_client.get.side_effect = [
            error_resp,
            make_response([SAMPLE_ROUTE]),
        ]
        routes = await tdx_client.get_routes("Taipei")
        assert len(routes) == 1

    async def test_401_token_refresh_retry(self, tdx_client, mock_http_client, mock_token_manager):
        error_resp = make_response({"error": "Unauthorized"}, status_code=401)
        mock_http_client.get.side_effect = [
            error_resp,
            make_response([SAMPLE_ROUTE]),
        ]
        routes = await tdx_client.get_routes("Taipei")
        assert len(routes) == 1
        mock_token_manager.invalidate.assert_called_once()
