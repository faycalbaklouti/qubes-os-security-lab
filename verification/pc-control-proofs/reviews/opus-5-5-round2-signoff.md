# Round-2 independent sign-off — Cross-boundary & obscure-mechanism `PC` / `RIP` / `EIP` proof suite

- **Reviewer:** direct Anthropic `claude-opus-5-5` (independent, skeptical verifier). This is **not** the `claude-fable-5-2` review; it does not satisfy the Fable + Gemini pair on its own.
- **Date:** 2026-12-09 UTC
- **Target (treated as read-only):** `/srv/qubes-lab/runs/pc-control-20261209/tracker-wt` (suite + ledger + Trace 45 are untracked; 75 modified tracked docs)
- **Read-only check:** `git status --porcelain` hash and a SHA-256 over `reproducers/pc-control-proofs/`, `verification/pc-control-proofs/` and `traces/45-*` were identical before and after all my runs. `sha256sum -c verification/pc-control-proofs/SHA256SUMS.txt` passed for all 66 entries.
- **Live lab status:** the Qubes OS 4.3.2 VM was **not reachable** during this review (`hvc1.sock`: connection refused; the PID in `qubes.pid` is not running). I preserved it, did not restart it, and claim **no** new live observation. The facts about `dom0` below come from published Trace 35 and from the Xen 4.19 / Linux 6.18 trees in the lab.

## Verdict: **`NEEDS-CHANGES`**

The test machinery mostly works: the self-test passes 9/9, and all 21 lanes pass in lab mode and in clean-clone mode when run as a normal user. My reruns did not show any current lane verdict that the tool bugs below would flip. The problem is the published wording. Several statements claim that `PC` control is absent, or "never" possible, beyond what the tests show. One of them contradicts the official Qubes bulletin QSB-126, and another contradicts the suite's own lane-17e output. A Qubes maintainer would reject these, so they must be fixed before publication (B1–B6). The tool false negatives (T1–T9) are real and reproducible. They do not change any current result, but they must be fixed or written down as limits before anyone reuses the tools.

---

## 0. What I actually ran (on `aws`, scratch `/tmp/pc_rev_opus_*`, removed afterwards)

| Check | Result |
|---|---|
| `selftest_pc_guard.c`, `gcc`/`clang` `-O2 -Wall -Wextra -Werror` | **9/9 PASS** both. Also 9/9 at `-O0` (both) and with `gcc -fsanitize=address,undefined`. |
| `selftest_pc_guard.c`, `clang -fsanitize=address,undefined` | **FAILS (rc=5, case `positive_canonical_wild_ip`)**. It also fails with `clang -fsanitize=undefined` or `-fsanitize=function` alone, and passes with `-fno-sanitize=function`. See T2. |
| `run_all_pc_proofs.py --require-lab --lane lane-01 --lane lane-02 --lane lane-12 --lane lane-17` (directly from `tracker-wt`) | **8/8 PASS** (67.1 s) |
| Same 8 lanes, clean clone (`unshare -m`, empty `tmpfs` over `/srv/qubes-lab`) | **8/8 PASS** (54.9 s) |
| All 21 lanes, `--require-lab`, in a staged copy whose `elf_cfg_check.py` only *logs* extra data (see T4) | **21/21 rc=0** |
| All 21 lanes, clean clone, run as unprivileged `ubuntu` | **21/21 PASS** (124.1 s) |
| All 21 lanes, clean clone, run as **root** | **20/21**: lane-16 `test_04_replace_ips_symlink_fifo_and_token_boundaries` fails. The fixed `replace-ips` correctly refuses a root-owned account directory (`if acct_st.st_uid == 0: return False`). This is a test-environment assumption, not a security issue, but the docs must say "run as a normal user" (D6). |
| Independent cross-check of README claim "`0` dynamic indirect calls/jumps across 9 entire kernel modules" | **Confirmed.** `elf_cfg_check.py` and a raw `objdump -d -r` grep both find 0 indirect `call`/`jmp`/thunk references in `xen-blkback`, `xen-netfront`, `xen-blkfront`, `vhci-hcd`, `usbip-host`, `xen-gntalloc`, `xen-gntdev`, `xen-privcmd`, `xen-scsiback`. |
| Independent cross-check of "`qrexec-daemon` `.text`: 4,919 insns, 0 dynamic indirect calls, only 2 CRT jumps" | **Confirmed.** The only other indirect call is the `__gmon_start__` call in `_init` (section `.init`, outside `.text`). |

