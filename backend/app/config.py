from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    # TDX API
    tdx_client_id: str = ""
    tdx_client_secret: str = ""

    # Redis
    redis_url: str = "redis://localhost:6379/0"

    # App Attest
    attest_environment: str = "development"
    attest_bypass: bool = True

    # Server
    host: str = "0.0.0.0"
    port: int = 8000
    debug: bool = False
    log_level: str = "info"

    # Version
    version: str = "1.0.0"

    model_config = {"env_file": ".env", "env_file_encoding": "utf-8"}


settings = Settings()
