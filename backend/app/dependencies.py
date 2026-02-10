from fastapi import Depends, Request
from redis.asyncio import Redis

from app.services.cache import CacheService
from app.services.tdx_client import TDXClient


def get_http_client(request: Request):
    return request.app.state.http_client


def get_tdx_client(request: Request) -> TDXClient:
    return request.app.state.tdx_client


def get_redis(request: Request) -> Redis:
    return request.app.state.redis


def get_cache_service(redis: Redis = Depends(get_redis)) -> CacheService:
    return CacheService(redis=redis)
