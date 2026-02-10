import pytest
from httpx import AsyncClient


class TestHealthAPI:
    async def test_health_check_healthy(self, client: AsyncClient, mock_redis):
        mock_redis.ping.return_value = True
        response = await client.get("/api/v1/health")
        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "healthy"
        assert data["redis"] == "connected"
        assert "version" in data
        assert "timestamp" in data

    async def test_health_check_redis_down(self, client: AsyncClient, mock_redis):
        mock_redis.ping.side_effect = Exception("Connection refused")
        response = await client.get("/api/v1/health")
        assert response.status_code == 503
        data = response.json()
        assert data["status"] == "degraded"
        assert data["redis"] == "disconnected"
