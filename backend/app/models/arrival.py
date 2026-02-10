from __future__ import annotations

from typing import TYPE_CHECKING

from pydantic import BaseModel

if TYPE_CHECKING:
    from app.models.tdx import TDXEstimatedArrival


class ArrivalResponse(BaseModel):
    route_id: str
    stop_id: str
    direction: int
    estimated_seconds: int | None
    stop_status: int
    current_stop: str | None
    plate_number: str | None
    stop_sequence: int | None
    updated_at: str

    @classmethod
    def from_tdx(cls, tdx: TDXEstimatedArrival) -> ArrivalResponse:
        return cls(
            route_id=tdx.route_uid,
            stop_id=tdx.stop_uid,
            direction=tdx.direction,
            estimated_seconds=tdx.estimate_time,
            stop_status=tdx.stop_status,
            current_stop=tdx.current_stop,
            plate_number=tdx.plate_numb,
            stop_sequence=tdx.stop_sequence,
            updated_at=tdx.update_time,
        )
