"""Contract tests that validate the FastAPI app's OpenAPI schema against the expected API contract.

These tests ensure the generated OpenAPI schema contains all expected paths,
response fields, query parameters, and error models as defined in
specs/002-fastapi-backend/contracts/backend-api.md.
"""

import pytest

from app.main import app


@pytest.fixture(scope="module")
def openapi_schema() -> dict:
    """Get the OpenAPI schema from the FastAPI app."""
    return app.openapi()


@pytest.fixture(scope="module")
def schema_components(openapi_schema: dict) -> dict:
    """Extract the components/schemas section from the OpenAPI schema."""
    return openapi_schema.get("components", {}).get("schemas", {})


def _resolve_ref(ref: str, openapi_schema: dict) -> dict:
    """Resolve a $ref string like '#/components/schemas/Foo' to the actual schema dict."""
    parts = ref.lstrip("#/").split("/")
    node = openapi_schema
    for part in parts:
        node = node[part]
    return node


def _get_response_schema(
    openapi_schema: dict, path: str, method: str, status_code: str = "200"
) -> dict:
    """Extract the response schema for a given path/method/status, resolving $ref if present."""
    endpoint = openapi_schema["paths"][path][method]
    response = endpoint["responses"][status_code]
    content = response["content"]["application/json"]["schema"]
    if "$ref" in content:
        return _resolve_ref(content["$ref"], openapi_schema)
    return content


def _collect_all_properties(schema: dict, openapi_schema: dict) -> set[str]:
    """Collect property names from a schema, resolving $ref and array items as needed."""
    if "$ref" in schema:
        schema = _resolve_ref(schema["$ref"], openapi_schema)

    if schema.get("type") == "array":
        items = schema.get("items", {})
        if "$ref" in items:
            items = _resolve_ref(items["$ref"], openapi_schema)
        return set(items.get("properties", {}).keys())

    return set(schema.get("properties", {}).keys())


# ---------------------------------------------------------------------------
# Test: all expected paths exist in the OpenAPI schema
# ---------------------------------------------------------------------------

class TestExpectedPathsExist:
    """Verify every endpoint defined in the API contract appears in the OpenAPI schema."""

    EXPECTED_PATHS = [
        "/api/v1/routes/{city}",
        "/api/v1/routes/{city}/{route_name}/stops",
        "/api/v1/arrivals/{city}/{route_name}",
        "/api/v1/health",
        "/api/v1/attest/challenge",
        "/api/v1/attest/register",
    ]

    def test_all_contract_paths_present(self, openapi_schema: dict):
        paths = set(openapi_schema.get("paths", {}).keys())
        for expected in self.EXPECTED_PATHS:
            assert expected in paths, f"Missing path: {expected}"

    @pytest.mark.parametrize(
        "path,method",
        [
            ("/api/v1/routes/{city}", "get"),
            ("/api/v1/routes/{city}/{route_name}/stops", "get"),
            ("/api/v1/arrivals/{city}/{route_name}", "get"),
            ("/api/v1/health", "get"),
            ("/api/v1/attest/challenge", "get"),
            ("/api/v1/attest/register", "post"),
        ],
    )
    def test_correct_http_method(self, openapi_schema: dict, path: str, method: str):
        assert method in openapi_schema["paths"][path], (
            f"Path {path} missing HTTP method {method}"
        )


# ---------------------------------------------------------------------------
# Test: GET /routes/{city} response schema
# ---------------------------------------------------------------------------

class TestRoutesSchema:
    """Validate GET /api/v1/routes/{city} conforms to the contract."""

    PATH = "/api/v1/routes/{city}"

    def test_response_is_array(self, openapi_schema: dict):
        endpoint = openapi_schema["paths"][self.PATH]["get"]
        resp_schema = endpoint["responses"]["200"]["content"]["application/json"]["schema"]
        assert resp_schema.get("type") == "array", "Response should be an array"

    def test_route_response_fields(self, openapi_schema: dict):
        expected_fields = {"id", "route_number", "route_name", "departure_stop", "destination_stop", "city"}
        fields = _collect_all_properties(
            openapi_schema["paths"][self.PATH]["get"]["responses"]["200"]["content"]["application/json"]["schema"],
            openapi_schema,
        )
        assert expected_fields.issubset(fields), (
            f"Missing route fields: {expected_fields - fields}"
        )

    def test_query_param_keyword(self, openapi_schema: dict):
        params = openapi_schema["paths"][self.PATH]["get"].get("parameters", [])
        param_names = {p["name"] for p in params if p.get("in") == "query"}
        assert "keyword" in param_names, "Missing query param: keyword"

    def test_query_param_limit(self, openapi_schema: dict):
        params = openapi_schema["paths"][self.PATH]["get"].get("parameters", [])
        param_names = {p["name"] for p in params if p.get("in") == "query"}
        assert "limit" in param_names, "Missing query param: limit"

    def test_query_param_offset(self, openapi_schema: dict):
        params = openapi_schema["paths"][self.PATH]["get"].get("parameters", [])
        param_names = {p["name"] for p in params if p.get("in") == "query"}
        assert "offset" in param_names, "Missing query param: offset"

    def test_path_param_city(self, openapi_schema: dict):
        params = openapi_schema["paths"][self.PATH]["get"].get("parameters", [])
        path_params = {p["name"] for p in params if p.get("in") == "path"}
        assert "city" in path_params, "Missing path param: city"


