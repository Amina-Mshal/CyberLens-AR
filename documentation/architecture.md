# Architecture

```
 Phone (Flutter)                                 Backend (FastAPI)                      Internet
 +-------------------------+   POST /analyze    +--------------------------+  HTTPS   +-----------------+
 | Camera / gallery / demo |  manufacturer,     | routes/analysis.py       |--------->| NIST NVD 2.0    |
 | ImagePreprocessor       |  model, hw, fw     | services/analyzer.py     |--------->| CISA KEV JSON   |
 | ML Kit OCR (on-device)  | -----------------> |  nvd / kev / circl       |--------->| CIRCL (fallback)|
 | LabelParser             |                    |  matcher / firmware /    |          +-----------------+
 | User confirms identity  | <----------------- |  recommendations         |
 | Dashboard / CVE / AR HUD|   AnalysisResponse | mock_provider (demo)     |
 +-------------------------+                    | database/cache.py SQLite |
                                                +--------------------------+
```
Images and OCR text never leave the phone. Only four short strings are sent.

## Pipeline
1. **Capture** (`scan_screen.dart`): camera, gallery or bundled sample.
2. **Preprocess** (`image_preprocessor.dart`): EXIF rotation, downscale, grayscale, histogram normalise, contrast (isolate).
3. **OCR** (`ocr_service.dart`): ML Kit on original *and* enhanced image; `LabelParser.score` (sum of field confidences) picks the better parse.
4. **Identify** (`label_parser.dart`): alias table for manufacturers; keyed regexes (`Model:`, `Ver:`, `FW:`); firmware lines are removed before hardware search; free-text model guesses get confidence 0.4 and a warning.
5. **Confirm** (`confirm_screen.dart`): editable fields + explicit checkbox; any edit resets the confirmation.
6. **Analyze** (`analyzer.py`): NVD keyword search -> `matcher.classify` per CVE -> enrich with KEV -> sort (confirmed first, KEV first, CVSS desc).
7. **Present**: dashboard, CVE detail, AR HUD, history.

## Matching rules (`matcher.py`)
| Result | Condition |
|---|---|
| confirmed | CPE vendor+product match, firmware given and inside an affected range / exact / wildcard, hardware revision not contradicted |
| potential | product matches but firmware missing/unparsable/no ranges, or hardware revision conflicts |
| insufficient | model + vendor only in description text, no CPE data (or CIRCL fallback) |
| excluded | product matches but firmware outside all ranges (counted, hidden) |

## AR implementation and limitation
`ar_screen.dart` draws a live `CameraPreview`, an animated corner-bracket reticle with scan line (`reticle.dart`), a floating
information panel (device, vulns, highest severity, CVSS, KEV, expandable recommendations) and a severity tag under the reticle.
Tapping either opens the report. **The overlay is screen-anchored, not 3D-anchored**: ARCore (`ar_flutter_plugin`/`arcore_flutter_plugin`)
needs a feature-point surface and offers no tracking for flat printed text; combining it with ML Kit needs native work and
was out of MVP scope. "Live re-scan" re-OCRs periodically and shows "label matched" / "different label detected".

## Privacy
No images uploaded; serial/MAC redacted before display; history stored locally in SharedPreferences (capped, can be disabled);
API keys only in backend `.env`.
