import pytest
from httpx import AsyncClient

from app.services.tdx_client import TDXError


class TestArrivalsAPI:
    async def test_get_arrivals(self, client: AsyncClient, mock_tdx_client):
        response = await client.get("/api/v1/arrivals/Taipei/307")
        assert response.status_code == 200
        data = response.json()
        assert len(data) == 1
        assert data[0]["route_id"] == "TPE10684"
        assert data[0]["stop_id"] == "TPE15001"
        assert data[0]["estimated_seconds"] == 180

    async def test_get_arrivals_with_stop_id_filter(self, client: AsyncClient, mock_tdx_client):
        response = await client.get("/api/v1/arrivals/Taipei/307?stop_id=TPE15001")
        assert response.status_code == 200
        data = response.json()
        assert all(a["stop_id"] == "TPE15001" for a in data)

    async def test_get_arrivals_with_direction_filter(self, client: AsyncClient, mock_tdx_client):
        response = await client.get("/api/v1/arrivals/Taipei/307?direction=0")
        assert response.status_code == 200
        data = response.json()
        assert all(a["direction"] == 0 for a in data)

    async def test_get_arrivals_cache_control_header(self, client: AsyncClient, mock_tdx_client):
        response = await client.get("/api/v1/arrivals/Taipei/307")
        assert response.status_code == 200
        cache_control = response.headers.get("cache-control", "")
        assert "max-age=15" in cache_control
        assert "must-revalidate" in cache_control

    async def test_get_arrivals_not_found(self, client: AsyncClient, mock_tdx_client):
        mock_tdx_client.get_arrivals.return_value = []
        response = await client.get("/api/v1/arrivals/Taipei/999")
        assert response.status_code == 404
        data = response.json()
        assert data["error_code"] == "ROUTE_NOT_FOUND"