# ---------------------------------------------------------------------------
# Test: GET /routes/{city}/{route_name}/stops response schema
# ---------------------------------------------------------------------------

class TestStopsSchema:
    """Validate GET /api/v1/routes/{city}/{route_name}/stops conforms to the contract."""

    PATH = "/api/v1/routes/{city}/{route_name}/stops"

    def test_response_is_array(self, openapi_schema: dict):
        endpoint = openapi_schema["paths"][self.PATH]["get"]
        resp_schema = endpoint["responses"]["200"]["content"]["application/json"]["schema"]
        assert resp_schema.get("type") == "array", "Response should be an array"

    def test_stop_of_route_fields(self, openapi_schema: dict):
        expected_fields = {"direction", "direction_name", "stops"}
        fields = _collect_all_properties(
            openapi_schema["paths"][self.PATH]["get"]["responses"]["200"]["content"]["application/json"]["schema"],
            openapi_schema,
        )
        assert expected_fields.issubset(fields), (
            f"Missing StopOfRoute fields: {expected_fields - fields}"
        )

    def test_nested_stop_fields(self, openapi_schema: dict, schema_components: dict):
        """The nested StopResponse inside stops[] must have the expected fields."""
        expected_stop_fields = {"id", "stop_name", "latitude", "longitude", "stop_sequence", "direction"}
        # Resolve the items schema for StopOfRouteResponse
        resp_schema = openapi_schema["paths"][self.PATH]["get"]["responses"]["200"]["content"]["application/json"]["schema"]
        items = resp_schema.get("items", {})
        if "$ref" in items:
            items = _resolve_ref(items["$ref"], openapi_schema)
        stops_prop = items.get("properties", {}).get("stops", {})
        # stops is an array of StopResponse
        stop_items = stops_prop.get("items", {})
        if "$ref" in stop_items:
            stop_items = _resolve_ref(stop_items["$ref"], openapi_schema)
        stop_fields = set(stop_items.get("properties", {}).keys())
        assert expected_stop_fields.issubset(stop_fields), (
            f"Missing nested stop fields: {expected_stop_fields - stop_fields}"
        )

    def test_path_params(self, openapi_schema: dict):
        params = openapi_schema["paths"][self.PATH]["get"].get("parameters", [])
        path_params = {p["name"] for p in params if p.get("in") == "path"}
        assert "city" in path_params, "Missing path param: city"
        assert "route_name" in path_params, "Missing path param: route_name"


# ---------------------------------------------------------------------------
# Test: GET /arrivals/{city}/{route_name} response schema
# ---------------------------------------------------------------------------

class TestArrivalsSchema:
    """Validate GET /api/v1/arrivals/{city}/{route_name} conforms to the contract."""

    PATH = "/api/v1/arrivals/{city}/{route_name}"

    def test_response_is_array(self, openapi_schema: dict):
        endpoint = openapi_schema["paths"][self.PATH]["get"]
        resp_schema = endpoint["responses"]["200"]["content"]["application/json"]["schema"]
        assert resp_schema.get("type") == "array", "Response should be an array"

    def test_arrival_response_fields(self, openapi_schema: dict):
        expected_fields = {
            "route_id", "stop_id", "direction", "estimated_seconds",
            "stop_status", "stop_sequence", "updated_at",
        }
        fields = _collect_all_properties(
            openapi_schema["paths"][self.PATH]["get"]["responses"]["200"]["content"]["application/json"]["schema"],
            openapi_schema,
        )
        assert expected_fields.issubset(fields), (
            f"Missing arrival fields: {expected_fields - fields}"
        )

    def test_query_param_stop_id(self, openapi_schema: dict):
        params = openapi_schema["paths"][self.PATH]["get"].get("parameters", [])
        query_params = {p["name"] for p in params if p.get("in") == "query"}
        assert "stop_id" in query_params, "Missing query param: stop_id"

    def test_query_param_direction(self, openapi_schema: dict):
        params = openapi_schema["paths"][self.PATH]["get"].get("parameters", [])
        query_params = {p["name"] for p in params if p.get("in") == "query"}
        assert "direction" in query_params, "Missing query param: direction"

    def test_path_params(self, openapi_schema: dict):
        params = openapi_schema["paths"][self.PATH]["get"].get("parameters", [])
        path_params = {p["name"] for p in params if p.get("in") == "path"}
        assert "city" in path_params, "Missing path param: city"
        assert "route_name" in path_params, "Missing path param: route_name"


# ---------------------------------------------------------------------------
# Test: GET /health response schema
# ---------------------------------------------------------------------------

