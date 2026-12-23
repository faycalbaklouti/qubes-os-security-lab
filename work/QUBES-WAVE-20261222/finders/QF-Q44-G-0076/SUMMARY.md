# Audit Summary — Chunk Q44-G-0076

- **Chunk:** `Q44-G-0076` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:1-799`, tree `r44`, class `G`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0076 LEDGER.tsv` -> `OK Q44-G-0076 rows=39` (exit 0)

## Exact Function Counts
- **Total functions/blocks:** 39
- **clean:** 28
- **lead:** 7 (mapping to 4 distinct leads in `FINDINGS.md`)
- **unreachable:** 4 (`DescriptionOverrider.description`, `DeviceInfo.__init__`, `DeviceInfo.frontend_domain`, and `get_assigned_devices` in the `except ImportError:` legacy fallback at lines 49-91, never defined on `r44` where `qubes.device_protocol` is present)
- **not-built:** 0

## Leads Grouped by Confidence (4 total)

### High (3)
1. **LEAD Q44-G-0076-01** (`core3ext.py:496`, `allow_usb_service`, `on_device_attach_usb`, `on_device_detach_usb`) — **New (r44 + r43):** Compromised frontend qube (or HVM stubdomain) holds `qubes.USBAttach` open indefinitely to keep the `qubes.USB +<port_id> <source> <target> allow user=root` qrexec policy active after detach, allowing unauthorized re-attach and silent hijacking of future sensitive USB devices plugged into the same physical port (and permanently orphaned across restarts/reboots if `qubesd` is killed/OOMed).
2. **LEAD Q44-G-0076-02** (`core3ext.py:638`, `on_device_get_usb`, `allow_usb_service`, `on_device_attach_usb`) — **New host-wide DoS on r44 (`on_device_get_usb` bug on r44 + r43):** `on_device_get_usb` omits `usb_device_re` validation and trailing `"/"` prefix matching, allowing a scoped `admin-local-rwx` caller (e.g., `sys-gui*` or limited management VM) to pass an uppercase `port_id` (such as `"A"`) into `allow_usb_service`, writing `/run/qubes/policy.d/50-usb-proxy-A-<uuid>.policy` and causing `qrexec-policy-daemon` (`filter_filepaths`) to deny every qrexec call host-wide with `AccessDenied`.
3. **LEAD Q44-G-0076-03** (`core3ext.py:245`, `_load_interfaces_from_qubesdb`, `_sanitize`, `attachment`) — **Partial duplicate of `#11339`/PR `#66` + new gaps (r44 + r43):** Any running unprivileged AppVM can combine spoofed `connected-to = "<victim>"` (including `dom0` or `vault`) with non-hex `/interfaces` to crash `admin.vm.device.usb.Attached` on every victim VM via unhandled `ProtocolError`; colon-only `b":::"` yields `self._interfaces = []` (still unfixed even by PR #66, bypassing `devices_denied` `u******`/`?******`); and 13-hex tokens like `b"080650b000000"` deserialize via `from_str_bulk` into a spoofed `Block Device` (`b000000`).

### Medium (1)
4. **LEAD Q44-G-0076-04** (`core3ext.py:714`, `on_device_attach_usb`, `on_device_detach_usb`, `attachment`) — **New for `core3ext.py` (r44 + r43):** Both `on_device_attach_usb` and `on_device_detach_usb` await `run_service_for_stdio` (`p.communicate()`) with no timeout and unbounded stdout/stderr buffering in `qubesd`, allowing a compromised frontend VM, `sys-usb`, or attachment-spoofing AppVM to hang detach or OOM-kill `qubesd` in dom0 (which also skips `allow_usb_service`'s `finally: os.unlink(path)` and permanently orphans the `qubes.USB` allow rule).

### Low (0)
- None.
