# Audit Summary - Chunk Q43-D-0034

- **Chunk:** `Q43-D-0034` (`tree: r43`, `class: R43D`)
- **Target file:** `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:1-833` (commit `ae8b603`, v4.3.8)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (thinking: `xhigh`)

## Function Counts (`LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions | 39 |
| `clean` | 24 |
| `lead` | 11 |
| `unreachable` | 4 |
| `not-built` | 0 |

Notes:
- The 4 `unreachable` entries (`DescriptionOverrider.description`, `DeviceInfo.__init__`, `DeviceInfo.frontend_domain`, legacy `get_assigned_devices` at lines 91-92) reside in the `except ImportError:` legacy device-API fallback, which is not executed on Qubes OS R4.3 where `qubes.device_protocol` is present.
- The 11 `lead`-verdict functions map to 5 distinct security leads documented in `FINDINGS.md`.

## Leads Grouped by Confidence (`FINDINGS.md`: 5 leads)

### High confidence (5)
1. **LEAD Q43-D-0034-01** (`core3ext.py:698`, `:490`, `:766`) - Compromised frontend holding `qubes.USBAttach` keeps `qubes.USB+<port_id>` qrexec `allow,user=root` policy open indefinitely (post-detach re-attachment, future cross-device port hijacking, unbounded `qubesd` stdio OOM, and R4.3 reboot-persistent `/etc/qubes-rpc/policy/qubes.USB+<port_id>` survival). **NEW**; live/restart impact remains in `r44`, reboot persistence is R4.3-specific.
2. **LEAD Q43-D-0034-02** (`core3ext.py:362`, `:588`, `:639`, `:688`) - Any compromised AppVM can spoof `/qubes-usb-devices/<id>/connected-to` to forge USB attachments on arbitrary victim qubes (`dom0`/`vault`), fire fake `device-attach:usb`/`device-detach:usb` events/notifications, and poison victim `get_attached_devices()`. **NEW**; present in both `r43` and `r44`.
3. **LEAD Q43-D-0034-03** (`core3ext.py:244`, `:324`) - Malformed `/qubes-usb-devices/<id>/interfaces` maps non-hex bytes to `_` via `_sanitize()`, raising unhandled `ProtocolError` in `DeviceInterface()`; combined with Lead 02 any AppVM can brick USB attach/detach/listing on any victim qube, and `sys-usb` breaks `qvm-usb list`/`qvm-start`. Partially reported for `sys-usb` only (`qubes-issues#11339` / open PR `#66`); cross-qube AppVM -> victim bricking is **NEW**; unfixed in `r43` and `r44`.
4. **LEAD Q43-D-0034-04** (`core3ext.py:666`) - `on_device_get_usb` omits `usb_device_re`, QubesDB trailing `/`, and `untrusted_qdb`/`AdminVM` checks, allowing prefix-matched phantom devices (`1-1` matching `1-10`/`1-1_2`), unvalidated `qubes.USB+<port_id>` policy filenames in R4.3, and system-wide qrexec policy deny-all DoS in R4.4 from a compromised GuiVM passing uppercase `port_id` to `allow_usb_service`. Prefix/validation patch existed locally in `p5-ipc-userspace` (never submitted upstream); R4.4 system-wide qrexec DoS is **NEW**; unfixed in `r43` and `r44`.
5. **LEAD Q43-D-0034-05** (`core3ext.py:121`, `:324`) - `USBDevice.safe_chars` and `_sanitize` decode `\xHH` and allow `<`, `>`, `&`, `"`, `'` into `dom0` UI descriptions, enabling zero-click Pango markup and clickable hyperlink injection from any AppVM. **Already reported** (`historical-qsb-gap-components.md` Finding 02, consumer PR `qubes-desktop-linux-manager#366` / `qubes-issues#11384`), still unfixed in `core3ext.py` in `r43` and `r44`.

### Medium confidence (0)
- None.

### Low confidence (0)
- None.