---

## 1. Blocking: claims that overstate what was shown (fix before publication)

### B1. XSA-543 (`#11327-01`, advisory `00c`) is a pre-fix cross-boundary case, but every summary says it is not
- **The suite's own output:** lane-17e prints `[02:M6b-11327-01-XSA543] PRE-FIX mismatch_rc=0 stale_ept_iommu_rw=1 ring_minus1_pc=0 classD_grantor_canary=1`. Proof 17e's table calls it "`Class D` grantor model `canary=1`".
- **Official bulletin:** QSB-126 (Impact) says: "a compromised HVM or PVH qube can attempt to exploit this vulnerability in order to compromise other qubes, including dom0."
- **Yet:**
  - The lane-04 verdict JSON has `qubes_r43_cross_boundary_pc_controlled_pre_fix: 0` and class "Class C".
  - `00c`'s `PC` section says "none of these Xen 4.19.6 hypervisor bugs lets a guest control Xen's Ring -1 instruction pointer" and gives the class as "Class A1 / Class C".
  - `README.md` §PC, `advisories/README.md`, the ledger and both folder READMEs all say "65 of 67 advisories do not achieve cross-boundary `PC` control" and "only 2 `Class D`".
- **Why the "0 indirect calls" argument does not apply:** after XSA-543 the guest *keeps a writable mapping* to the other domain's page. That is the same bug class as `00a`. Whatever later lives on that page can be overwritten, whether or not `replace_grant_p2m_mapping` contains an indirect call.
- **Fix:** list `00c`/XSA-543 as a third pre-fix case. Suggested wording: "modelled cross-domain redirection; not live-tested in this lab; QSB-126 says other qubes including dom0 can be attacked". Change the tallies (64/67, or say "not shown for 64 of 67"). Make the lane-04 JSON agree with lane-17e.

### B2. `00a`: "Xen's own hypervisor `RIP` is **never** controlled / corrupted" is not supported
- **Where:** `README.md:82`, `advisories/README.md:14`, folder-01 `README.md:24`, `00a`'s `PC` section (line 117), the ledger's `Class D` row ("Ring -1 Xen `RIP` is `0`"), and `proofs/lane-02` (title, §"Honest Statement" item 1, "structurally invariant").
- **What the evidence covers:** the CFG of the 11 `ioreq` functions and the struct census only show that the **`ioreq` code itself** never calls through the freed page.
- **What is not covered:** the bug leaves a guest-writable mapping to a **freed host page**. On x86, Xen's own heap comes from the same free pool:
  - In `xen/common/page_alloc.c:2262-2290` (the non-`SEPARATE_XENHEAP` branch; that option is absent from the built `.config`), `alloc_xenheap_pages()` calls `alloc_domheap_pages(NULL, …)`.
  - In `xen/arch/x86/domain.c:520-534`, `alloc_vcpu_struct()` allocates one such page per vCPU.
  - `struct vcpu` embeds `periodic_timer`, `singleshot_timer` and `poll_timer` (`sched.h:189-192`), each holding `void (*function)(void *data)` (`timer.h:32`).
  - So if Xen reuses the page for its own data, for example when a disposable starts, hypervisor control flow could be corrupted. This was neither tested nor ruled out.
- **Fix:** replace "never" with: "not demonstrated; the `ioreq` code itself has no indirect branches; whether Xen reuses the freed page for its own data was not tested, so hypervisor compromise cannot be excluded."

