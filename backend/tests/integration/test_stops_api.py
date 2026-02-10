import pytest
from httpx import AsyncClient

from app.services.tdx_client import TDXError


class TestStopsAPI:
    async def test_get_stops(self, client: AsyncClient, mock_tdx_client):
        response = await client.get("/api/v1/routes/Taipei/307/stops")
        assert response.status_code == 200
        data = response.json()
        assert len(data) == 2
        assert data[0]["direction"] == 0
        assert data[0]["direction_name"] == "去程"
        assert len(data[0]["stops"]) == 2
        assert data[1]["direction"] == 1
        assert data[1]["direction_name"] == "返程"

    async def test_get_stops_stop_fields(self, client: AsyncClient, mock_tdx_client):
        response = await client.get("/api/v1/routes/Taipei/307/stops")
        data = response.json()
        stop = data[0]["stops"][0]
        assert stop["id"] == "TPE15001"
        assert stop["stop_name"] == "捷運市政府站"
        assert stop["latitude"] == 25.040857
        assert stop["longitude"] == 121.567904
        assert stop["stop_sequence"] == 1

    async def test_get_stops_not_found(self, client: AsyncClient, mock_tdx_client):
        mock_tdx_client.get_stops.return_value = []
        response = await client.get("/api/v1/routes/Taipei/999/stops")
        assert response.status_code == 404
        data = response.json()
        assert data["error_code"] == "ROUTE_NOT_FOUND"

    async def test_get_stops_cache_control_header(self, client: AsyncClient, mock_tdx_client):
        response = await client.get("/api/v1/routes/Taipei/307/stops")
        assert response.status_code == 200
        assert "max-age=3600" in response.headers.get("cache-control", "")
