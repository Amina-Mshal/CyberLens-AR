"""Runtime configuration. Secrets are read from environment variables / .env only."""
import os
from pathlib import Path

try:
    from dotenv import load_dotenv
    load_dotenv(Path(__file__).parent / ".env")
except ImportError:  # python-dotenv is optional
    pass

BASE_DIR = Path(__file__).resolve().parent
SAMPLE_DATA_DIR = Path(os.getenv("CYBERLENS_SAMPLE_DIR", BASE_DIR.parent / "sample_data"))
CACHE_DB_PATH = Path(os.getenv("CYBERLENS_CACHE_DB", BASE_DIR / "database" / "cache.sqlite3"))

NVD_API_KEY = os.getenv("NVD_API_KEY", "").strip()
NVD_URL = "https://services.nvd.nist.gov/rest/json/cves/2.0"
KEV_URL = "https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json"
CIRCL_URL = "https://vulnerability.circl.lu/api"

MOCK_MODE_DEFAULT = os.getenv("CYBERLENS_MOCK_MODE", "true").lower() in ("1", "true", "yes")
CACHE_TTL_SECONDS = int(float(os.getenv("CACHE_TTL_HOURS", "6")) * 3600)
HTTP_TIMEOUT = float(os.getenv("HTTP_TIMEOUT_SECONDS", "20"))
APP_VERSION = "1.0.0"
