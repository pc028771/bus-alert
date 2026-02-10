import httpx
import structlog
from pydantic import TypeAdapter
from tenacity import retry, retry_if_exception_type, stop_after_attempt, wait_exponential

from app.models.tdx import TDXEstimatedArrival, TDXRoute, TDXStopOfRoute
from app.services.tdx_auth import TDXTokenManager

logger = structlog.get_logger()

TDX_BASE_URL = "https://tdx.transportdata.tw/api/basic"


class TDXError(Exception):
    pass


class TDXClient:
    def __init__(self, token_manager: TDXTokenManager, http_client: httpx.AsyncClient):
        self._token_manager = token_manager
        self._http_client = http_client

    async def _get(self, url: str) -> list[dict]:
        token = await self._token_manager.get_token(self._http_client)
        headers = {"Authorization": f"Bearer {token}"}
        try:
            response = await self._request_with_retry(url, headers)
        except httpx.HTTPStatusError as e:
            if e.response.status_code == 401:
                # Token expired, invalidate and retry once
                self._token_manager.invalidate()
                token = await self._token_manager.get_token(self._http_client)
                headers = {"Authorization": f"Bearer {token}"}
                response = await self._request_with_retry(url, headers)
            else:
                raise TDXError(f"TDX API error: {e.response.status_code}") from e
        return response.json()

    @retry(
        stop=stop_after_attempt(3),
        wait=wait_exponential(multiplier=1, min=1, max=4),
        retry=retry_if_exception_type((httpx.ReadTimeout, httpx.ConnectTimeout)),
        reraise=True,
    )
    async def _request_with_retry(self, url: str, headers: dict) -> httpx.Response:
        response = await self._http_client.get(url, headers=headers)
        if response.status_code >= 500:
            raise httpx.ReadTimeout(f"TDX returned {response.status_code}")
        response.raise_for_status()
        return response

    async def get_routes(self, city: str) -> list[TDXRoute]:
        if city == "InterCity":
            url = f"{TDX_BASE_URL}/v2/Bus/Route/InterCity"
        else:
            url = f"{TDX_BASE_URL}/v2/Bus/Route/City/{city}"
        data = await self._get(url)
        adapter = TypeAdapter(list[TDXRoute])
        return adapter.validate_python(data)

    async def get_stops(self, city: str, route_name: str) -> list[TDXStopOfRoute]:
        if city == "InterCity":
            url = f"{TDX_BASE_URL}/v2/Bus/StopOfRoute/InterCity/{route_name}"
        else:
            url = f"{TDX_BASE_URL}/v2/Bus/StopOfRoute/City/{city}/{route_name}"
        data = await self._get(url)
        adapter = TypeAdapter(list[TDXStopOfRoute])
        return adapter.validate_python(data)

    async def get_arrivals(self, city: str, route_name: str) -> list[TDXEstimatedArrival]:
        if city == "InterCity":
            url = f"{TDX_BASE_URL}/v2/Bus/EstimatedTimeOfArrival/InterCity/{route_name}"
        else:
            url = f"{TDX_BASE_URL}/v2/Bus/EstimatedTimeOfArrival/City/{city}/{route_name}"
        data = await self._get(url)
        adapter = TypeAdapter(list[TDXEstimatedArrival])
        return adapter.validate_python(data)
