Decision:
Build.Logging.psm1 is the canonical logging module.

Status:
Accepted

Reason:
Centralizing all console output, file logging, and diagnostics ensures consistent formatting, avoids duplicate logging implementations, and supports deterministic build reporting.

Consequences:
- Logging.psm1 will be retired after migration.
- All modules must use Build.Logging.
- Direct Write-Host calls are prohibited outside Build.Logging.