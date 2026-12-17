# EXP-U71 SUMMARY: R4.4 hypervisor second pass (68 EXP-U56 hunk-read files, FRED beyond F01, and Qubes `dev-qubes`)

Status: done, 2026-12-17. Finder lane ran strictly on `ai-gateway/gemini/gemini-4-neon` (`xhigh`; zero Anthropic/GPT turns), so all reading, binary disassembly, and emulated-FRED Bochs checks are independent of EXP-U56 (Claude Opus 5.5). Per the 14 Dec and 16 Dec rules for Gemini sessions, this lane wrote **no fix code** and **no user-facing docs, proof READMEs, or outgoing mail**; nothing is placed in `proof-for-publish/` or `JUDGE-QUEUE/items/`. Every finding carries a `report.md`, `PATCH-SPEC.md`, `PROSE-SPEC.md`, and archived baseline evidence so the automatic verifier lane (`EXP-U71-ver`, Claude Opus 5.5) can independently re-verify, run three-arm tests, and hand off confirmed security items to a Claude writer for `security@xenproject.org` (patchless bug report noting no embargo and public repo per 17 Dec user decision).

## Result

All three scope areas are audited in full:

| Scope area | Coverage | Outcome |
|---|---|---|
| 68 EXP-U56 partial-verdict files (`RELEASE-4.19.6` -> `RELEASE-4.22.0` + `stable-4.22` `59e7e39179`) | 43 guest-facing files read diff in full across `4.19.6..4.22.0` and `stable-4.22`; 25 internal/dom0 common files verified non-guest-reachable by commit list (`covered-clean.md` Part 1) | 66 clean beyond known post-4.22.0 upstream fixes (`stable-4.22` XSA-509..552); **2 new unreported FRED defects** in `traps.c` (`EXP-U71-F01`) and `x86_64/entry.S` / `entry-fred.S` (`EXP-U71-F02`), plus 1 minor non-security ABI/diagnostic note (`EXP-U71-N02`) |
| FRED beyond EXP-U56-F01 (`entry-fred.S`, `traps.c`, `traps-setup.c`, `entry.S`, CET-SS, S3, GS, guest view, `fred=` defaults) | Every FRED entry/exit/event-data/configuration surface audited (`covered-clean.md` Part 2); F01 itself not re-reported | **2 new unreported FRED defects** (`EXP-U71-F01`, `EXP-U71-F02`), reproduced live on Bochs `wildcat_lake` emulated FRED across stock `RELEASE-4.22.0` and `staging` `bc0508cfb9`; all other FRED paths (ERETS, `#DB`/`NMI`/`#MC`/`#CP`/`#NM` event data, nested events, `#DF`/`#MC` stack levels, CET-SS/S3/AP boot, GS swap, guest CPUID/MSR hiding) verified clean |
| `QubesOS/xen` `dev-qubes` (`119f9b8f47`, 56 commits above `ada7fa3491`) vs `qubes-vmm-xen` `main` (`9b0525df`) | All 56 commits matched by `git patch-id --stable`; all 9 non-matching commits read in full; post-4.22.1 `staging` delta cataloged (`covered-clean.md` Part 3) | 47 patch-id-identical to `main`, 3 boot/build-only not in `main` (clean), 4 clean rebases, **1 new non-security bug** (`EXP-U71-N01`, `1016` / `2abeb82367` `cpufreq_xen_cnt=1` breaks AMD fallback), **1 duplicate** (`EXP-U71-D01`, `0bc9cd4722` domid patch = duplicate of `N1-xen-fresh` & `#226`) |

Waiting maintainer reviews check: zero unanswered maintainer comments or reviews on our open Xen PRs/issues in `GITHUB-SNAPSHOT/INDEX.json` (`qubes-vmm-xen#224`, `#226`, `#231`; `qubes-issues#11325`, `#11354`, `#11369`, snapshot `2026-12-17T01:39:45Z`).

## Findings (ranked)

