from pydantic import BaseModel


class ErrorCode:
    INVALID_REQUEST = "INVALID_REQUEST"
    ATTEST_REQUIRED = "ATTEST_REQUIRED"
    ATTEST_INVALID = "ATTEST_INVALID"
    ROUTE_NOT_FOUND = "ROUTE_NOT_FOUND"
    RATE_LIMITED = "RATE_LIMITED"
    TDX_UNAVAILABLE = "TDX_UNAVAILABLE"
    SERVER_ERROR = "SERVER_ERROR"
    SERVICE_UNAVAILABLE = "SERVICE_UNAVAILABLE"


ERROR_MESSAGES: dict[str, str] = {
    ErrorCode.INVALID_REQUEST: "請求格式不正確",
    ErrorCode.ATTEST_REQUIRED: "需要裝置認證",
    ErrorCode.ATTEST_INVALID: "裝置認證無效",
    ErrorCode.ROUTE_NOT_FOUND: "找不到路線資料",
    ErrorCode.RATE_LIMITED: "查詢過於頻繁，請稍後再試",
    ErrorCode.TDX_UNAVAILABLE: "交通資料來源暫時不可用",
    ErrorCode.SERVER_ERROR: "伺服器內部錯誤",
    ErrorCode.SERVICE_UNAVAILABLE: "服務暫時不可用",
}


class ErrorResponse(BaseModel):
    error_code: str
    message: str
    detail: str | None = None
