# Audit Summary: Q44-G-0030

- **Chunk:** `Q44-G-0030` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1-879`, tree `r44`, class `G`, 879 lines)
- **Model run:** `ai-gateway / gemini/gemini-4-neon` (reasoning `xhigh`)
- **r43 comparison:** Lines `1-879` of `qubes-core-qrexec/daemon/qrexec-daemon.c` are identical in `r43` and `r44`; all leads affect both trees.

## Function Counts (`LEDGER.tsv`)
- **Total functions:** 23
- **clean:** 18
- **lead:** 5 (`handle_agent_hello`, `init`, `allocate_vchan_port`, `handle_cmdline_body_from_client`, `reap_children` - representing 4 distinct leads in `FINDINGS.md`, where Lead 01 spans both `handle_agent_hello` and `init`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 4 leads)

### High Confidence (3)
1. **`Q44-G-0030-01` (NEW)** - `qubes-core-qrexec/daemon/qrexec-daemon.c:241` (`handle_agent_hello` & `init`): Untimed blocking `libvchan_recv`/`libvchan_send` during `MSG_HELLO` plus unbounded parent pipe `poll` loop bypass `QREXEC_STARTUP_TIMEOUT` (`vm.qrexec_timeout`), allowing a compromised guest to wedge dom0 `qubesd`'s `QubesVM.start()` and `self.startup_lock` indefinitely. Cross-repo variants confirmed in `qrexec-daemon-common.c:handle_agent_handshake` and `qrexec-agent-data.c:handle_handshake`.
2. **`Q44-G-0030-02` (ALREADY REPORTED: `#11331` / PR `#256`, unmerged)** - `qubes-core-qrexec/daemon/qrexec-daemon.c:612` (`handle_cmdline_body_from_client`): Unmatched `MSG_SERVICE_CONNECT` logs `policy_pending[i].params.ident` instead of `buf` after loop exit (`i == policy_pending_max + 1`), causing an out-of-bounds read at `policy_pending[256]` into adjacent `.bss` (`used_vchan_ports`) when all 256 slots are active.
3. **`Q44-G-0030-03` (ALREADY REPORTED: split from `#11331` / PR `#256`, unmerged)** - `qubes-core-qrexec/daemon/qrexec-daemon.c:822` (`reap_children`): `if (!WIFEXITED(status)) continue;` skips cleanup for signal-terminated (`WIFSIGNALED`) policy children after `waitpid` has reaped them, permanently leaking `policy_pending` slots and omitting `MSG_SERVICE_REFUSED`.

### Medium Confidence (1)
4. **`Q44-G-0030-04` (NEW)** - `qubes-core-qrexec/daemon/qrexec-daemon.c:479` (`allocate_vchan_port`): All peer qubes sharing the same domid-ordering parity compete for a single 128-port pool (`step = 2` over `used_vchan_ports[256]`) with no per-source quota, letting one compromised peer with an allowed service to a shared target VM (e.g., TemplateVM -> `sys-net`/`sys-whonix` `qubes.UpdatesProxy`, or AppVM -> `vault` `qubes.Gpg2`) exhaust ports and deny qrexec access for all other qubes of the same parity.

### Low Confidence (0)
- None.

## Ledger Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0030 LEDGER.tsv`: `OK Q44-G-0030 rows=23` (exit `0`).
