# QUBES-HARNESS-BATCH5 Summary

Verified all 12 Batch 5 leads across `qubes-core-qrexec` (`r44@b36b251`, `r43@205db68`) and `qubes-core-admin` (`r44@f4313e5`, `r43@d092db8`) using deterministic, defensive, source-bound C (`-Wall -Wextra -fsanitize=address,undefined`) and Python harnesses strictly under `<lanes>/QUBES-HARNESS-BATCH5/work/` with zero edits to `<lanes>/qubeswave/trees/` and zero live Qubes/SSH contact.

## Verdict Totals
- **11/12 `reproduced-harness`** (net-new leads reproduced directly against pinned `r44` source; `#10` includes a documented partial overlap on `Q44-G-0031-01`).
- **0 `refuted`** (all 12/12 leads reproduced their claimed code behavior at the harness tier).
- **1 `duplicate`** (also harness-confirmed on both `r44` and `r43`, still unfixed upstream):
  - `#2 Q44-G-0108-01` (`qubes/ext/admin.py:81` `tag-created-vm-with` and `set-created-guivm` missing from `PROHIBITED_FEATURES`): previously tracked in `QubesOS/qubes-issues#11317` (closed), `QubesOS/qubes-core-admin#1010` (closed PR), `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`, `RETRACTED-03`, and `advisories/WORKAROUNDS.md:532-556`.
- **Partial overlap annotated inside net-new lead**:
  - `#10 Q44-G-0030-01` + `Q44-G-0031-01`: `Q44-G-0030-01` (`handle_agent_hello()` blocking past `QREXEC_STARTUP_TIMEOUT`) is net-new; `Q44-G-0031-01` (`handle_agent_restart()` clearing `policy_pending[]` without killing policy children) was previously noted in `ADV:25-LOW-qvm-template-u2f-and-defense-in-depth.md:199` and `h01-qrexec-c-result.json` for stale-ident reuse/OOB read rather than dom0 process/FD exhaustion.

## Key `r43` Parity Findings
- **Affected in both `r44` and `r43` (11/12 leads):** Leads `#1`, `#2`, `#3`, `#4`, `#5`, `#6`, `#8`, `#9`, `#10`, `#11`, and `#12`.
  - Notable delta on `#11b` (`policy.RegisterArgument`): both `r43` and `r44` lack count/file/log bounds, but `r44` increased `MAX_ARGUMENT_LEN` from `64` bytes (`r43`) to `65000` bytes (`r44`), yielding a 1,015x per-call amplification (`20` calls produce `1.30 MB` policy + `1.30 MB` log and `0.57 s` per `FilePolicy` reload in `r44` vs `2.04 KB` / `0.0008 s` in `r43`).
  - Notable delta on `#8`: both `r43` and `r44` accept `/`, `:`, `@` feature keys via `qubes.FeaturesRequest` and reject them in `AbstractQubesAPI.__init__` (`ProtocolError`); `r44` additionally added `qubes.api.admin._validate_feature_name`.
- **`r44`-only (1/12 leads):** `#7 Q44-G-0132-03` (`DispVM.__init__` cloning `allowed_reboots` onto `auto_cleanup=True` and crashing `Qubes.load()` on `qubes.xml` reload) does not affect `r43` because `r43` `DispVM` has no `allowed_reboots` property.

## Highest-Priority Net-New Findings for Follow-Up
1. **`#1 Q44-G-0045-02` (`qubes-core-qrexec`)**: Highest security impact in Batch 5 (`sec`, opt-in `!include-service` delegation). Unvalidated `:` in `user=` passes `PolicyAdmin` (`policy.include.Replace`) and `FilePolicy`, and splits in `libqrexec/exec.c:parse_qubes_rpc_command()` into the legacy shell execution branch (`service_descriptor == NULL`).
2. **`#7 Q44-G-0132-03` (`qubes-core-admin`, `r44`-only)**: Deterministic persistent `qubesd` reload crash (`QubesPropertyValueError`) whenever an unnamed disposable is created from a disposable template with `allowed_reboots != 0`.
3. **`#5 Q44-G-0113-03` & `#4 Q44-G-0044-02` (default-install `sec`/hardening)**: Default policy allows any StandaloneVM/TemplateVM to trigger `WindowsFeatures` (`stubdom-qrexec`, `audio-model=ich6`, `timezone=localtime`, `maxmem=0`, `qrexec_timeout=6000`), and allows any non-`anon-vm` qube to probe disposable-template name/UUID existence via `qubes.GetDate`.
4. **`#3 Q44-G-0108-03`, `#8`, `#9`, `#10`, `#11`, `#12`, `#6`**: Deterministic policy-filter bypass/drop on `domain-delete`, Admin API feature-key poisoning, dom0 `qubesd`/`qrexec-daemon`/`qrexec-policy-daemon` OOM/deadlock/FD-leak DoS bugs, and preload/device-agent state leaks.

## Artifacts
- `RESULTS.md`: Full per-lead verification table and verbatim decisive output.
- `STATUS`: `done: 11/12 reproduced-harness, 0 refuted, 1 duplicate`.
- `work/`: 14 reproducible harness scripts/C sources (`h01`..`h12`), 4 ASan/UBSan binaries (`h01_exec_parse_{r44,r43}`, `h10_qrexec_daemon_{r44,r43}`), and 12 raw `.log` files (`lead01`..`lead12`).
