# Audit Summary: Chunk Q43-D-0030

- **Chunk:** `Q43-D-0030` (`tree: r43`, `class: R43D`, `192` lines)
- **Files audited:**
  - `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:1-151`
  - `qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession:1-41`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0030 LEDGER.tsv` -> `OK Q43-D-0030 rows=4` (exit `0`)

## Function Counts (`LEDGER.tsv`)
- **Total functions:** 4
- **clean:** 2 (`policy.RegisterArgument:die`, `policy.RegisterArgument:_lock`)
- **lead:** 2 (`policy.RegisterArgument:main`, `qubes.WaitForSession:<script-main>`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 3 leads total)

### High confidence (2)
1. **`LEAD Q43-D-0030-03`** — `qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession:30` (**NEW**, default Qubes OS 4.3.2 config, `r43`-specific; removed in `r44`): Unbounded `while true; sleep 0.5` polling loop with path-only socket check `[ -e "$qrexec_id_sock" ]` is reachable from any untrusted qube via default-allowed `qubes.WindowIconUpdater` (`wait-for-session=1`) whenever `/run/qubes/guid-running.<domid>` is absent (headless/non-dom0-GuiVM qubes, or any AppVM after exiting its own `qubes-guid` via `xside.c:4120,5083`). Combined with `MSG_CONNECTION_TERMINATED` and rapid control-vchan reconnect (`handle_agent_restart()`), this bypasses `MAX_CLIENTS = 256` and accumulates unbounded persistent dom0 processes and fork storms inside `qubesd.service`'s shared cgroup.
2. **`LEAD Q43-D-0030-01`** — `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:99` (**DUPLICATE** of open, unmerged `QubesOS/qubes-issues#11378` / `QubesOS/qubes-core-qrexec#262`; still present in both `r43` and `r44`): Unvalidated `QREXEC_SERVICE_ARGUMENT` (such as a service name containing `+` or empty string) written raw into `/etc/qubes/policy.d/60-registered-arguments.policy` breaks all dom0 qrexec policy loading with `PolicySyntaxError` under a wildcard `policy.RegisterArgument *` policy rule.

### Medium confidence (1)
1. **`LEAD Q43-D-0030-02`** — `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:130` (**NEW**, opt-in U2F/CTAP single-service rule; present in `r43` and amplified ~1000x in `r44` where `MAX_ARGUMENT_LEN = 65000`): Unbounded, non-atomic appends to `/etc/qubes/policy.d/60-registered-arguments.policy` and unrotated `/var/log/qubes/policy-register.log` allow a compromised `sys-usb` under the official single-service rule (`policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow,target=dom0`) to exhaust dom0 disk space, grow `qrexec-policy-daemon` RAM persistently, degrade qrexec policy evaluation latency across all qubes, and risk partial-line `PolicySyntaxError` truncation on `ENOSPC`.

### Low confidence (0)
- None.