### B3. The "Ring-0 hardware SMEP" argument is wrong for the Qubes `dom0` kernel (`01-HIGH`, M4b)
- **Where:** `01-HIGH` line 135, folder-01 `README.md:24`, ledger M4b row, Proof 17b §1.3, `README.md:86`, `WORKAROUNDS.md:1177`, `run_all` docstring, `test_pc_obscure_slub_callbacks.c` classifier.
- **Why it is wrong:**
  - Qubes `dom0` is a **PV** guest (Trace 35: `guest_type` = `PV`). A 64-bit PV guest kernel runs at CPL 3, so hardware SMEP does not apply to it.
  - Xen does not offer SMEP to PV guests. `xen/include/public/arch-x86/cpufeatureset.h:192` marks SMEP `S`, which line 71 defines as "All HVM guests (not PV guests)".
- **What still holds:** the arithmetic "no increment of the upper word yields kernel `.text`".
- **What the argument should say instead:** user-half targets fault only if they are unmapped or NX in the current process, not because of SMEP.
- **Second error in the same section:** "`NrQueues = 2` … bounded −1..−2" assumes a well-behaved frontend. The attacker-controlled frontend chooses `multi-queue-num-queues` up to the backend limit, and `xenblk_max_queues = num_online_cpus()` of `dom0` (`blkback.c:1548-1549`, `xenbus.c:1126-1133`).
- **Fix:** remove SMEP as a reason everywhere. State the decrement bound as "≤ the number of queues the frontend asks for (at most the number of `dom0` vCPUs)".

### B4. Published per-lane logs are stale and disagree with the current code
- **Timeline:**
  - `verification/pc-control-proofs/logs/*.log`: 06:33:43.
  - `common/pc_guard.h`: changed 07:54:23.
  - `common/elf_cfg_check.py`: changed 08:09:25.
  - `proofs/` and `verdicts/`: 07:56:45.
  - Trace 45: recorded 08:15:20. It is the only full run made with the current code.
- **The mismatch:** **121 lines in 9 lane logs** (04, 05, 06, 07, 08, 09, 12, 15, 17c) read `exit≠0 sig=0 pc=0x0 … pc_in_rx_text=1`. The current guard prints `pc_in_rx_text=0` for exactly these runs, where the sanitizer or a raw `_exit` ended the process and no fault site was observed. My lane-05 rerun shows this.
- **Proof docs repeat the old field:** `proofs/lane-07` says "`pc_in_rx_text = 1`" for all 16 pre-fix cases.
- **Fix:** regenerate `logs/`, `verdicts/` and the affected proof tables with the current tools, then update `SHA256SUMS.txt`. The alternative is to label the logs as Round-1 output with the old meaning of the field.

### B5. Trace 33 is cited as showing `PC_CONTROLLED = 0`, but it never measured it
- **The citations:** `reproducers/pc-control-proofs/README.md:11` says "Post-fix (`11325`, live Trace 33) **guarantees** `PROBE_MAPPED = 0` and `PC_CONTROLLED = 0`". `README.md:82` says much the same.
- **What Trace 33 contains:** zero `PC_CONTROLLED` tokens; it records only `PROBE_MAPPED=0`.
- **Where post-fix `PC_CONTROLLED = 0` actually comes from:** the standalone model `test_pc_11325_xen_ioreq.c`.
- **Fix:** "`PROBE_MAPPED = 0` (live, Trace 33); `PC_CONTROLLED = 0` (standalone model)". Drop "guarantees".

