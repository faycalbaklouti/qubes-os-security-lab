# Audit Summary: Q44-G-0075

- **Chunk:** `Q44-G-0075` (`r44`, class `G`, 108 lines, 3 functions)
- **Files audited:**
  - `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USB` (lines 1-16, `<script-main>` 2-16)
  - `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach` (lines 1-20, `<script-main>` 2-20)
  - `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBDetach` (lines 1-72, `<script-main>` 2-72)
- **Comparison tree (`r43`):** All three target scripts are byte-identical in `r43` and `r44`.
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (thinking: `xhigh`, per `lane.conf`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0075 LEDGER.tsv` -> `OK Q44-G-0075 rows=3` (exit `0`)

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions | 3 |
| clean | 2 |
| lead | 1 |
| unreachable | 0 |
| not-built | 0 |

## Leads Grouped by Confidence

### High confidence (0)
- None.

### Medium confidence (1)
- `Q44-G-0075-01` | `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach:16` | Unbounded `wait "$!"` on backgrounded `qrexec-client-vm` / `usb-import` handshake enables a compromised `sys-usb` (`USBVM`) to stall `qubes.USBAttach` indefinitely and, when any running qube has an `AUTO` USB assignment re-triggered via QubesDB `on_qdb_change`, exhaust `dom0` `xen_gntalloc` grant pages (~31 calls) or frontend/stubdom `qrexec-agent` `MAX_FDS` slots (~128 calls). New finding; identically present in `r43`.

### Low confidence (0)
- None.

## Prior-Tracked Non-Lead Notes
- `qubes.USBDetach:61` (`if ! port_status=$(grep ...); then status=$?` masking grep failure with exit 0) and missing local busid/domain/port validation in the unused 2-arg frontend branch were previously recorded in `ADV:13-LOW-u2f-proxy-and-usb-proxy` and `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide` (patched in `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`) and do not cross a Qubes trust boundary under defaults.
