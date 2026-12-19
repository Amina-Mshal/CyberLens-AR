"""Tiny SQLite key/value cache with TTL (avoids hammering NVD / CISA)."""
import json
import sqlite3
import time
from typing import Any, Optional

import config


def _conn() -> sqlite3.Connection:
    config.CACHE_DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    c = sqlite3.connect(config.CACHE_DB_PATH)
    c.execute("CREATE TABLE IF NOT EXISTS cache (k TEXT PRIMARY KEY, v TEXT NOT NULL, ts REAL NOT NULL)")
    return c


def get(key: str, ttl: Optional[int] = None) -> Optional[Any]:
    ttl = config.CACHE_TTL_SECONDS if ttl is None else ttl
    with _conn() as c:
        row = c.execute("SELECT v, ts FROM cache WHERE k=?", (key,)).fetchone()
    if row and time.time() - row[1] < ttl:
        return json.loads(row[0])
    return None


def get_stale(key: str) -> Optional[Any]:
    """Return a cached value regardless of age (used as offline fallback)."""
    with _conn() as c:
        row = c.execute("SELECT v FROM cache WHERE k=?", (key,)).fetchone()
    return json.loads(row[0]) if row else None


def put(key: str, value: Any) -> None:
    with _conn() as c:
        c.execute("INSERT OR REPLACE INTO cache (k, v, ts) VALUES (?,?,?)", (key, json.dumps(value), time.time()))
