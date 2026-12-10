# Independent QA & Systems-Verification Review: Multi-Step Cross-Boundary `PC` / `RIP` Chain Suites (`lane-19`..`lane-27`), `Trace 46`, `Trace 47`, and Documentation

- **Verdict:** **`NEEDS-CHANGES`**
- **Scope audited:** `reproducers/pc-control-proofs/lane-{19..27}-*/tests/`, `reproducers/pc-control-proofs/run_all_pc_proofs.py`, `reproducers/pc-control-proofs/common/*`, `verification/pc-control-proofs/{proofs,verdicts,logs}/lane-{19..27}-*`, `verification/pc-control-proofs/SHA256SUMS.txt` (`105/105`), `traces/46-*`, `traces/47-*`, `README.md` (§PC), `reproducers/pc-control-proofs/README.md`, `verification/pc-control-proofs/README.md` (§2b & §3), `advisories/README.md`, `advisories/02-outside-threat-model-worth-fixing/README.md`, `advisories/WORKAROUNDS.md` (§18.9), `traces/README.md`, and the 9 updated advisories (`00a`, `00c`, `01-HIGH`, `03-HIGH`, `18-MEDIUM`, `21-MEDIUM`, `40-MEDIUM-OPTIN`, `53-HIGH-OPTIN`, `55-HIGH-COMMUNITY`).

## Executive Summary

All 9 newly added multi-step C and Python chain verification suites (`lane-19` through `lane-27`) are technically sound, non-weaponized, and honest about their host-model and static-disassembly evidence tier. In independent re-execution from isolated `/tmp` copies, all `9/9` chain lanes passed in `--require-lab` mode, passed in mount-isolated clean-clone mode with `/srv/qubes-lab` masked by an empty `tmpfs` as an unprivileged user, and failed closed with non-zero exit codes when `--require-lab` was passed under that masked mount.

However, **five concrete packaging, metadata, link, and documentation defects** require fixes before commit and push:

1. `.gitignore` ignores `*.log` without a `!verification/pc-control-proofs/logs/*.log` negation rule, leaving all 9 new `logs/lane-{19..27}-*.log` files git-ignored (`!!`) even though `SHA256SUMS.txt` hashes them.
2. A global `22/22` -> `31/31` replacement in `advisories/02-outside-threat-model-worth-fixing/README.md` falsely changed two unrelated frontier unit-test counts for `33-MEDIUM-OPTIN` — GraphicsMagick `22/22` and `video-companion` `22/22` — to `31/31`.
3. Renaming the `traces/README.md` section heading from `26–46` to `26–47` broke two in-repo `#post-fix-frontier-and-post-saturation-traces-2646` anchor links in `README.md` and `18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md`.
4. Several new proof and verdict files contain nonexistent relative file paths or stale embedded source SHA-256 digests (`lane-19`, `lane-21`, `lane-22`, `lane-25`, `lane-26`, `lane-27`), and `verification/pc-control-proofs/README.md` §3 omits `lane-19`..`lane-27` from the per-lane artifact table.
5. Advisory `40-MEDIUM-OPTIN` still says `modeled Windows PV drivers: PC_CONTROLLED = 0 pre & post` in its top-level verdict bullet while three lines lower classifying 2-step `PV-F2` grant-revoke page reuse as `Class D` pre-fix (`1 -> 0` post-fix).

---

## 1. Blocking Findings (`NEEDS-CHANGES`)

### B1. `.gitignore` ignores all 9 new `verification/pc-control-proofs/logs/lane-{19..27}-*.log` files
- **Where:** `.gitignore` line 14 (`*.log`) and `verification/pc-control-proofs/logs/lane-{19..27}-*.log`.
- **What breaks:** `git status --ignored -s` marks all 9 new chain log files as `!!` (ignored). Earlier `lane-01`..`lane-18` logs are tracked only because they were force-added previously. Because `verification/pc-control-proofs/SHA256SUMS.txt` includes all 9 new logs (`105` entries total), staging with `git add` without updating `.gitignore` (or force-adding) will omit all 9 logs from the repository and break `sha256sum -c SHA256SUMS.txt` (`9/105` missing files) in any clean clone.
- **Required fix:** Add `!verification/pc-control-proofs/logs/*.log` to `.gitignore` and stage all 9 new `.log` files.

