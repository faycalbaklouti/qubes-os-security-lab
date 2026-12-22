# Summary: `XEN-S3-S6-S7-GATES-20261222`

Closed all three live verification gates (`S3`, `S6`, `S7`) from `R/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md` on `aws` (`xenlab`, host KSM=`0`, dom0 KSM=`0`, QEMU `mem-merge=off`) across unmodified `xen44 release` (Xen 4.22.0) and unmodified `xen43 release` (Xen 4.19.6). No upstream fix patches and no public prose were written, and nothing was pushed, posted, mailed, or queued.

## Gate Results

| Gate | Verdict | Key Live Finding | Logs |
|---|---|---|---|
| `S3` | **VERIFIED** | `S3(a)` `vlapic_ipi()` `WARN()` (`vlapic.c:511` r44/r43): 0 WARNs on stock Intel VMX (`APIC MMIO access virtualisation` on), **12/12 unthrottled full `Xen WARN` dumps** (~70 lines, ~7.3 KiB each; `xl dmesg` ring wrapped) from an unprivileged HVM64 guest under production `NDEBUG` release defaults (`loglvl=info/info guest_loglvl=none/warning`) when xAPIC is emulated (`-vmx-apicv-xapic,-vmx-apicv-register,-vmx-apicv-vid,-vmx-apicv-x2apic`) on both `xen44` and `xen43`. `S3(b)` compat `XENMEM_exchange` `printk()` (`compat/memory.c:193` r44/r43): `pv32pae` skips (`CONFIG_PV32=n`), **unprivileged `hvm32pae`** triggers **15/15 unthrottled lines (1.00 line/call)** returning `-E2BIG` under production release defaults on both `xen44` and `xen43`. | `logs/S3-00-capacity-and-env.log`, `logs/S3-01-controls-xen44.log`, `logs/S3-compat-xen44-rel.log`, `logs/S3-vlapic-xen44-intel-apicv.log`, `logs/S3-vlapic-compat-xen44-noapicv.log`, `logs/S3-vlapic-compat-xen43-noapicv.log`, `logs/S3-serial-xen44-noapicv.log`, `logs/S3-serial-xen43-noapicv.log` |
| `S6` | **VERIFIED** | Live unmodified `xenstored` + real PV64 XTF domains on `xen44` and `xen43`: committing Domain A's in-flight transaction after Domain B is destroyed succeeds (`OK`, no `EAGAIN`) and writes Domain B's stale `r<domB>` permission directly to the live DB via `finalize_transaction()` (`transaction.c:406-410` r44; `:404-408` r43) with `XS_PERM_IGNORE=0` and a post-death `hdr.generation` (`6737 > 6734` on `xen44`; `705 > 702` on `xen43`). On `xen44`, this visibly resurrects `r<domB>` in `xenstore-ls -p` after `domain_tree_remove_sub()` stripped it (normal-use control `s6ctrl` stayed clean `(n15)`). Subsequent non-tx write via `write_node_raw()` flipped `XS_PERM_IGNORE` to `1`. Live hypervisor domid reuse by Domain C is prevented on Qubes-patched Xen by Qubes patch 1011 (`xl create` assigns monotonic domids; `xc_domain_create` with explicit dead domid returns `-1 EEXIST` on `xen44`), so full cross-domain `XS_READ` via reused domid requires upstream Xen without patch 1011. | `logs/S6-xen44-rel.log`, `logs/S6-xen43-rel.log` |
| `S7` | **VERIFIED** | Live unmodified `xenstored` + unprivileged PV64 XTF domain on `xen44` and `xen43` with stock quotas (`nodes=1000`, `memory=2.5 MiB`, `transactions=10`, `transaction-nodes=1024`): single-tx missing-node reads **are** capped by `ACC_TRANSNODES=1024` (`ENOSPC` at 1,022 on `xen44` / 1,023 on `xen43`), but missing-node `accessed_node` + `trans_name` records are **never charged to `ACC_MEM`**. Using 5 bounded concurrent transactions × 1,000 × 1,900-byte missing paths (5,000 records), one unprivileged guest grew `xenstored` `VmRSS` by `+9,340 kB` (`xen44`) / `+9,348 kB` (`xen43`) and live `talloc` (`memreport`) by **`+9.48 MiB` (`+9,941,858 B`, `3.79x` hard `ACC_MEM` quota)** while `xenstore-control quota` reported only `+778 B` (`1,784 B` total, `0.068%` of hard quota) and logged 0 quota warnings. Normal-use controls reading existing nodes or writing new nodes charged `ACC_MEM` (`+68.9 KiB` / `+26.2 KiB`) and hit `ENOSPC` at the expected quotas. | `logs/S7-xen44-rel.log`, `logs/S7-xen43-rel.log` |

## Artifacts (`R/XEN-S3-S6-S7-GATES-20261222/` on `aws`)

- `RESULTS.md`: full gate verdicts, versions, KSM=`0`, exact commands, decisive verbatim output, controls, and honest evidence tiers.
- `SUMMARY.md`: this summary and model provenance.
- `STATUS`: final one-line status (`done: 3 verified, 0 not-reproduced, 0 blocked`).
- `scripts/`: XTF test sources (`s3-compat-xchg/`, `s3-vlapic-warn/`, `s6-xs-peer/`, `s7-xs-quota/`), `s6_domid_check.c`, and runners (`run_s3_noapicv.sh`, `s6_run.sh`, `s7_run.sh`).
- `logs/`: verbatim logs for every control and verification run on `xen44 release` and `xen43 release`, including raw serial captures for `S3`.

## Cleanup

- Stopped and deleted overlays for all VMs (`S3S6S7-x44rel`, `S3S6S7-x43rel`, `S3S6S7-xen44-noapicv`, `S3S6S7-xen43-noapicv`).
- Verified `xenlab list --running` shows `running 0/8` (`ksm/run 0`) and `pgrep -af S3S6S7` returns no processes.

## Model Provenance (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XEN-S3-S6-S7-GATES-20261222--/2026-12-22T18-30-27-751Z_01a29f04-e4a7-765a-8c82-29e79399edb2.jsonl`.
- Steps and models (from transcript assistant messages):
  - Initial refused/declined attempts: `ai-gateway/gemini/gemini-4-neon` (4 `stop` messages before fallback).
  - Source inspection (`REPORTS.md`, `PLAN.tsv`, `FACTS-X44-0053-01.md`, `r44`/`r43` Xen & `xenstored` trees, XTF headers) and `S3S6S7-x44rel` bring-up + XTF control runs: `ai-gateway/gemini/gemini-4-carbon` (30 `toolUse` messages, then 1 `error` triggering retry fallback to `gemini-4-neon`).
  - XTF test authoring, live `S3`/`S6`/`S7` verification runs on `xen44 release` and `xen43 release`, cleanup verification, and writing `RESULTS.md`, `SUMMARY.md`, and `STATUS`: `ai-gateway/gemini/gemini-4-neon` (30+ `toolUse` messages plus final message).
- No upstream fix code and no public prose were written (internal verification harnesses, logs, and notes only). Checked by hand: nothing.
