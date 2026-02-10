import json
from collections.abc import Callable, Coroutine
from typing import Any

import redis.asyncio as redis

STATIC_TTL = 86400  # 24 hours
DYNAMIC_TTL = 30  # 30 seconds
LOCK_TTL = 10  # 10 seconds for stampede lock


class CacheService:
    def __init__(self, redis: redis.Redis):
        self._redis = redis

    async def get_or_fetch(
        self,
        key: str,
        fetcher: Callable[[], Coroutine[Any, Any, Any]],
        ttl: int = STATIC_TTL,
    ) -> Any:
        # Try cache first
        cached = await self._redis.get(key)
        if cached is not None:
            return json.loads(cached)

        # Stampede protection: try to acquire lock
        lock_key = f"lock:{key}"
        acquired = await self._redis.set(lock_key, "1", nx=True, ex=LOCK_TTL)

        if not acquired:
            # Another worker is fetching; wait briefly and retry cache
            import asyncio

            await asyncio.sleep(0.5)
            cached = await self._redis.get(key)
            if cached is not None:
                return json.loads(cached)
            # If still no cache, fetch anyway (lock may have expired)

        # Fetch fresh data
        data = await fetcher()
        await self._redis.set(key, json.dumps(data, ensure_ascii=False, default=str), ex=ttl)
        return data