### B2. Unrelated frontier unit-test counts corrupted from `22/22` to `31/31` in `advisories/02-outside-threat-model-worth-fixing/README.md`
- **Where:** `advisories/02-outside-threat-model-worth-fixing/README.md` line 19, row `33-MEDIUM-OPTIN`.
- **What breaks:** The verification column was modified from `GraphicsMagick 22/22, and video-companion 22/22 suites` to `31/31` for both. Those counts refer to the frontier test suites documented in `33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md` line 12 and `patches/verified/frontiers/README.md` lines 16–17 (`22/22` each), not the 31-lane `PC` proof suite.
- **Required fix:** Restore both counts on line 19 of `advisories/02-outside-threat-model-worth-fixing/README.md` to `22/22`.

### B3. Broken `#post-fix-frontier-and-post-saturation-traces-2646` anchors in `README.md` and Advisory `18-MEDIUM`
- **Where:**
  - `README.md` line 27 (`traces/README.md#post-fix-frontier-and-post-saturation-traces-2646`)
  - `advisories/02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md` line 8 (`../../traces/README.md#post-fix-frontier-and-post-saturation-traces-2646`)
- **What breaks:** `traces/README.md` line 208 changed `## Post-fix, frontier and post-saturation traces` from range `26–46` to `26–47`, so the target GitHub heading anchor is now `#post-fix-frontier-and-post-saturation-traces-2647`.
- **Required fix:** Update both anchor fragments from `-2646` to `-2647`.

### B4. Nonexistent file paths, stale embedded source SHA-256 digests, and missing §3 ledger rows
- **Nonexistent Trace 47 path (`traces/47-multi-hop-pc-chain-composition-proofs.txt` instead of `traces/47-multi-step-cross-boundary-pc-chain-proofs.txt`):**
  - `verification/pc-control-proofs/proofs/lane-26-chain-whonix-vpn-builderv2-supplychain.md` line 5
  - `verification/pc-control-proofs/verdicts/lane-26-chain-whonix-vpn-builderv2-supplychain.json` line 7 (`trace_reference`)
  - `verification/pc-control-proofs/verdicts/lane-27-chain-graph-reachability-solver.json` line 6 (`trace_reference`)
- **Nonexistent Advisory 28 filename in `verdicts/lane-22-chain-usbip-netfront-reverse-boundaries.json` line 23 (`advisories` item 5):**
  - Lists `advisories/02-outside-threat-model-worth-fixing/28-HIGH-LOCAL-dom0-xen-kernel-chardevs-and-qrexec.md`; the actual file on disk is `advisories/02-outside-threat-model-worth-fixing/28-HIGH-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md`.
- **Stale embedded source SHA-256 digests in 4 new JSON verdicts (drifted after final runner/solver edits):**
  - `verdicts/lane-19-chain-hvm-stubdom-xen-dom0.json` (`artifacts.runner_py_sha256`): recorded `07137477fb50de769b12b0763809fede441db7924d665c6371fdbbea277fcb22`; actual `run_test.py` SHA-256 is `1ef64024bb20bb98776d1edcb334bd1e0ca11360f850d16acf7b311d1873e5e4`.
  - `verdicts/lane-21-chain-grant-p2m-dma-cross-qube.json` (`artifacts.python_runner.sha256`): recorded `795b8bc9fca8182db061f56c8ba30d5340b78d9f351e54d5f2cd589bf56f30b0`; actual `run_test.py` SHA-256 is `40917f4b0f2e9dc3269440c915091dc0155b4925d6b5712cffd095ff6c137267`.
  - `verdicts/lane-25-chain-preload-policy-audio-converters.json`: `artifacts.runner.sha256` recorded `900e33e76e53c0820fbcd67e03cb880e9348ed43975c8e09860bdcdb03573188` (actual `f7e534fa863d7aa6f1c4a1af859b01c362ae7e6fb28bc8680fdd34c87410ea80`); `artifacts.python_suite.sha256` recorded `cf35a1cb2f2b2ecb38572ef50e8029c23b07465046e48c51059a98b80cfa253f` (actual `8aebfca082f35558f8f827fdc1889fddd2573edd73b5d97798bfeb79dea7c4a5`).
  - `verdicts/lane-27-chain-graph-reachability-solver.json`: `artifacts.python_runner.sha256` recorded `b0e1fae91afd1c63c473dc807103a15691b6ecdba564a2b8dff8a89c3330af89` (actual `15a76cbdfabb86a19b5fb2b2ba3325877fad2b87332e28ca0efe8adcf01f0281`); `artifacts.python_graph_solver.sha256` recorded `844f3172800750d48c68965ff4961ed53a28fb44a1c828abb238734694803566` (actual `0ffaa60cdba7e180b7bcae5ca451c38159ab128d30e4df11fee603b125fb0b5a`).
