from pydantic import BaseModel, ConfigDict, Field


class NameType(BaseModel):
    zh_tw: str = Field(default="", alias="Zh_tw")
    en: str = Field(default="", alias="En")
    model_config = ConfigDict(populate_by_name=True)


class TDXRoute(BaseModel):
    route_uid: str = Field(alias="RouteUID")
    route_id: str = Field(alias="RouteID")
    route_name: NameType = Field(alias="RouteName")
    departure_stop_name_zh: str = Field(default="", alias="DepartureStopNameZh")
    destination_stop_name_zh: str = Field(default="", alias="DestinationStopNameZh")
    city: str = Field(default="", alias="City")
    model_config = ConfigDict(populate_by_name=True)


class StopPosition(BaseModel):
    position_lon: float = Field(alias="PositionLon")
    position_lat: float = Field(alias="PositionLat")
    model_config = ConfigDict(populate_by_name=True)


class TDXStop(BaseModel):
    stop_uid: str = Field(alias="StopUID")
    stop_id: str = Field(alias="StopID")
    stop_name: NameType = Field(alias="StopName")
    stop_sequence: int = Field(alias="StopSequence")
    stop_position: StopPosition = Field(alias="StopPosition")
    model_config = ConfigDict(populate_by_name=True)


class TDXStopOfRoute(BaseModel):
    route_uid: str = Field(alias="RouteUID")
    direction: int = Field(alias="Direction")
    stops: list[TDXStop] = Field(alias="Stops")
    model_config = ConfigDict(populate_by_name=True)


class TDXEstimatedArrival(BaseModel):
    stop_uid: str = Field(alias="StopUID")
    stop_id: str = Field(alias="StopID")
    route_uid: str = Field(alias="RouteUID")
    direction: int = Field(alias="Direction")
    estimate_time: int | None = Field(default=None, alias="EstimateTime")
    stop_status: int = Field(default=0, alias="StopStatus")
    current_stop: str | None = Field(default=None, alias="CurrentStop")
    plate_numb: str | None = Field(default=None, alias="PlateNumb")
    stop_sequence: int | None = Field(default=None, alias="StopSequence")
    update_time: str = Field(default="", alias="UpdateTime")
    model_config = ConfigDict(populate_by_name=True)