### B6. "67 of 67 advisories" and "M2 ruled out" go beyond what was analysed
- Advisory 40's **F3** is a real format-string bug: QWT `log.c` `fwprintf(stderr, g_Buffer)`, fixed to `L"%s"` in `qubes-windows-utils.patch`, with filenames supplied by the other qube going through the logger.
- No lane covers it. Lane-12's verdict mentions only F1, F2 and F8; F3–F7, F9 and PV-F5..F8 have 0 mentions.
- The M2 scan covers only 9 Linux C repos and argues from glibc `_FORTIFY_SOURCE`, which does not apply to Windows UCRT.
- **Fix:** say "the analysed findings in each advisory". List which findings were not analysed (at least QWT F3–F7, F9 and PV-F5..F8). Scope M2 to the 9 repos, or add QWT F3. UCRT disables `%n` by default, which is a plausible containment argument, but it has to be stated, not assumed.

---

## 2. Tool false negatives I reproduced (fix, or document as limits)

| # | Tool | Problem, and the exact reproduction | Effect on current verdicts |
|---|---|---|---|
| T1 | `pc_guard.h:135-136` | The fast path `pc ∈ [__executable_start, __etext)` also covers the **non-executable first `PT_LOAD`** (ELF and program headers, `.dynsym`, `.rela`). A hijacked call to `__executable_start+0x40` gives `exit=139 sig=11 si_code=2 pc==addr pc_in_rx_text=1 ind_br_fault=0 PC_CONTROLLED=0` under both `gcc` and `clang`. **Fix:** always check `/proc/self/maps` for `r-x`, and/or treat any SIGSEGV with `si_addr == RIP` (an instruction-fetch fault) as `PC_CONTROLLED=1`. | None seen; lanes poison with canary or sentinel values. Latent. |
| T2 | `pc_guard.h` + clang UBSan | clang 18 `-fsanitize=undefined` includes `-fsanitize=function`. That check reads the 8 bytes *before* the call target, so (a) a wild canonical call faults on the data read (`addr=0x5a5a5a5a5a48`, pc in `.text`) and reports `PC_CONTROLLED=0`, where the plain build reports 1; (b) with `-fno-sanitize-recover=all`, calling a poisoned `void(*)(int)` slot aborts *before* the canary runs, giving `exit=1 msg_valid=0 canary_hits=0 PC_CONTROLLED=0`, where `gcc` and plain `clang` report 1. Many lanes build `pc_guard` harnesses with clang + `-fsanitize=address,undefined` (02, 04–07, 09, 17a/17c/17e among others). **Fix:** add `-fno-sanitize=function` to clang `pc_guard` builds, and run the self-test under each sanitizer configuration a lane uses (today `run_all` checks only non-sanitized builds). | Most lanes also run `gcc`/native builds, so no lane flips. Lane-07 pre-fix runs **only** sanitizer builds (see D7). |
| T3 | `pc_guard.h:404-405` | With no telemetry (`msg_valid=0`), the result defaults to `PC_CONTROLLED = canary_hits>0`. That treats "nothing observed" as "no control". The same path is taken when the decoder itself faults: `SA_RESETHAND` lets a second fault kill the process. It is also taken when code under test installs its own SIGSEGV handler. **Fix:** report a third state, `UNKNOWN`, and make lanes fail on it unless they explicitly expect a sanitizer abort. | Lanes that grep `pc_in_rx_text=1 … PC_CONTROLLED=0` are protected; lanes that grep only `PC_CONTROLLED=0` are not. |
| T4 | `elf_cfg_check.py:86-102`, `:69-70` | In relocatable `.o`/`.ko` files every section has address 0, so the comment address of `call/jmp *0x0(%rip)` lands inside `.text`'s range and is bucketed as `rodata_const`. Probe: a call or tail-jump through a **writable `.bss` function pointer** gives `--assert-zero-indirect-calls` **rc=0** on the `.o` and rc=1 on the linked PIE. **Fix:** in `ET_REL` files, classify from the relocation symbol's section instead. | I logged every `.o`/`.ko` `rodata_const` entry not backed by a `.rodata` relocation across **all 21 lanes**. Only 2 hits, both benign Rust `GOTPCREL` calls in `openpgp_parser.o`. In `events_base.o`, the 3 RIP-relative `pv_ops` calls lie outside the checked functions. **No verdict changes.** |
| T5 | `elf_cfg_check.py:180` | In whole-binary mode on a **stripped** binary, every `ff e0` (`jmp *%rax`) under the synthetic `.text` symbol is treated as CRT startup code. Probe: the hijackable `jmp *%rax` in `hop()` becomes `crt_startup_indirect_jmps` once the binary is stripped, but is `dynamic_indirect_jmps` when unstripped. | Latent; current whole-binary claims use unstripped binaries. |
| T6 | `elf_cfg_check.py:351` | Requested `--fn` names that are missing are silently ignored; the check fails only if *none* match. `--fn main --fn does_not_exist` gives rc=0. Lane-01 checks the match count, most other lanes do not, and gcc/clang match counts differ (lane-17c: 21 vs 11). **Fix:** fail when any requested name is missing, unless `--allow-missing` is given. | Unknown per lane; may hide inlined code. |
| T7 | `elf_cfg_check.py:164-172` | The PIC switch-table check accepts *any* earlier `lea …(%rip),%reg` into `.rodata`. Despite its comment ("latest definition"), it does not check for a later redefinition of the base register. | Latent (found by code review). |
| T8 | `py_ast_boundary_check.py` | Probe: of 10 risky constructs, only 3 were flagged. Not flagged: `importlib.import_module(var)`, `getattr(os,"system")(…)`, `subprocess.run(cmd, **{"shell": True})`, `pickle.Unpickler(f).load()`, `runpy.run_path`, argv `["sh","-c",cmd]`, `os.execlp("sh","sh","-c",…)`, `__builtins__["eval"]`. | A separate AST sweep of 13 key Qubes Python repos found 7 such sites, all local or benign: dispatch of CLI subcommands, the `vmupdate` plugin loader, and `Popen(**kwargs)` wrappers. No verdict change. Also, the `Class A2` label "0 native memory corruption" does not cover C parsers reached by the same data (expat/libxml2, `tar`, `scrypt`, `qfile-unpacker`). |
| T9 | `pc_guard.h` (all state is `static` in a header) | If a binary links two TUs that both include `pc_guard.h`, each TU gets its own canary counter, so hits from the other TU are lost. | Latent; I verified that every current binary has only one TU including the header. |