- **Missing `lane-19`..`lane-27` rows in `verification/pc-control-proofs/README.md` §3:**
  - §3 (`Per-lane proof artifacts`) still lists only `lane-01` through `lane-18` (22 rows), leaving `verdicts/lane-{19..27}-*.json` and `logs/lane-{19..27}-*.log` unindexed.
- **Required fix:** Correct the four broken path references, refresh the six stale SHA-256 values, append `lane-19`..`lane-27` to `verification/pc-control-proofs/README.md` §3, and regenerate `verification/pc-control-proofs/SHA256SUMS.txt`.

### B5. Internal `PV-F2` verdict contradiction in Advisory `40-MEDIUM-OPTIN`
- **Where:** `advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md` lines 41–44.
- **What breaks:** Line 41 states `QWT F1, QWT F3, and modeled Windows PV drivers PV-F1..PV-F4: PC_CONTROLLED = 0 pre & post`, and line 42 states `PV-F2` has `PC_CONTROLLED = 0`, whereas line 44 (and `README.md` §PC row 4, `verification/pc-control-proofs/README.md` §1/§2b, `Proof 21`, and `Proof 27`) classifies 2-step `PV-F2` grant-revoke page reuse as `Class D` pre-fix (`1 -> 0` post-fix) and 2-step `F2/F8 -> F1` as escalating cross-qube process launch to `SYSTEM` pre-fix (`0` post-fix).
- **Required fix:** Qualify lines 41–42 of `40-MEDIUM-OPTIN` so `PC_CONTROLLED = 0` on `PV-F2` and `F1` explicitly applies to 1-step isolation / intra-VM C handlers, while noting the 2-step `Class D` `PV-F2` page-reuse chain and 2-step `F2/F8 -> F1` `SYSTEM` chain (both `0` post-fix).

---

## 2. Non-Blocking Recommendations & Polish

1. **`run_all_pc_proofs.py` `--verbose` stdout buffering (`Trace 47` banner order):**
   - `run_all_pc_proofs.py` lines 74 and 101–105 call `print` without `flush=True`. When `--verbose` streams into a non-TTY pipe during `Trace 47` capture, `lane-19` writes directly to the inherited file descriptor before Python flushes `run_all_pc_proofs.py`'s stdout buffer, placing the suite banner and 4 `CALIBRATION PASS` lines at lines 785–791 of `traces/47-multi-step-cross-boundary-pc-chain-proofs.txt` after `lane-19` finishes instead of line 1. Adding `flush=True` fixes pipe output ordering.
2. **Stale `22/22` / `21 lanes` summary in `reproducers/README.md`:**
   - `reproducers/README.md` line 613 still describes `pc-control-proofs/` as `21 self-contained C/Python verification lanes` and `Verified 22/22 PASS` without mentioning `lane-18`..`lane-27` or `Trace 47`.
3. **Trace 46 description in `proofs/lane-23` and `proofs/lane-25`:**
   - `proofs/lane-23-chain-qrexec-qubesdb-gui-userspace.md` line 6 and `proofs/lane-25-chain-preload-policy-audio-converters.md` line 10 refer to `Trace 46` as the "22-lane" baseline, whereas `Trace 46` in this worktree was re-recorded across all `31/31` lanes.
