import os, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))
os.environ["CYBERLENS_CACHE_DB"] = str(ROOT / "tests" / ".test_cache.sqlite3")
os.environ["CYBERLENS_MOCK_MODE"] = "true"