| ID | Severity / Tag (provisional) | What | Boundary | Default / Opt-in | Evidence tier | Repro result | Route |
|---|---|---|---|---|---|---|---|
| `EXP-U71-F02` | medium (`sec:low` / `sec:mid`) | FRED PV entry/exit and Ring-0 paths (`entry-fred.S`, `entry.S:184`) bypass all PV speculation mitigations (`SPEC_CTRL`, `IBPB-entry`, `RSB`, `VERW`, `BHB`) and `XPTI`, and `spec_ctrl.c:1138` disables `IBPB-ctxt` when `ibpb-entry` is active | PV guest (and Intel HVM early-VMExit) -> Xen / cross-domain microarchitectural & XPTI isolation | **Default ON on AMD Zen 6+** (declared fully supported) when any PV mitigation (`ibpb-entry`, `verw`, `rsb`, `xpti=1`, or future `VERW_CLEAR`) is active; default Intel PV/HVM mitigations when `fred=1` | Source + `objdump -d` (`4.22.0` & `staging`) + live emulated-FRED Bochs boots (`wildcat_lake`); not run on FRED silicon (**hardware-only list**) | Confirmed: Xen logs PV `MSR_SPEC_CTRL RSB VERW IBPB-entry` & `XPTI enabled` while dropping `IBPB-ctxt` and jumping past all PV mitigations | `EXP-U71-ver` -> Claude writer -> `security@xenproject.org` (patchless, no embargo, public repo) |
| `EXP-U71-F01` | medium (Xen Intel FRED) / low (Qubes) (`sec:low`) | FRED `SYSENTER` (`traps.c:2458` / `staging:2432`) clears `X86_EFLAGS_IF` and `eretu_exit_to_guest` returns to Ring-3 PV64 guests with hardware interrupts disabled (`RFLAGS.IF=0`) -> pCPU lockup (release) / `ASSERT` host panic (`emul-priv-op.c:1363`, debug) | PV guest -> Xen host availability / crash (Xen `sec`; non-security DoS under Qubes threat model) | Opt-in Intel FRED (`fred=1`, tech preview in Xen 4.22, enabled on Xen CI PTL runner `d9e36605ff`); AMD Long Mode raises `#UD` on `SYSENTER` | Source + live emulated-FRED Bochs runs (`wildcat_lake`, stock `4.22.0` rel/dbg & `staging` `bc0508cfb9` vs `fred=0` IDT); not run on FRED silicon (**hardware-only list**) | Confirmed: `IF=0` in both `SYSENTER -> callback` (`0x002`) and `SYSENTER -> #GP` (`0x046`) under FRED; `IF=1` on `#UD` control and all `fred=0` IDT runs | `EXP-U71-ver` (3-arm proof) -> Claude writer -> `security@xenproject.org` (patchless, no embargo, public repo) |
| `EXP-U71-N01` | low (`bug:low`) | `qubes-vmm-xen` `main` `1016-cpufreq-enable-HWP-by-default.patch` & `dev-qubes` `2abeb82367` set 2 entries in `cpufreq_xen_opts[]` but leave `cpufreq_xen_cnt = 1`, disabling `cpufreq=xen` fallback on AMD and non-HWP Intel CPUs | none (dom0 boot power management) | Default on R4.4 dev builds without `cpufreq=` | Source reading | Not booted (source-clear loop bound) | Tracker-only (non-security submissions stopped) |
| `EXP-U71-N02` | low (`bug:low`) | `create_bounce_frame()` (`entry.S:573`) pushes 64-bit `ssx` (FRED metadata in upper 48 bits) onto PV guest stack; `fatal_trap()` (`traps.c:1133`) walks stale `read_cr2()` on fatal `#PF` under FRED | none (guest's own event metadata / panic log) | Default on AMD Zen 6+, `fred=1` on Intel | Source + live Bochs observation (`frame_ss=0x020300060000e02b` on `#UD` vs `0xe02b` IDT) | Confirmed (`frame_ss` observed live) | Tracker/lane-only (non-security) |
| `EXP-U71-D01` | duplicate | `dev-qubes` `0bc9cd4722` domid patch reintroduces `domctl_lock` leak and `domid_free()` debug `ASSERT` panic | none (dom0 toolstack) | `dev-qubes` only (`main` `1011` is fixed) | Source reading | Confirmed duplicate of `N1-xen-fresh/dev-qubes-review.md` & `QubesOS/qubes-vmm-xen#226` | None (duplicate) |

## Four security grounds (summary for `EXP-U71-F01` and `EXP-U71-F02`)

- **`EXP-U71-F01`:** An unprivileged 64-bit PV guest (or a Ring-3 user process inside a PV guest or dom0) executing `SYSENTER` crosses the guest-to-Xen availability boundary on Intel FRED CPUs (`fred=1`, tech preview in Xen 4.22, active on Xen CI's Panther Lake runner `d9e36605ff`; unreachable via hardware `SYSENTER` on AMD Long Mode). Because `entry_from_pv()` (`traps.c:2458`) clears `X86_EFLAGS_IF` and `eretu_exit_to_guest` skips IDT's `orb $X86_EFLAGS_IF`, `ERETU` returns to Ring 3 with hardware `RFLAGS.IF=0`, allowing a spinning PV handler to mask timers and cross-CPU TLB shootdown IPIs on release builds (host hang) and triggering `ASSERT(regs->eflags & X86_EFLAGS_IF)` in `pv_emulate_privileged_op()` on debug builds. Demonstrated live on Bochs `wildcat_lake` across stock `RELEASE-4.22.0` (rel/dbg) and `staging` `bc0508cfb9` (`IF=0` in both `callback` and `#GP` paths; `IF=1` on `#UD` control and all `fred=0` IDT runs).
- **`EXP-U71-F02`:** An unprivileged 64-bit PV guest (and, on Intel FRED, an HVM guest whose early VMExit is interrupted by an NMI/`#MC`) crosses the microarchitectural / XPTI isolation boundary because `restore_all_guest` (`entry.S:184`) jumps to `eretu_exit_to_guest` ahead of `VCPUMSR_spec_ctrl_raw`, XPTI `pv_cr3`, `SPEC_CTRL_EXIT_TO_PV`, and `SPEC_CTRL_COND_VERW`, while `entry_FRED_R3` and `entry_FRED_R0` omit all `SPEC_CTRL_*` macros and XPTI switches. On AMD Zen 6+ (where FRED is default ON and declared fully supported), enabling `ibpb-entry` (`spec-ctrl=ibpb-entry` or lacking `SRSO_NO`/`SRSO_US_NO`) causes `spec_ctrl.c:1138` to turn OFF `opt_ibpb_ctxt_switch`, leaving PV guests with neither entry IBPB nor context-switch IBPB; `VERW`, `RSB`, `BHB`, and `XPTI` are likewise bypassed despite boot logs advertising them active. On Intel `fred=1`, default `SC_MSR_PV` (so PV `WRMSR(MSR_SPEC_CTRL)` never loads into hardware), `VERW`, and HVM `SCF_ist_sc_msr`/`SCF_ist_rsb` in `entry_FRED_R0` are bypassed. Shown by source audit, `objdump -d` of stock `4.22.0` and `staging` `bc0508cfb9`, and live Bochs `wildcat_lake` boot logs.

## Hardware-only list (untested scope)

Neither `EXP-U71-F01` nor `EXP-U71-F02` has been run on physical FRED silicon (AMD Zen 6 or Intel Panther Lake / Diamond Rapids); no lab host has hardware FRED. Both belong on the hardware-only verification list until run on FRED hardware (e.g., Xen CI's Panther Lake FRED runner `d9e36605ff` or an AMD Zen 6 host).

## For the verifier (`EXP-U71-ver`, Claude Opus 5.5)

- `covered-clean.md`: updated full-diff verdicts for all 68 EXP-U56 partial files (`RELEASE-4.19.6..RELEASE-4.22.0` + `stable-4.22` `59e7e39179`), all 13 FRED surfaces beyond F01, and all 56 `dev-qubes` commits (`119f9b8f47`) vs `qubes-vmm-xen` `main` (`9b0525df`).
- `finding-01/`: `report.md`, `PATCH-SPEC.md`, `PROSE-SPEC.md`, `poc/{Makefile,main.c,BUILD.txt,bochs-build.sh,run-matrix.sh,bochs-runs/}` (compact `serial.log`, `meta.txt`, `bochsrc` for all 5 SYSENTER runs on stock 4.22.0 rel/dbg and `staging` `bc0508cfb9`, `fred=1` vs `fred=0`). To complete three-arm proof: apply the 1-line change described in `PATCH-SPEC.md` as a Claude test-only arm on `RELEASE-4.22.0`, verify stock fails (`IF=0`), fixed passes (`IF=1`) plus PV64 FRED regressions (`example`, `selftest`, `pv-iopl`), and reverted fails (`IF=0`).
- `finding-02/`: `report.md`, `PATCH-SPEC.md`, `PROSE-SPEC.md`, `poc/{objdump-fred-entry-exit.txt,bochs-runs/}` (compact `serial.log`, `meta.txt`, `bochsrc` for `rel422-spec-fred1`, `rel422-spec-fred0`, `stg-spec-fred1`).
- `notes/`: `note-cpufreq-1016.md`, `note-fred-bounce-ss.md`, `lane-log.md`.

## Hosts, evidence tiers, and cleanup

| Step | Host | `boot_id` | KSM | Notes |
|---|---|---|---|---|
| Source audit, `objdump -d`, Xen & XTF builds, ISO assembly | `aws2` | `e8ad5338-df7d-4ce8-b79d-67546ebeb636` | n/a | Scratch `/srv/lanes/EXP-U71/work/` removed after archiving |
| Bochs `7b1baa792be0` (`wildcat_lake`, FRED+CET) build & 8 diagnostic runs | `aws` | `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` | n/a (single-CPU Bochs emulation) | Build tree, ISOs, and large `bochs.log` files removed; compact `serial.log`, `meta.txt`, `bochsrc`, scripts kept in `finding-{01,02}/poc/` |
| Bare-metal hosts `perf2bm`, `perf3bm` | read-only `rpm -q xen-hypervisor` only (`4.19.6-7`) | untouched | off | No tests or changes run there |

## Writing checks

All files written by this lane (`SUMMARY.md`, `covered-clean.md`, `findings.json`, `finding-01/{report,PATCH-SPEC,PROSE-SPEC}.md`, `finding-02/{report,PATCH-SPEC,PROSE-SPEC}.md`, `notes/*.md`) are internal lane records authored by Gemini 4 Neon (not public user-facing texts or tracker pages). Running `style-check --kind issue` against them flags only expected internal-record elements (lane IDs, model names, host aliases, missing public disclosure trailer). Any outgoing Xen bug report or public proof README must be drafted by a Claude writer (Fable 5.1/5.2 or Opus 5.5) and pass `style-check` with 0 FAILs before posting.

## Model record

Measured directly from `/root/.omo/agent/sessions/--srv-lanes-EXP-U71--/2026-12-17T01-56-12-749Z_01a281b6-d54d-7aa4-986b-53a8630f00ac.jsonl`:

| Model | Assistant messages | Steps |
|---|---|---|
| `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | 76 (+ final wrap-up turns on the same model) | Skill/rule intake, duplicate & maintainer-review checks, full diff audit of all 68 EXP-U56 partial files (`4.19.6..4.22.0` + `stable-4.22` `59e7e39179`), full FRED audit beyond F01, 56-commit `dev-qubes` comparison, stock Xen/XTF/Bochs builds, `pv-fred-sysenter-if` diagnostic harness & Bochs runs, `objdump -d` proof, internal reports, `PATCH-SPEC.md`/`PROSE-SPEC.md`, `covered-clean.md`, `findings.json`, `SUMMARY.md`, cleanup |
| Anthropic / OpenAI models | 0 | None (zero refusal fallbacks) |

No second model family has verified these findings yet; `EXP-U71-ver` (Claude Opus 5.5) provides full cross-family independence.

STATUS is written last in `R/EXP-U71/STATUS`.