4. **Cross-doc completeness in `reproducers/pc-control-proofs/README.md`, `advisories/README.md`, and `advisories/WORKAROUNDS.md` (§18.9):**
   - Link `Trace 47` alongside `Trace 46` in `reproducers/pc-control-proofs/README.md` line 3, `advisories/README.md` line 190, and `advisories/WORKAROUNDS.md` §18.9.
   - Add 2-step `PV-F2` grant-revoke page reuse and `53-HIGH-OPTIN` `qubes-builderv2` explicitly to the numbered pre-fix list in `reproducers/pc-control-proofs/README.md` lines 11–15 (matching `README.md` §PC's 5-row table) and mention `PV-F2` under `40-MEDIUM-OPTIN` in `advisories/README.md` line 190.
   - Split the 95-word expected-output sentence in `advisories/WORKAROUNDS.md` line 1181 into two short sentences and mention the 9 multi-step chain suites alongside `M1`–`M12`.
5. **Pre-existing baseline metadata drift (`lane-01`..`lane-18`):**
   - Outside the newly added `lane-19`..`lane-27` scope, several earlier `verdicts/lane-{03,04,05,08,10,15,16,17,18}-*.json` files carry older runner SHA-256 values or historical `results.log` / `PROOF.md` path strings from before `verification/pc-control-proofs/` centralization.

---

## 3. Detailed Technical Audit Results (`lane-19`..`lane-27`)

### 3.1 Multi-Step C & Python Chain Suites, Compiler Flags, and Tooling
- **Compiler & sanitizer coverage:** Every C harness across `lane-19`..`lane-27` compiles and executes under both `gcc` and `clang` with `-O2 -g -Wall -Wextra -Werror` and `-fsanitize=address,undefined`, explicitly passing `-fno-sanitize=function` on Clang so Clang's C function-type hash checks do not mask or abort indirect-call canary dispatch (`pc_canary_observer`). `lane-24` adds `-fshort-wchar` for 2-byte Win32 UTF-16 `WCHAR` parity, and `lane-23` tests Fedora userspace flags (`-fstack-protector-strong -fno-omit-frame-pointer -D_FORTIFY_SOURCE=3 -fcf-protection=full -Wl,-z,relro,-z,now`) plus unfortified and `-fno-stack-protector` calibration builds.
- **Static CFG & Python AST gates:**
  - `common/elf_cfg_check.py --assert-zero-indirect-calls` runs across all 9 new lanes on compiled standalone objects/binaries and, in `--require-lab` mode, on compiled lab binaries (`xen-syms`, `qemu-system-i386`, 12 Linux `.ko` modules + `events_base.o`, `qrexec-daemon`, `qubes-guid`, `pacat-simple-vchan`, `qubesdb-daemon`, `qubes-pw-module.so`, `input-proxy-receiver.o`, and upstream `sdwdate` `sclockadj.o`), backed by positive-control dispatcher checks in `lane-19`, `lane-20`, and `lane-21`.
  - `common/py_ast_boundary_check.py --assert-clean` passes with `0` findings across all Python-bearing chain suites (`lane-22`, `lane-24`, `lane-25` including 35 upstream Python files in lab mode, `lane-26`, and `lane-27`).
- **Live QA execution matrix (verified on isolated `/tmp` copies without mutating `tracker-wt`):**
  - **Full lab mode (`--require-lab`):** `9/9 PASS` (`rc = 0` across `lane-19`..`lane-27`).
  - **Mount-isolated clean-clone mode (`unshare -m` empty `tmpfs` over `/srv/qubes-lab`, unprivileged user, standalone copy of `common/` + `lane-19..27/`):** `9/9 PASS` (`rc = 0`, zero leftover build or `__pycache__` files).
  - **Negative `--require-lab` fail-closed mode (`unshare -m` empty `tmpfs` over `/srv/qubes-lab` + `--require-lab`):** `9/9` failed closed (`rc = 1` on `lane-19`..`lane-23`, `rc = 2` on `lane-24`..`lane-27`; zero silent fallback).

### 3.2 Stage-by-Stage Circuit-Breaker Verification

| Lane | Multi-Step Chain(s) | Circuit-Breaker & Boundary Assessment |
|---|---|---|
| `lane-19` | `C1-A` (`HVM -> Stubdom -> Xen #11325 -> Victim & !SEPARATE_XENHEAP vcpu timer`) & `C1-B` (`pt_irq` + `MSI-X`) | **Sound:** 4 compile gates (`pre`, `-DFIX_STAGE1_QEMU`, `-DFIX_STAGE2_XEN`, `-DFIX_APPLIED`) verify Stage-1 QEMU fixes and Stage-2 `#11325` (`-EBUSY` / `-EFAULT`) sever the chain independently across both victim pages and shared-heap `vcpu` timers; `XSM_DM_PRIV` rejects `domid=0` (`-EPERM`), and `hvm_funcs+0x1d8` is verified inside post-boot RO `__ro_after_init_start .. __ro_after_init_end`. |
| `lane-20` | `C2-A` (`#11315` `kmalloc-1k` DWARF + `refcount_t` + PV non-`SMEP` wrap), `C2-B` (`#11328`), `C2-C` (`#11331`) | **Sound:** Real `readelf -wi` + `pahole` DWARF census across 12 `.ko` modules + `events_base.o` (`0/44` `fn_ptr` or `refcount_t` at `960..967`, with positive DWARF calibration); models Linux 6.18 `refcount_t` saturation (`0xc0000000`) vs raw-`atomic_t` contrast (`1 -> 0`) and Xen PV `dom0` at `CPL 3` explicitly without `CR4.SMEP`. |
| `lane-21` | `C3-A` (3-step `#11327-01` / XSA-543), `C3-B` (2-step Windows `PV-F2` `Attempt == 101`), `C3-C` (`#11327-09/02` + `H10-02`) | **Sound:** Correctly surfaces why `PV-F2` is `PC_CONTROLLED = 0` in 1-step `gnttab.c` yet becomes a 2-step `Class D` cross-VM callback overwrite when false `STATUS_SUCCESS` frees a backend-pinned page (`1 -> 0` post-fix with `STATUS_UNSUCCESSFUL` + `xenvbd` quarantine). |
| `lane-22` | `C4-A` (3-hop `qvm-usb -> sys-usb -> IOMMU & dom0 input-proxy/qrexec`) & `C4-B` (`NetVM -> AppVM` `#11329`) | **Sound:** Tests Hop 2 & Hop 3 under assumed full `sys-usb` root/kernel takeover against per-domain IOMMU + `remove_xen_ranges()` and `0`-indirect-call `qrexec-daemon` / `input-proxy-receiver.o`, plus Linux 6.18 SLUB `BUG_ON(object == fp)` `ud2` on `#11329b`. |
| `lane-23` | `C5-A` (`#11322` ASLR leak -> 4 `dom0` daemons), `C5-B` (`#11330b` saved-`RBP` pivot), `C5-C` (`07-LOW` Split-GPG) | **Sound:** Verifies real `fork()+execve()` ASLR separation (`/proc/<pid>/maps` `ENOENT`), oracle-assisted Stage-2 daemon tests (live `&pc_canary_observer` + Full-RELRO `.got` given free -> `PC_CONTROLLED = 0`), and `objdump -d -w` proof that `%fs:0x28` `jne __stack_chk_fail` precedes `leave`/`ret`. |
| `lane-24` | `C6-A` (2-step QWT `OpenURL/OpenInVM -> Pipe SYSTEM`), `C6-B` (`#11317 -> #11324 -> Pillow PNG`), `C6-C` (3-step Wyng) | **Sound:** 16 C builds across 4 circuit-breaker gates (`PRE_FIX`, `STAGE1_ONLY`, `STAGE2_ONLY`, `APPLIED`) including forced Stage-1 local-user pipe tests; real Pillow `PIL.Image` `UnidentifiedImageError` / PNG magic barrier (`dom0_startup_pc = 0`); independent Stage-1 (`rc=3`) and Stage-2 (`qmeta.tgz` symlink/DTD) Wyng breakers. |
| `lane-25` | `C7-A` (Preload `audiovm-dom0` -> `qrexec` -> PipeWire `domid=0`), `C7-B` (Converters), `C7-C` (GUI -> `StartApp`/Mgr) | **Sound:** Executes real upstream `qubes/ext/audio.py` and `qrexec.policy.parser` in lab mode and hands off to C `pipewire-qubes` + `dom0` `vm.audiovm` gate (`dom0_vchan_opened = 0`); tests real `/usr/bin/gm` against `msl:` over `qubes.GetImageRGBA` (`0` file writes). |
| `lane-26` | `C8-A` (3-hop Whonix `2^3` matrix), `C8-B` (3-stage `qubes-builderv2` `git` + Arch key), `C8-C` (Multi-hop VPN `nft`) | **Sound:** Verifies all 8 `(patch_s1, patch_s2, patch_s3)` Whonix combinations (`sys_whonix_pc = 0`), real `git` execution across both independent `qubes-builderv2` circuit-breakers (`CB1` `.git/config` allowlist and `CB2` `--git-dir`/`--work-tree`/`-c core.fsmonitor=false` including bare-parent `gpg.program`), and `nft_do_chain` register bounds. |
| `lane-27` | All-pairs `1..8`-hop primitive graph & cut-set solver across all `73` advisories (`20` states, `81` edges) + C bitmatrix | **Sound:** Disk bijection confirmed against all `73` advisories (`14 + 56 + 3`); enumerates the exact `5` canonical pre-fix `Class D` chains (`0` unassisted `guest -> dom0` without XSA-543 or Stage-1/page-placement preconditions), `0` post-fix `1..8`-hop paths, `3/5` chains with `>= 2` independent cut-sets, and the coupled `AND` cut-set on `PV-F2`, with clear non-30M-LoC scope caveats. |

### 3.3 Artifact & Trace Consistency (`SHA256SUMS.txt`, `Trace 46`, `Trace 47`)
- `verification/pc-control-proofs/SHA256SUMS.txt` currently passes `sha256sum -c` on all `105/105` on-disk entries (`31` logs + `2` `run-all-*.json` summaries + `31` proofs + `10` prior round signoffs + `31` verdicts) and matches every file currently under `verification/pc-control-proofs/` other than `README.md` and `SHA256SUMS.txt`.
- `logs/run-all-lab.json` (`31/31` passed, `620.44s`) and `logs/run-all-clean-clone.json` (`31/31` passed, `514.59s`) match the verbatim timings and counts in `Trace 46` and `traces/README.md`.
- Both `traces/46-pc-register-control-absence-and-boundary-proofs.cast` (`202` events, `0` non-monotonic timestamps) and `traces/47-multi-step-cross-boundary-pc-chain-proofs.cast` (`2,749` events, `0` non-monotonic timestamps) are valid asciicast v2 recordings whose rendered text matches their companion `.txt` files line for line, with zero leaked secrets, PEM headers, or private host/IP identifiers.

### 3.4 Plain-English Clarity & Evidence-Tier Honesty in User-Facing Docs
- **Root `README.md` (§PC):** Substantially clearer and more scannable than the prior 22-lane bullet wall. Replacing dense prose with the 5-row pre-fix table (`HVM -> Stubdomain -> Xen #11325`, `HVM/PVH -> Xen #11327-01`, `Client -> QWT OpenURL/OpenInVM -> Pipe -> SYSTEM`, `Backend -> Windows PV-F2 -> Page reuse`, and build-host `qubes-builderv2`) puts the bottom line up front while preserving every scope caveat (`Trace 23` lab page-placement assistance, XSA-543 not live-tested here, Linux UTF-16 mock `ShellExecuteExW` with no live Windows VM, non-TCB build-host scope, and unmodeled `F4–F7, F9` / `PV-F5, PV-F7, PV-F8` items).
- **`verification/pc-control-proofs/README.md` (§2b), `traces/README.md`, and the 9 updated advisories:** All maintain strict separation between build-host standalone models/disassembly (`Traces 46–47`) and live Qubes OS 4.3.2 VM traces (`Traces 23, 25–39, 41–45`), without overstating any model as a live exploit. Fixing Blocking Findings `B1`–`B5` will bring the documentation and artifact ledger to `PASS`.
