"""
Load test for the BusAlert FastAPI backend.

Usage:
    # Run with web UI (default: http://localhost:8089)
    locust -f tests/load/locustfile.py --host http://localhost:8000

    # Run headless for CI: 100 users, spawn 10/s, run 2 minutes
    locust -f tests/load/locustfile.py --host http://localhost:8000 \
        --headless -u 100 -r 10 -t 2m \
        --csv results/load

Target: p95 latency < 500ms under 2x expected load (~100 concurrent users).
"""

import random
import uuid

from locust import HttpUser, between, task

# ---------------------------------------------------------------------------
# Sample data: city / route combinations that mirror real Taiwan bus routes.
# These are lightweight enough that even if the backend returns 404 (route not
# found in TDX), we still exercise the full request path including cache lookup,
# validation, and serialization.
# ---------------------------------------------------------------------------

ROUTES_BY_CITY: dict[str, list[str]] = {
    "Taipei": ["307", "299", "藍28", "紅5", "信義幹線"],
    "NewTaipei": ["857", "275", "橘1", "藍43", "926"],
    "Taoyuan": ["5096", "5063", "L509", "BR", "206"],
}

CITIES = list(ROUTES_BY_CITY.keys())

SEARCH_KEYWORDS = ["紅", "藍", "3", "幹線", "5"]


class BusAlertUser(HttpUser):
    """Simulates a mobile app user checking bus arrivals."""

    # Wait 1-3 seconds between tasks to mimic real user pacing.
    wait_time = between(1, 3)

    def on_start(self):
        """Generate a unique device ID per simulated user."""
        self.device_id = str(uuid.uuid4())
        self.headers = {"X-Device-ID": self.device_id}

    # ------------------------------------------------------------------
    # Helper
    # ------------------------------------------------------------------

    def _pick_city_and_route(self) -> tuple[str, str]:
        city = random.choice(CITIES)
        route = random.choice(ROUTES_BY_CITY[city])
        return city, route

    # ------------------------------------------------------------------
    # Tasks — weights reflect realistic traffic patterns:
    #   arrivals (5) >> routes search (2) > stops (1) = health (1)
    # ------------------------------------------------------------------

    @task(2)
    def search_routes(self):
        """Search for bus routes in a random city with a keyword."""
        city = random.choice(CITIES)
        keyword = random.choice(SEARCH_KEYWORDS)
        self.client.get(
            f"/api/v1/routes/{city}",
            params={"keyword": keyword, "limit": 20},
            headers=self.headers,
            name="/api/v1/routes/[city]",
        )

    @task(1)
    def get_stops(self):
        """Fetch stop list for a specific route."""
        city, route = self._pick_city_and_route()
        self.client.get(
            f"/api/v1/routes/{city}/{route}/stops",
            headers=self.headers,
            name="/api/v1/routes/[city]/[route]/stops",
        )

    @task(5)
    def get_arrivals(self):
        """Poll arrival times — the most frequent user action."""
        city, route = self._pick_city_and_route()
        params = {}
        # ~30% of arrival requests filter by direction
        if random.random() < 0.3:
            params["direction"] = random.choice([0, 1])
        self.client.get(
            f"/api/v1/arrivals/{city}/{route}",
            params=params,
            headers=self.headers,
            name="/api/v1/arrivals/[city]/[route]",
        )

    @task(1)
    def health_check(self):
        """Periodic health check."""
        self.client.get(
            "/api/v1/health",
            headers=self.headers,
            name="/api/v1/health",
        )
