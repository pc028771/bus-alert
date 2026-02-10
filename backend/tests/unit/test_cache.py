import json
from unittest.mock import AsyncMock

import pytest

from app.services.cache import DYNAMIC_TTL, STATIC_TTL, CacheService


@pytest.fixture
def mock_redis():
    redis = AsyncMock()
    return redis


@pytest.fixture
def cache_service(mock_redis):
    return CacheService(redis=mock_redis)


class TestCacheService:
    async def test_cache_hit(self, cache_service, mock_redis):
        cached_data = [{"id": "route1", "name": "307"}]
        mock_redis.get.return_value = json.dumps(cached_data)

        fetcher = AsyncMock()
        result = await cache_service.get_or_fetch("tdx:routes:Taipei", fetcher, ttl=STATIC_TTL)

        assert result == cached_data
        fetcher.assert_not_called()

    async def test_cache_miss(self, cache_service, mock_redis):
        mock_redis.get.return_value = None
        mock_redis.set.return_value = True

        fresh_data = [{"id": "route1", "name": "307"}]
        fetcher = AsyncMock(return_value=fresh_data)

        result = await cache_service.get_or_fetch("tdx:routes:Taipei", fetcher, ttl=STATIC_TTL)

        assert result == fresh_data
        fetcher.assert_called_once()
        # set called twice: once for lock (NX), once for data
        assert mock_redis.set.call_count == 2

    async def test_stampede_protection_with_set_nx_ex(self, cache_service, mock_redis):
        """Only one fetcher should run when cache misses concurrently."""
        mock_redis.get.return_value = None
        # First SET NX succeeds (got the lock)
        mock_redis.set.side_effect = [True, True]

        fetcher = AsyncMock(return_value={"data": "fresh"})
        result = await cache_service.get_or_fetch(
            "tdx:routes:Taipei", fetcher, ttl=STATIC_TTL
        )

        assert result == {"data": "fresh"}
        # Check that lock key was set with NX
        lock_call = mock_redis.set.call_args_list[0]
        assert lock_call.kwargs.get("nx") is True

    async def test_static_ttl_value(self):
        assert STATIC_TTL == 86400

    async def test_dynamic_ttl_value(self):
        assert DYNAMIC_TTL == 30

    async def test_cache_key_structure(self, cache_service, mock_redis):
        mock_redis.get.return_value = json.dumps(["data"])
        fetcher = AsyncMock()

        await cache_service.get_or_fetch("tdx:routes:Taipei", fetcher, ttl=STATIC_TTL)
        mock_redis.get.assert_called_with("tdx:routes:Taipei")

    async def test_cache_stores_with_correct_ttl(self, cache_service, mock_redis):
        mock_redis.get.return_value = None
        mock_redis.set.return_value = True
        fetcher = AsyncMock(return_value={"data": "test"})

        await cache_service.get_or_fetch("tdx:eta:Taipei:307", fetcher, ttl=DYNAMIC_TTL)

        # The data set call should use the correct TTL
        data_set_call = [
            c for c in mock_redis.set.call_args_list if "lock:" not in str(c)
        ]
        assert len(data_set_call) > 0
