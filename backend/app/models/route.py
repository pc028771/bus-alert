from __future__ import annotations

from typing import TYPE_CHECKING

from pydantic import BaseModel

if TYPE_CHECKING:
    from app.models.tdx import TDXRoute


class RouteResponse(BaseModel):
    id: str
    route_number: str
    route_name: str
    departure_stop: str
    destination_stop: str
    city: str

    @classmethod
    def from_tdx(cls, tdx: TDXRoute) -> RouteResponse:
        return cls(
            id=tdx.route_uid,
            route_number=tdx.route_name.zh_tw,
            route_name=tdx.route_name.zh_tw,
            departure_stop=tdx.departure_stop_name_zh,
            destination_stop=tdx.destination_stop_name_zh,
            city=tdx.city,
        )