There are no race conditions that matter in `run_all_pc_proofs.py`: lanes run one after another and pass or fail on return code alone. Two small issues: there is no per-lane timeout, so a hang blocks the run; and lanes 13/14 also use a fixed `/tmp/pwn` canary. Both lanes add a per-run temp canary, so this fails closed and does not hide results.

---

## 3. Evidence tiers, plain English and consistency (non-blocking but required)

- **D1.** "6 cases" is stale; the self-test now has 9. Places: `reproducers/pc-control-proofs/README.md:23`, `WORKAROUNDS.md:1177`, `traces/README.md:72`.
- **D2.** `traces/README.md:72,227` give 157.39 s and 105.03 s. Trace 45 and the `run-all-*.json` files say 172.89 s and 117.40 s.
- **D3.** Trace 45's `.cast` was *generated* from the text: 130 events, evenly spaced 0.08 s apart. Add 45 to the `traces/README.md:14` statement that lists the generated `.cast` files.
- **D4.** Replace "Guaranteed absent", "proven absent", "Why `PC` control Is **Impossible**", "Mathematically Impossible", "structurally invariant" and "tested and ruled out" with "not observed on the tested paths, models and binaries". These appear in ledger §1 table and §2 title, Proof 17a, Proof 17b §1.2, Proof 02, and `README.md:86`.
- **D5.** In `README.md` §PC, state the evidence tier in the first sentence: "standalone C/Python models plus disassembly of lab-built binaries on the AWS build host; no new live Qubes test". Also add a jargon-free line for normal users, such as: "None of these bugs was shown to let an attacker take over the CPU's next-instruction pointer across a qube boundary, except the cases listed below."
- **D6.** The heading of `WORKAROUNDS.md` §18.9, "Verify absence of … `PC` control across all advisories", claims too much. The command re-runs the project's own models and checks; it does not check the reader's system. Say that, and say "run as a normal (non-root) user".
- **D7.** Advisory 40 `Class D` wording:
  - The ledger row says `ShellExecuteExW("open")` "**launched** executables … (21/21)". The harness only records calls to a non-executing mock `ShellExecuteExW` in a Linux build, and no Windows qube was run. Say so in the ledger, `reproducers/…/README.md:12` and `README.md:83`. The advisory body itself is accurate.
  - Lane-07 pre-fix evidence is sanitizer-only. ASan stops the program before any poisoned pointer is used, so "pre-fix `PC_CONTROLLED=0`" there is not an independent observation. The real evidence is the `.ko` CFG. Either add a native pre-fix run or describe it that way.
