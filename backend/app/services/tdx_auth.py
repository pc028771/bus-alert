import asyncio
import time

import httpx

TDX_TOKEN_URL = "https://tdx.transportdata.tw/auth/realms/TDXConnect/protocol/openid-connect/token"


class TDXTokenManager:
    def __init__(self, client_id: str, client_secret: str):
        self._client_id = client_id
        self._client_secret = client_secret
        self._access_token: str | None = None
        self._token_acquired_at: float = 0
        self._token_expires_in: int = 0
        self._lock = asyncio.Lock()

    def _is_token_valid(self) -> bool:
        if self._access_token is None:
            return False
        elapsed = time.monotonic() - self._token_acquired_at
        # Proactive refresh at 90% of lifetime
        return elapsed < self._token_expires_in * 0.9

    async def get_token(self, http_client: httpx.AsyncClient) -> str:
        if self._is_token_valid():
            return self._access_token  # type: ignore[return-value]

        async with self._lock:
            # Double-check after acquiring lock
            if self._is_token_valid():
                return self._access_token  # type: ignore[return-value]

            response = await http_client.post(
                TDX_TOKEN_URL,
                data={
                    "grant_type": "client_credentials",
                    "client_id": self._client_id,
                    "client_secret": self._client_secret,
                },
            )
            response.raise_for_status()
            data = response.json()
            self._access_token = data["access_token"]
            self._token_expires_in = data["expires_in"]
            self._token_acquired_at = time.monotonic()
            return self._access_token  # type: ignore[return-value]

    def invalidate(self) -> None:
        self._access_token = None
        self._token_acquired_at = 0
        self._token_expires_in = 0