class TestHealthSchema:
    """Validate GET /api/v1/health conforms to the contract."""

    PATH = "/api/v1/health"

    def test_health_endpoint_exists(self, openapi_schema: dict):
        assert self.PATH in openapi_schema["paths"]
        assert "get" in openapi_schema["paths"][self.PATH]

    def test_has_200_response(self, openapi_schema: dict):
        responses = openapi_schema["paths"][self.PATH]["get"]["responses"]
        assert "200" in responses, "Health endpoint missing 200 response"


# ---------------------------------------------------------------------------
# Test: GET /attest/challenge response schema
# ---------------------------------------------------------------------------

class TestAttestChallengeSchema:
    """Validate GET /api/v1/attest/challenge conforms to the contract."""

    PATH = "/api/v1/attest/challenge"

    def test_response_has_challenge_field(self, openapi_schema: dict):
        resp_schema = _get_response_schema(openapi_schema, self.PATH, "get")
        properties = resp_schema.get("properties", {})
        assert "challenge" in properties, "ChallengeResponse missing 'challenge' field"

    def test_query_param_device_id(self, openapi_schema: dict):
        params = openapi_schema["paths"][self.PATH]["get"].get("parameters", [])
        query_params = {p["name"] for p in params if p.get("in") == "query"}
        assert "device_id" in query_params, "Missing query param: device_id"


# ---------------------------------------------------------------------------
# Test: POST /attest/register request and response schema
# ---------------------------------------------------------------------------

class TestAttestRegisterSchema:
    """Validate POST /api/v1/attest/register conforms to the contract."""

    PATH = "/api/v1/attest/register"

    def test_response_has_expected_fields(self, openapi_schema: dict):
        resp_schema = _get_response_schema(openapi_schema, self.PATH, "post")
        properties = resp_schema.get("properties", {})
        assert "registered" in properties, "AttestRegistrationResponse missing 'registered'"
        assert "device_id" in properties, "AttestRegistrationResponse missing 'device_id'"

    def test_request_body_exists(self, openapi_schema: dict):
        endpoint = openapi_schema["paths"][self.PATH]["post"]
        assert "requestBody" in endpoint, "POST /attest/register missing requestBody"

    def test_request_body_has_expected_fields(self, openapi_schema: dict):
        endpoint = openapi_schema["paths"][self.PATH]["post"]
        body_content = endpoint["requestBody"]["content"]["application/json"]["schema"]
        if "$ref" in body_content:
            body_content = _resolve_ref(body_content["$ref"], openapi_schema)
        properties = body_content.get("properties", {})
        expected = {"device_id", "attestation_object", "challenge"}
        assert expected.issubset(set(properties.keys())), (
            f"Missing request body fields: {expected - set(properties.keys())}"
        )


# ---------------------------------------------------------------------------
# Test: Error response model conforms to the contract
# ---------------------------------------------------------------------------

class TestErrorResponseModel:
    """Validate the ErrorResponse Pydantic model matches the API contract.

    ErrorResponse is used in exception handlers and manual JSONResponse calls,
    so FastAPI does not auto-register it in the OpenAPI components/schemas.
    We verify the model's JSON schema directly to ensure contract compliance.
    """

    @pytest.fixture(scope="class")
    def error_json_schema(self) -> dict:
        from app.models.error import ErrorResponse
        return ErrorResponse.model_json_schema()

    def test_error_response_has_error_code(self, error_json_schema: dict):
        props = error_json_schema.get("properties", {})
        assert "error_code" in props, "ErrorResponse missing 'error_code' field"

    def test_error_response_has_message(self, error_json_schema: dict):
        props = error_json_schema.get("properties", {})
        assert "message" in props, "ErrorResponse missing 'message' field"

    def test_error_response_has_optional_detail(self, error_json_schema: dict):
        props = error_json_schema.get("properties", {})
        assert "detail" in props, "ErrorResponse missing 'detail' field"
        # detail should be optional: has a default of None
        detail_schema = props["detail"]
        is_optional = (
            detail_schema.get("default") is None
            or "null" in str(detail_schema.get("anyOf", []))
            or detail_schema.get("nullable") is True
        )
        assert is_optional, "ErrorResponse.detail should be optional"

    def test_error_response_required_fields(self, error_json_schema: dict):
        required = set(error_json_schema.get("required", []))
        assert "error_code" in required, "error_code should be required"
        assert "message" in required, "message should be required"
        # detail should NOT be required (it is optional)
        assert "detail" not in required, "detail should not be required"


# ---------------------------------------------------------------------------
# Test: OpenAPI metadata
# ---------------------------------------------------------------------------

class TestOpenAPIMetadata:
    """Validate top-level OpenAPI schema metadata."""

    def test_openapi_version_present(self, openapi_schema: dict):
        assert "openapi" in openapi_schema, "OpenAPI version field missing"

    def test_info_title(self, openapi_schema: dict):
        info = openapi_schema.get("info", {})
        assert "title" in info, "API title missing from info"

    def test_info_version(self, openapi_schema: dict):
        info = openapi_schema.get("info", {})
        assert "version" in info, "API version missing from info"
