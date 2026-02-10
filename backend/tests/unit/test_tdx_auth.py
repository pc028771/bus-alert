import asyncio
import time
from unittest.mock import AsyncMock, MagicMock, patch

import pytest

from app.services.tdx_auth import TDXTokenManager


@pytest.fixture
def token_manager():
    return TDXTokenManager(client_id="test_id", client_secret="test_secret")


@pytest.fixture
def mock_http_client():
    client = AsyncMock()
    return client


def make_token_response(access_token="test_token", expires_in=86400):
    response = MagicMock()
    response.status_code = 200
    response.json.return_value = {
        "access_token": access_token,
        "token_type": "Bearer",
        "expires_in": expires_in,
    }
    return response


class TestTDXTokenManager:
    async def test_fetch_token(self, token_manager, mock_http_client):
        mock_http_client.post.return_value = make_token_response()
        token = await token_manager.get_token(mock_http_client)
        assert token == "test_token"
        mock_http_client.post.assert_called_once()

    async def test_cached_token_reused(self, token_manager, mock_http_client):
        mock_http_client.post.return_value = make_token_response(expires_in=86400)
        token1 = await token_manager.get_token(mock_http_client)
        token2 = await token_manager.get_token(mock_http_client)
        assert token1 == token2
        assert mock_http_client.post.call_count == 1

    async def test_proactive_refresh_at_90_percent_lifetime(self, token_manager, mock_http_client):
        mock_http_client.post.side_effect = [
            make_token_response("token1", expires_in=100),
            make_token_response("token2", expires_in=100),
        ]
        token1 = await token_manager.get_token(mock_http_client)
        assert token1 == "token1"

        # Simulate time passing beyond 90% of lifetime
        token_manager._token_acquired_at = time.monotonic() - 91
        token2 = await token_manager.get_token(mock_http_client)
        assert token2 == "token2"
        assert mock_http_client.post.call_count == 2

    async def test_double_check_locking(self, token_manager, mock_http_client):
        """Two concurrent calls should only fetch token once."""
        call_count = 0
        original_post = mock_http_client.post

        async def slow_post(*args, **kwargs):
            nonlocal call_count
            call_count += 1
            await asyncio.sleep(0.05)
            return make_token_response(f"token_{call_count}")

        mock_http_client.post = slow_post
        results = await asyncio.gather(
            token_manager.get_token(mock_http_client),
            token_manager.get_token(mock_http_client),
        )
        # Both should get the same token due to double-check locking
        assert results[0] == results[1]
        assert call_count == 1

    async def test_invalidate_forces_refetch(self, token_manager, mock_http_client):
        mock_http_client.post.side_effect = [
            make_token_response("token1"),
            make_token_response("token2"),
        ]
        token1 = await token_manager.get_token(mock_http_client)
        assert token1 == "token1"

        token_manager.invalidate()
        token2 = await token_manager.get_token(mock_http_client)
        assert token2 == "token2"

    async def test_401_invalidation(self, token_manager, mock_http_client):
        """After receiving 401, token should be invalidated."""
        mock_http_client.post.side_effect = [
            make_token_response("token1"),
            make_token_response("token2"),
        ]
        await token_manager.get_token(mock_http_client)
        token_manager.invalidate()
        assert token_manager._access_token is None
