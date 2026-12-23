# Audit Summary — Chunk Q44-G-0137

- **Chunk:** `Q44-G-0137` (`r44`, class `G`, `qubes-core-admin/qubes/vm/qubesvm.py:2108-2844`, 737 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0137 LEDGER.tsv` -> `OK Q44-G-0137 rows=26` (exit 0)

## Exact Function Counts (`LEDGER.tsv`)
- **Total functions:** 26
- **clean:** 19
- **lead:** 7 (`QubesVM.suspend`, `QubesVM.resume`, `QubesVM.run_service`, `QubesVM.run_service_for_stdio`, `QubesVM.run`, `QubesVM.run_for_stdio`, `QubesVM.get_default_user`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md` — 4 leads covering 7 functions)

### High confidence (2)
1. **Q44-G-0137-01** (`qubes-core-admin/qubes/vm/qubesvm.py:2327`, also `:2375`): Unbounded guest stdout/stderr buffering in `run_service_for_stdio` and `run_for_stdio` enables dom0 `qubesd` OOM DoS across default callers (suspend/resume, USB attach/detach, disk resize, PCI detach, preload, uplink wait, mic, appmenus), and `asyncio.wait_for` timeouts leak live `qrexec-client` subprocesses and vchan ports. Also present in `r43`.
2. **Q44-G-0137-02** (`qubes-core-admin/qubes/vm/qubesvm.py:2152`, also `:2210`): Guest disconnecting `qrexec-agent` causes `qrexec-daemon` to unlink `/var/run/qubes/qrexec.<name>`, raising uncaught `QubesVMError` in `suspend()` before `pMSuspendForDuration()`/`pause()` (preventing VM suspend and failing `internal.SuspendPre`) and in `resume()` before `domain-resumed` (skipping post-resume handlers like USB auto-attach). Also present in `r43`.

### Medium confidence (2)
3. **Q44-G-0137-03** (`qubes-core-admin/qubes/vm/qubesvm.py:2832`, also `:2317`, `:2367`): Unvalidated `boot-mode.default-user.<bootmode>` feature returned by `get_default_user()` (settable by StandaloneVM/TemplateVM via `qubes.FeaturesRequest` or delegated `admin.vm.feature.Set`, bypassing `on_property_pre_set_default_user`) combined with missing `"--"` in `run_service()`/`run()` enables CLI option injection into dom0 `qrexec-client` (exit-0 usage spoofing on `-h`/`-x`, exit-1 breakage on `-l`/`-d`/`-p`; dom0 `-l` RCE blocked by `optind >= argc`). Also present in `r43`.
4. **Q44-G-0137-04** (`qubes-core-admin/qubes/vm/qubesvm.py:2172`): Unbounded `change_libvirt_state(event="PMSUSPENDED")` wait (`timeout=None`) added in `r44` `suspend()` is never resolved by `_domain_stopped_coro` if the guest stops or ignores S3, risking an indefinite hang of `vm.suspend()` and `internal.SuspendPre` (subject to libvirt `libxlDomainPMSuspendForDuration` synchronous vs asynchronous behavior). Not present in `r43`.

### Low confidence (0)
- None.
