"""Small, dependency-free firmware version helpers."""
import re
from typing import Optional, Tuple

_NUM = re.compile(r"\d+(?:\.\d+)*")


def parse_version(value: Optional[str]) -> Optional[Tuple[int, ...]]:
    """'V3.15.3 Build 2019' -> (3, 15, 3). Returns None if no number is found."""
    if not value:
        return None
    m = _NUM.search(value)
    if not m:
        return None
    return tuple(int(p) for p in m.group(0).split("."))


def compare(a: Tuple[int, ...], b: Tuple[int, ...]) -> int:
    n = max(len(a), len(b))
    a2, b2 = a + (0,) * (n - len(a)), b + (0,) * (n - len(b))
    return (a2 > b2) - (a2 < b2)


def in_range(version, start_inc=None, start_exc=None, end_inc=None, end_exc=None) -> bool:
    """version and bounds are strings; unparsable bounds are ignored only if absent."""
    v = parse_version(version)
    if v is None:
        return False
    checks = [(start_inc, lambda c: c >= 0), (start_exc, lambda c: c > 0),
              (end_inc, lambda c: c <= 0), (end_exc, lambda c: c < 0)]
    for bound, ok in checks:
        if bound is None:
            continue
        b = parse_version(bound)
        if b is None or not ok(compare(v, b)):
            return False
    return True


def norm(s: Optional[str]) -> str:
    """Lower-case alphanumerics only: 'TP-Link' -> 'tplink', 'Archer C7' -> 'archerc7'."""
    return re.sub(r"[^a-z0-9]", "", (s or "").lower())
