# Audit Summary — Chunk Q44-G-0020

- **Chunk:** `Q44-G-0020` (`r44`, class `G`, `qubes-gui-daemon/qubesguidaemon/mic.py:1-343`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Ledger validation:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0020 LEDGER.tsv` -> `OK Q44-G-0020 rows=17` (exit `0`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 17 |
| `clean` | 11 |
| `lead` | 6 |
| `unreachable` | 0 |
| `not-built` | 0 |

Functions marked `lead` (6):
- `MicDeviceExtension.on_device_list_attached_mic` (`mic.py:102-120`) -> LEAD-01, LEAD-04
- `MicDeviceExtension.on_device_pre_attach_mic` (`mic.py:122-159`) -> LEAD-02
- `MicDeviceExtension.on_device_pre_detach_mic` (`mic.py:162-194`) -> LEAD-02
- `MicDeviceExtension.on_property_set` (`mic.py:205-242`) -> LEAD-01, LEAD-04
- `MicDeviceExtension.on_audio_input_request` (`mic.py:250-283`) -> LEAD-03
- `MicDeviceExtension.on_domain_shutdown` (`mic.py:336-343`) -> LEAD-04

## Leads Grouped by Confidence

### High Confidence (3)
- **LEAD Q44-G-0020-01** (`mic.py:102`, `:205-242`): Non-dom0 AudioVM controls trusted `dom0` mic state via `untrusted_qdb`, injects forged `b"1"` into `dom0` QubesDB on `audiovm` switch, and can disrupt `property-set:audiovm` / `default_audiovm` via `QubesVMError` or the missing `return` (`AttributeError` when `newvalue` is halted). *(Core QubesDB trust already in tracker `ADV:23`, unsent; `AttributeError` and `QubesVMError` disruption newly noted; also in `r43`.)*
- **LEAD Q44-G-0020-02** (`mic.py:144`, `:179`): `check_with_netvm` lets a networked AudioVM's NetVM block microphone detach/attach via `qubes.FeaturesRequest`, and unguarded `run_service_for_stdio` (no `DEVNULL`, no cap, no timeout) lets a compromised AudioVM OOM-kill or hang `qubesd`. *(NetVM hijack previously noted in `LEFTOVER-XFAM-20261217`, unsent; `run_service_for_stdio` `qubesd` OOM/hang is new; also in `r43`.)*
- **LEAD Q44-G-0020-04** (`mic.py:336`, `:102-120`, `:205-242`, `:285-291`): `on_domain_shutdown` and `audiovm=''` leave stale `/audio-input-config/<vm>=1` in `dom0` QubesDB (and `mic.py` ignores `property-reset:audiovm`), silently re-granting live microphone capture on `audiovm` re-enable/reset under **default `dom0` audio**, and falsely showing halted VMs as mic-attached. *(Default `dom0`-audio confidentiality bypass is newly documented, though `ADV:23`'s unsent `sys-audio` patch would incidentally clear the key; also in `r43`.)*

### Medium Confidence (1)
- **LEAD Q44-G-0020-03** (`mic.py:250`, `:244-248`): On `r44` only, any unprivileged default AppVM (`audiovm=dom0`, mic not attached) streaming 4-byte audio control commands causes `pacat-simple-vchan` to flood `dom0`'s `qubesdb-daemon` (unbounded `client->write_queue`) and wake single-threaded `qubesd` for domain lookup and 1–2 synchronous `qdb.read()` calls before the 10-second rate limit. *(Previously noted in `docs/audits/entry-points-2026-12-17.md:142`, unsent; `r44`-only.)*

### Low Confidence (0)
- None.
