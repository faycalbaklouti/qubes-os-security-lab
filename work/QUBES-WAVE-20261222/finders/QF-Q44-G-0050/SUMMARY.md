# Audit Summary: Q44-G-0050

- **Chunk**: `Q44-G-0050` | **Tree**: `r44` | **Class**: `G` | **Lines**: 505
- **Files**:
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py` (lines 1-421, 13 functions)
  - `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py` (lines 1-84, 1 function)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)

## Function Counts (`LEDGER.tsv`)
- **Total functions**: 14
- **clean**: 9
- **lead**: 4 (`AgentAskResolution.execute`, `notify`, `handle_request`, `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:main`)
- **unreachable**: 1 (`create_default_policy`)
- **not-built**: 0

## Leads Grouped by Confidence (`FINDINGS.md`, 4 leads)

### High (1)
- `LEAD Q44-G-0050-01` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:157`): Unbounded stdout/stderr read and missing timeout in `notify()` and `AgentAskResolution.execute()` allow a compromised opt-in non-dom0 GuiVM to OOM or wedge dom0 `qrexec-policy-daemon` (new; present in `r43`).

### Medium (2)
- `LEAD Q44-G-0050-02` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:105`): Unhandled `policy.Ask` exceptions in `AgentAskResolution.execute()` / `handle_request()` drop `policy.sock` with 0 bytes, triggering `qrexec-daemon` fallback fork/exec amplification and duplicate `policy.Ask`, plus raw unsanitized `ask_response` log injection into dom0 journald (new; present in `r43`).
- `LEAD Q44-G-0050-04` (`qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:56`): Unbounded `sys.stdin.buffer.read()` before `PolicyAdmin` checks `no_payload=True` allows a compromised opt-in `admin-policy-ro` qube to OOM dom0 (new; present in `r43`).

### Low (1)
- `LEAD Q44-G-0050-03` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:76`): `AgentAskResolution.execute()` sends every system domain's name, icon, and `template_for_dispvms` flag in `params["icons"]` to a scoped non-dom0 GuiVM even when policy narrows `targets_for_ask` (partially reported in `ADV:20` H02-02 / closed PR `qubes-core-qrexec#260`; present in `r43`).
