from __future__ import annotations

from typing import TYPE_CHECKING

from pydantic import BaseModel

if TYPE_CHECKING:
    from app.models.tdx import TDXStop, TDXStopOfRoute


class StopResponse(BaseModel):
    id: str
    stop_name: str
    latitude: float
    longitude: float
    stop_sequence: int
    direction: int

    @classmethod
    def from_tdx(cls, tdx: TDXStop, direction: int) -> StopResponse:
        return cls(
            id=tdx.stop_uid,
            stop_name=tdx.stop_name.zh_tw,
            latitude=tdx.stop_position.position_lat,
            longitude=tdx.stop_position.position_lon,
            stop_sequence=tdx.stop_sequence,
            direction=direction,
        )


class StopOfRouteResponse(BaseModel):
    direction: int
    direction_name: str
    stops: list[StopResponse]

    @classmethod
    def from_tdx(cls, tdx: TDXStopOfRoute) -> StopOfRouteResponse:
        direction_name = "去程" if tdx.direction == 0 else "返程"
        stops = [StopResponse.from_tdx(s, tdx.direction) for s in tdx.stops]
        return cls(
            direction=tdx.direction,
            direction_name=direction_name,
            stops=stops,
        )
