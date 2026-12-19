# REST API (interactive docs at `/docs`)

| Method | Path | Purpose |
|---|---|---|
| GET | `/api/v1/health` | status, default mode, whether an NVD key is configured |
| POST | `/api/v1/identify` | parse raw OCR text (serial/MAC detected then discarded) |
| POST | `/api/v1/analyze` | vulnerability analysis for a confirmed device |
| GET | `/api/v1/demo/devices` | fictional demo devices |

## POST /api/v1/analyze
Request:
```json
{"manufacturer":"AcmeNet","model":"AX-3000","hardware_version":"1.2","firmware_version":"1.3.0","use_mock":true}
```
`use_mock`: `true` demo data, `false` live, omitted = server default (`CYBERLENS_MOCK_MODE`).

Response (abridged):
```json
{"mode":"demo","analysis_complete":true,
 "sources":[{"name":"Bundled demo data","ok":true,"detail":"..."}],
 "summary":{"total":2,"confirmed":2,"potential":0,"insufficient":0,"excluded_not_affected":0,
            "highest_severity":"Critical","max_cvss":9.8,"kev_count":1},
 "vulnerabilities":[{"cve_id":"DEMO-2025-0001","severity":"Critical","cvss_score":9.8,"in_kev":true,
                     "match_type":"confirmed","match_reason":"...","remediation":"...","references":["..."],"is_demo":true}],
 "firmware":{"detected_version":"1.3.0","latest_version":"1.4.2","update_available":true,"status":"update_available","note":"..."},
 "recommendations":[{"priority":"urgent","title":"...","detail":"...","basis":"CISA KEV"}],
 "disclaimers":["..."],"generated_at":"2026-..."}
```
Errors: `422` invalid body; `500` `{error,detail}` (no stack traces). Upstream failures are NOT errors: they appear as
`sources[].ok=false` with `analysis_complete=false`.
Environment: `NVD_API_KEY`, `CYBERLENS_MOCK_MODE`, `CACHE_TTL_HOURS`, `HTTP_TIMEOUT_SECONDS`.
