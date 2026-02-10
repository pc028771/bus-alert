import pytest
from httpx import AsyncClient

from app.services.tdx_client import TDXError


class TestRoutesAPI:
    async def test_get_routes_with_keyword(self, client: AsyncClient, mock_tdx_client):
        response = await client.get("/api/v1/routes/Taipei?keyword=307")
        assert response.status_code == 200
        data = response.json()
        assert len(data) == 2
        assert data[0]["route_number"] == "307"
        assert data[0]["city"] == "Taipei"

    async def test_get_routes_pagination(self, client: AsyncClient, mock_tdx_client):
        response = await client.get("/api/v1/routes/Taipei?limit=1&offset=0")
        assert response.status_code == 200
        data = response.json()
        assert len(data) == 1
        assert "X-Total-Count" in response.headers

    async def test_get_routes_invalid_city(self, client: AsyncClient):
        response = await client.get("/api/v1/routes/InvalidCity")
        assert response.status_code == 400
        data = response.json()
        assert data["error_code"] == "INVALID_REQUEST"

    async def test_get_routes_cache_control_header(self, client: AsyncClient, mock_tdx_client):
        response = await client.get("/api/v1/routes/Taipei")
        assert response.status_code == 200
        assert "max-age=3600" in response.headers.get("cache-control", "")

    async def test_get_routes_tdx_unavailable(self, client: AsyncClient, mock_tdx_client):
        mock_tdx_client.get_routes.side_effect = TDXError("TDX down")
        response = await client.get("/api/v1/routes/Taipei")
        assert response.status_code == 502
        data = response.json()
        assert data["error_code"] == "TDX_UNAVAILABLE"
