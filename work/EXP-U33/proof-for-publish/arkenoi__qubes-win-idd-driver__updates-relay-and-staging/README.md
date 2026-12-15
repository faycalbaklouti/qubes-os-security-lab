# Live 3-arm proof: `arkenoi/qubes-win-idd-driver` updates-relay allowlist bypass and `guest_run_ps` staging

- **Upstream commit:** `ad7da1c68d9053bb05c8de659146a535645b738f` (QWT-NG `v4.3.49-agent4d1cd03`)
- **Environment:** Bare-metal Qubes OS 4.3.2 (`xen_version 4.19.6`, `qubes-core-dom0-4.3.53-1.fc41`, `KSM off`), Windows 11 Enterprise Evaluation Build `26300.9457` with QWT-NG `4.3.49` and `Qubes Idd` `4.3.49.1719` (`1024x768 OK`). Shared-host qube names mapped in the trace (`e2e-u33-qwtng` -> `win11-qwtng`).
- **Stock relay binary:** `C:\Program Files\Qubes Tools\bin\qubes-updates-relay.exe` (SHA-256 `f13ebc24da702681776592747dfcc7be4326ae0d912e65ad5a9012a13ca83f4f`)
- **Fixed relay binary:** compiled inside the guest from patched `guest/qubes-updates-relay.cs` with in-box `.NET 4 csc.exe` (SHA-256 `af264c9bddb8a4711f3173979c089884e1c40f99f7f5a414ef8d992c9340f667`, `--selftest` 18/18 PASS)

## Three-arm result

| Case | Arm 1 (Stock `4.3.49`) | Arm 2 (Patched) | Arm 3 (Reverted stock) |
|---|---|---|---|
| `GET http://evil.invalid/path` | `403 Forbidden` | `403 Forbidden` | `403 Forbidden` |
| `GET http://windowsupdate.com:80@evil.invalid/exfil` | Allowed (spawned `qubes.UpdatesProxy` channel) | `403 Forbidden` (`DENY host=(unparsed)`) | Allowed (spawned `qubes.UpdatesProxy` channel) |
| `GET http://evil.invalid?.windowsupdate.com` | Allowed (spawned `qubes.UpdatesProxy` channel) | `403 Forbidden` (`DENY host=evil.invalid`) | Allowed (spawned `qubes.UpdatesProxy` channel) |
| `GET http://evil.invalid#.windowsupdate.com` | Allowed (spawned `qubes.UpdatesProxy` channel) | `403 Forbidden` (`DENY host=evil.invalid`) | Allowed (spawned `qubes.UpdatesProxy` channel) |
| `GET http://download.windowsupdate.com/msdownload/update.cab` | Allowed | Allowed | Allowed |

## Must-keep-working checks

- Built-in `qubes-updates-relay-fixed.exe --selftest`: 18/18 PASS (large 20 MiB stream spill, chunked framing, HEAD/204 handling, U5 PID lookup under churn, U6 service TTL cache).
- Legitimate Windows Update URL (`http://download.windowsupdate.com/msdownload/update.cab`): admitted by allowlist and routed to channel open.
- `guest_run_ps` protected staging directory ACL (`NT AUTHORITY\SYSTEM:FullControl`, `BUILTIN\Administrators:FullControl`, inheritance disabled): verified live inside `win11-qwtng` (`STAGE_OUT=STAGED_OK`).
- `Qubes Idd` display device (`ROOT\DISPLAY\0000`, `4.3.49.1719`, `1024x768`) and QWT-NG services (`QdbDaemon`, `QubesGuiWatchdog`, `QwtngNetSetup`, `xenagent`, `xencons_monitor`): all `OK`/`Running`.

## Not covered

`perf2bm` test qubes have no internet uplink, so `qubes.UpdatesProxy` channel open timed out (`relay never connected back`) after the allowlist admitted a request; this cleanly distinguishes allowlist-denied (`403 Forbidden` in <10 ms, zero `CHAN` lines) from allowlist-admitted (`CHAN token=...` spawned).
