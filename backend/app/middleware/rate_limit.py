from redis.asyncio import Redis

RATE_LIMITS = {
    "routes": {"limit": 30, "window": 60},
    "stops": {"limit": 30, "window": 60},
    "arrivals": {"limit": 60, "window": 60},
    "global": {"limit": 120, "window": 60},
}


class RateLimiter:
    def __init__(self, redis: Redis):
        self._redis = redis

    async def check_rate_limit(
        self,
        device_id: str,
        endpoint_type: str,
        limit: int,
        window: int,
    ) -> tuple[bool, int | None]:
        """
        Check if request is within rate limit.
        Returns (allowed, retry_after_seconds).
        """
        key = f"ratelimit:{device_id}:{endpoint_type}"

        pipe = self._redis.pipeline()
        pipe.incr(key)
        pipe.ttl(key)
        results = await pipe.execute()

        count = results[0]
        ttl = results[1]

        # Set TTL on first request in window
        if ttl == -1:
            await self._redis.expire(key, window)
            ttl = window

        if count > limit:
            return False, max(ttl, 1)

        return True, None