- **D8.** M3 wording:
  - Proof 17a says "Shipped signed FC41 RPM `qubes-guid`, `qrexec-daemon`, `libqrexec-utils.so.4`, and `qemu-system-i386`". Only `qubes-guid` is from the signed RPM; the others are lab builds (no CET note).
  - The lab builds of `qubesdb-daemon`, `xenstored` and `pacat-simple-vchan` are Partial RELRO and non-PIE.
  - I verified that the shipped `qubes-db` 4.3.4 RPM `qubesdb-daemon` is PIE with full RELRO (`BIND_NOW`). For shipped `xenstored` and `pacat-simple-vchan` this is still unverified.
  - Scope "M3 ruled out" to the binaries that were verified.
- **D9.** `verification/pc-control-proofs/reviews/gemini-4-carbon-round1-review.md:215` still contains the literal lab IPv4 address and SSH key file name. Redact them and update `SHA256SUMS.txt` before any push.
- **D10.** The Trace 45 Part 2 command line is shortened (`$ unshare -m [tmpfs -> /srv/qubes-lab] …`) and leaves out the switch to an unprivileged user. Show the exact command.

---

## 4. What holds up (verified)

- The guard catches every self-test case: canary, canonical wild-IP, non-canonical, `cs`-prefixed, int3-after-canary and raw-exit-after-canary. These detections are correct under gcc and plain clang builds.
- `--require-lab` fails closed when the lab tree is missing (code read, Trace 45 Part 3). The suite writes nothing into the repo, and temporary directories are cleaned up.
- The `00a` text accurately says the attack was lab-assisted and that no unassisted `guest → stubdomain → dom0` chain was shown. The advisory 40 body states that no live Windows qube was run.
- Lane-06 is honest that its 3 canary hits come from harness poisoning.
- Lane-13's two `shell=True` sites in `restore.py` are fixed strings.
- The M4b free-pointer arithmetic is correct (`+512` in `kmalloc-1k`; `[960..967] ∩ [512..519] = ∅`).
- The 9-module and `qrexec-daemon` zero-indirect-call claims are confirmed.

## 5. Required before re-review (Round 3)
1. B1–B6 wording and classification fixes: add XSA-543 as a third pre-fix case, remove "never", remove SMEP, fix the Trace 33 citation, scope the coverage claims.
2. Regenerate `logs/`, `verdicts/`, the proof tables and `SHA256SUMS.txt` with the current tools.
3. Fix T1, T2 (`-fno-sanitize=function` plus a sanitizer-matrix self-test), T3 (`UNKNOWN` state), T4 and T6. At minimum, document T5, T7 and T8 as limits in `reproducers/pc-control-proofs/README.md`.
4. D1–D10 consistency and plain-English edits.
5. A `claude-fable-5-2` adversarial pass is still required. This Opus review does not replace it.

## 6. Cleanup
All scratch files from this review were under `/tmp/pc_rev_opus_*` on `aws` and have been removed. No files under `tracker-wt` were modified.
