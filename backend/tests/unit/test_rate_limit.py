import pytest
from unittest.mock import AsyncMock, MagicMock

from app.middleware.rate_limit import RateLimiter


@pytest.fixture
def mock_redis():
    redis = AsyncMock()
    return redis


@pytest.fixture
def rate_limiter(mock_redis):
    return RateLimiter(redis=mock_redis)


def _make_pipe(execute_return):
    """Create a mock pipeline where incr/ttl are sync (chaining) and execute is async."""
    pipe = MagicMock()
    pipe.incr = MagicMock(return_value=pipe)
    pipe.ttl = MagicMock(return_value=pipe)
    pipe.execute = AsyncMock(return_value=execute_return)
    return pipe


class TestRateLimiter:
    async def test_under_limit_allows_request(self, rate_limiter, mock_redis):
        pipe = _make_pipe([5, 55])
        mock_redis.pipeline = MagicMock(return_value=pipe)

        allowed, retry_after = await rate_limiter.check_rate_limit(
            device_id="device-1",
            endpoint_type="routes",
            limit=30,
            window=60,
        )
        assert allowed is True
        assert retry_after is None

    async def test_over_limit_blocks_request(self, rate_limiter, mock_redis):
        pipe = _make_pipe([31, 45])
        mock_redis.pipeline = MagicMock(return_value=pipe)

        allowed, retry_after = await rate_limiter.check_rate_limit(
            device_id="device-1",
            endpoint_type="routes",
            limit=30,
            window=60,
        )
        assert allowed is False
        assert retry_after == 45

    async def test_different_devices_independent(self, rate_limiter, mock_redis):
        pipe = _make_pipe([1, 60])
        mock_redis.pipeline = MagicMock(return_value=pipe)

        allowed1, _ = await rate_limiter.check_rate_limit(
            device_id="device-1", endpoint_type="routes", limit=30, window=60
        )
        allowed2, _ = await rate_limiter.check_rate_limit(
            device_id="device-2", endpoint_type="routes", limit=30, window=60
        )
        assert allowed1 is True
        assert allowed2 is True

    async def test_new_window_sets_ttl(self, rate_limiter, mock_redis):
        pipe = _make_pipe([1, -1])  # TTL -1 means no expiry set
        mock_redis.pipeline = MagicMock(return_value=pipe)
        mock_redis.expire = AsyncMock()

        allowed, _ = await rate_limiter.check_rate_limit(
            device_id="device-1", endpoint_type="routes", limit=30, window=60
        )
        assert allowed is True
        # Should set expiry on first request in window
        mock_redis.expire.assert_called_once()
