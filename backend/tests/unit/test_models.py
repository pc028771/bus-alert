import pytest

from app.models.arrival import ArrivalResponse
from app.models.error import ErrorCode, ErrorResponse
from app.models.route import RouteResponse
from app.models.stop import StopOfRouteResponse, StopResponse
from app.models.tdx import (
    NameType,
    StopPosition,
    TDXEstimatedArrival,
    TDXRoute,
    TDXStop,
    TDXStopOfRoute,
)


class TestNameType:
    def test_parse_with_alias(self):
        data = {"Zh_tw": "板橋", "En": "Banqiao"}
        name = NameType.model_validate(data)
        assert name.zh_tw == "板橋"
        assert name.en == "Banqiao"

    def test_parse_with_field_name(self):
        name = NameType(zh_tw="板橋", en="Banqiao")
        assert name.zh_tw == "板橋"

    def test_defaults(self):
        name = NameType()
        assert name.zh_tw == ""
        assert name.en == ""


class TestTDXRoute:
    def test_parse_pascal_case(self):
        data = {
            "RouteUID": "TPE10684",
            "RouteID": "10684",
            "RouteName": {"Zh_tw": "307", "En": "307"},
            "DepartureStopNameZh": "撫遠街",
            "DestinationStopNameZh": "板橋",
            "City": "Taipei",
        }
        route = TDXRoute.model_validate(data)
        assert route.route_uid == "TPE10684"
        assert route.route_id == "10684"
        assert route.route_name.zh_tw == "307"
        assert route.departure_stop_name_zh == "撫遠街"
        assert route.destination_stop_name_zh == "板橋"
        assert route.city == "Taipei"

    def test_parse_snake_case(self):
        route = TDXRoute(
            route_uid="TPE10684",
            route_id="10684",
            route_name=NameType(zh_tw="307"),
        )
        assert route.route_uid == "TPE10684"


class TestTDXStop:
    def test_parse_pascal_case(self):
        data = {
            "StopUID": "TPE15001",
            "StopID": "15001",
            "StopName": {"Zh_tw": "捷運市政府站", "En": "MRT City Hall Station"},
            "StopSequence": 1,
            "StopPosition": {"PositionLon": 121.567904, "PositionLat": 25.040857},
        }
        stop = TDXStop.model_validate(data)
        assert stop.stop_uid == "TPE15001"
        assert stop.stop_name.zh_tw == "捷運市政府站"
        assert stop.stop_sequence == 1
        assert stop.stop_position.position_lat == 25.040857


class TestTDXEstimatedArrival:
    def test_parse_pascal_case(self):
        data = {
            "StopUID": "TPE15001",
            "StopID": "15001",
            "RouteUID": "TPE10684",
            "Direction": 0,
            "EstimateTime": 180,
            "StopStatus": 0,
            "CurrentStop": "信義光復路口",
            "PlateNumb": "123-AB",
            "StopSequence": 5,
            "UpdateTime": "2025-02-08T10:02:05+08:00",
        }
        arrival = TDXEstimatedArrival.model_validate(data)
        assert arrival.stop_uid == "TPE15001"
        assert arrival.estimate_time == 180
        assert arrival.stop_status == 0
        assert arrival.plate_numb == "123-AB"

    def test_optional_fields_default(self):
        arrival = TDXEstimatedArrival(
            stop_uid="TPE15001",
            stop_id="15001",
            route_uid="TPE10684",
            direction=0,
        )
        assert arrival.estimate_time is None
        assert arrival.current_stop is None
        assert arrival.plate_numb is None
        assert arrival.stop_sequence is None


class TestRouteResponse:
    def test_from_tdx(self):
        tdx = TDXRoute(
            route_uid="TPE10684",
            route_id="10684",
            route_name=NameType(zh_tw="307", en="307"),
            departure_stop_name_zh="撫遠街",
            destination_stop_name_zh="板橋",
            city="Taipei",
        )
        response = RouteResponse.from_tdx(tdx)
        assert response.id == "TPE10684"
        assert response.route_number == "307"
        assert response.route_name == "307"
        assert response.departure_stop == "撫遠街"
        assert response.destination_stop == "板橋"
        assert response.city == "Taipei"


class TestStopResponse:
    def test_from_tdx(self):
        tdx = TDXStop(
            stop_uid="TPE15001",
            stop_id="15001",
            stop_name=NameType(zh_tw="捷運市政府站"),
            stop_sequence=1,
            stop_position=StopPosition(position_lon=121.567904, position_lat=25.040857),
        )
        response = StopResponse.from_tdx(tdx, direction=0)
        assert response.id == "TPE15001"
        assert response.stop_name == "捷運市政府站"
        assert response.latitude == 25.040857
        assert response.longitude == 121.567904
        assert response.stop_sequence == 1
        assert response.direction == 0


class TestStopOfRouteResponse:
    def test_from_tdx(self):
        tdx = TDXStopOfRoute(
            route_uid="TPE10684",
            direction=0,
            stops=[
                TDXStop(
                    stop_uid="TPE15001",
                    stop_id="15001",
                    stop_name=NameType(zh_tw="捷運市政府站"),
                    stop_sequence=1,
                    stop_position=StopPosition(position_lon=121.567, position_lat=25.040),
                ),
            ],
        )
        response = StopOfRouteResponse.from_tdx(tdx)
        assert response.direction == 0
        assert response.direction_name == "去程"
        assert len(response.stops) == 1

    def test_direction_1_name(self):
        tdx = TDXStopOfRoute(route_uid="TPE10684", direction=1, stops=[])
        response = StopOfRouteResponse.from_tdx(tdx)
        assert response.direction_name == "返程"


class TestArrivalResponse:
    def test_from_tdx(self):
        tdx = TDXEstimatedArrival(
            stop_uid="TPE15001",
            stop_id="15001",
            route_uid="TPE10684",
            direction=0,
            estimate_time=180,
            stop_status=0,
            current_stop="信義光復路口",
            plate_numb="123-AB",
            stop_sequence=5,
            update_time="2025-02-08T10:02:05+08:00",
        )
        response = ArrivalResponse.from_tdx(tdx)
        assert response.route_id == "TPE10684"
        assert response.stop_id == "TPE15001"
        assert response.estimated_seconds == 180
        assert response.plate_number == "123-AB"
        assert response.updated_at == "2025-02-08T10:02:05+08:00"


class TestErrorResponse:
    def test_error_response(self):
        err = ErrorResponse(
            error_code=ErrorCode.TDX_UNAVAILABLE,
            message="交通資料來源暫時不可用",
            detail="Connection refused",
        )
        assert err.error_code == "TDX_UNAVAILABLE"
        assert err.detail == "Connection refused"

    def test_error_response_no_detail(self):
        err = ErrorResponse(
            error_code=ErrorCode.INVALID_REQUEST,
            message="請求格式不正確",
        )
        assert err.detail is None
