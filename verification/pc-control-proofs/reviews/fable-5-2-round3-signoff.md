# Round-3 independent sign-off — Cross-boundary & obscure-mechanism `PC` / `RIP` / `EIP` proof suite

- **Reviewer:** direct Anthropic `claude-fable-5-2` (independent software-quality and documentation-accuracy review). This is the Fable pass that the Round-2 Opus review said was still required. It is one review; it does not stand in for the Gemini review.
- **Date:** 2026-12-09 UTC
- **Target (treated as read-only):** `/srv/qubes-lab/runs/pc-control-20261209/tracker-wt` on the AWS verification host (suite, ledger and Trace 45 are untracked; 75 tracked docs are modified).
- **Read-only check:** a hash of `git status --porcelain` and a SHA-256 over every file in `reproducers/pc-control-proofs/`, `verification/pc-control-proofs/`, `traces/`, plus `README.md`, `advisories/README.md` and `advisories/WORKAROUNDS.md` were identical before my runs and after them (final check repeated twice). One intermediate check differed: at that moment another session's full `run_all_pc_proofs.py --require-lab` run (not mine) was executing lane 13, which creates short-lived temporary directories inside its own lane directory (see N11). No regular file in the tree has a modification time later than my starting snapshot. `sha256sum -c verification/pc-control-proofs/SHA256SUMS.txt` passed for all 68 entries. No `__pycache__` or build output was left in the tree.
- **Evidence tier of this review:** I re-ran standalone C/Python models and static checks on the build host, and I read the documents. I ran **no** live Qubes test, did not contact `dom0`, and did not check package freshness. Nothing below is a live observation.

## Verdict: **`NEEDS-CHANGES`**

The tools are in much better shape than in Round 2, and the top-level documents (`README.md`, `advisories/README.md`, both suite READMEs, `WORKAROUNDS.md` §18.9, `traces/README.md`, Trace 45 and the four advisories) now state their evidence tier and no longer make the "never" / "impossible" claims that Round 2 rejected. Every run I made passed, and I found **no lane result that would flip**.

It is not a `PASS` because seven Round-2 findings are only partly resolved. Four of them leave published files that contradict each other or contradict what the suite prints (R1–R4). The other three are small leftovers (R5–R7). All seven are small edits; none needs new research.

---

## 0. What I ran (scratch under `/tmp/pc_rev_fable3_*`, removed afterwards)

| Check | Result |
|---|---|
| `selftest_pc_guard.c`, `gcc` and `clang`, `-O0/-O1/-O2/-O3/-Os`, `-Wall -Wextra -Werror` | **10/10 cases pass** in all 10 builds |
| Same, `-no-pie`, `-static`, `-static-pie`, `-fcf-protection=full`, `-std=c11 -pedantic` (both compilers) | **10/10 pass** in all 10 builds |
| `gcc -fsanitize=address,undefined` (`-O0`, `-O2`, and with `-fno-sanitize-recover=all`), `gcc -fsanitize=undefined` | **10/10 pass** |
| `clang -fsanitize=address,undefined -fno-sanitize=function` (`-O0`, `-O2`, and with `-fno-sanitize-recover=all`) | **10/10 pass** |
| `clang -fsanitize=address,undefined` **without** `-fno-sanitize=function` (`-O0`, `-O1`, `-O2`), and `clang -fsanitize=undefined` | **Fails, rc=5** (`positive_canonical_wild_ip`). Expected and documented, but see R2: one lane still builds this way. |
| `-m32` (both compilers) | Could not compile: the host has no 32-bit libc headers. The `EIP` path is **unverified by this review**. |
| `run_all_pc_proofs.py --require-lab --lane lane-01 --lane lane-02 --lane lane-07 --lane lane-12 --lane lane-17-obscure-m6` | Calibration 4/4, **5/5 lanes PASS** (51.80 s) |
| My 5 lane logs vs the published `logs/*.log` (addresses, temp paths and timings normalised) | Lanes 01, 02, 17e: **0 differing lines**. Lane 12: only ASan `BuildId` lines differ. Lane 07: 2 cases differ in exit code (see N5). |
| Lane 07 run 3 more times | rc=0 each time; the same 2 native pre-fix cases change outcome between runs (N5) |
| Independent check: `xen-blkback.ko` | **Confirmed:** 109 functions, 6,749 instructions, 0 dynamic indirect calls/jumps; a raw `objdump -d -r` grep for `call *`, `jmp *` and thunk references also finds 0 |
| Independent check: `events_base.o` | `__unbind_from_irq` and `handle_irq_for_port`: 0. The **whole object** is not clean: 31 of 87 functions contain dynamic indirect calls/jumps (N1) |
| Independent check: `qrexec-daemon` `.text` | **Confirmed** from the lane-08 log: 4,919 instructions, 0 dynamic indirect calls |
| Trace 45 `.txt` vs `.cast` | Text is byte-identical (10,820 bytes). The `.cast` has 136 events with 51 distinct gaps, the largest 25.55 s, ending at 413.59 s. That matches real arrival times, as `traces/README.md` line 16 says. Totals `249.71 s` and `157.55 s` match the two `run-all-*.json` files and the sum of the per-lane times. |
| Probes against `pc_guard.h`, `elf_cfg_check.py`, `py_ast_boundary_check.py` | See §2 |

---

## 1. Round-2 findings: resolved or not

| ID | Status | What I checked |
|---|---|---|
| B1 XSA-543 as third pre-fix case | **Partly** — see **R1** | `README.md`, `advisories/README.md`, both suite READMEs, the ledger and `00c` now say 3 cases, 64 of 67, "modeled, not live-tested", and quote QSB-126. The lane-04 JSON and proof still disagree with them. |
| B2 "never controlled" on `00a` | **Resolved** | `00a` lines 116–117, `README.md`, ledger, Proof 02 title and the lane-02 JSON all say "not demonstrated; `!SEPARATE_XENHEAP` reuse not tested; cannot be excluded". Proof 02 has no "never" / "invariant" left. |
| B3 SMEP and queue bound | **Resolved in documents; leftovers in code** — see **R5** | `01-HIGH` line 135, ledger M4b, Proof 17b, `README.md` and folder-01 README now say PV `dom0` has no hardware SMEP and bound the decrement by the frontend's queue count. |
| B4 stale logs / verdicts / proof tables | **Partly** — see **R4** | All 21 logs were regenerated at 11:17–11:21, after the last tool change, and none has the old `exit≠0 … pc_in_rx_text=1` line. 16 verdict JSONs and 14 proofs are still dated 07:56, before the tool changes. |
| B5 Trace 33 citation | **Resolved** | Trace 33 has 5 `PROBE_MAPPED=0` lines and 0 `PC_CONTROLLED` tokens. All audited documents now attribute `PC_CONTROLLED = 0` to the standalone model. |
| B6 "67 of 67" and M2 scope | **Resolved** | Wording is now "the analyzed findings in all 67 advisories". QWT `F3` has its own harness. `F4–F7`, `F9` and `PV-F5..F8` are listed as not modeled. M2 is scoped to 9 Linux repos plus the `F3` model. |
| T1 non-executable ELF header | **Resolved** | Self-test case 10 passes in every build above. |
| T2 clang `-fsanitize=function` | **Partly** — see **R2** | `run_all` now calibrates native and sanitizer builds for both compilers. 16 lanes add the flag. Lane 15 does not. |
| T3 `UNKNOWN` state | **Partly** — see **R3** | The field exists and is set correctly. It is never printed, never asserted in the self-test, and no lane reads it. |
| T4 `.o` / `.ko` classification | **Resolved** | A call and a tail-jump through a writable `.bss` function pointer in a `.o` now give rc=1. Retpoline thunk calls give rc=1. |
| T5 stripped binaries | **Resolved (bounded and documented)** | Only `ff e0` in the first `0x250` bytes of `.text` is exempt; a hijackable `jmp` in a stripped `main` was still flagged in my probe. |
| T6 missing `--fn` names | **Resolved** | rc=2 on a missing name; rc=0 with `--allow-missing`. |
| T7 switch-table base | **Documented, but the description overstates** — see N3 | |
| T8 Python AST gaps | **Resolved for the 8 Round-2 probes; new gaps** — see N4 | All 8 Round-2 constructs are now flagged. |
| T9 multi-TU canary | **Resolved** | A two-TU binary reports `canary_hits=1, PC_CONTROLLED=1` under both compilers. |
| Per-lane timeout | **Resolved** | `timeout=180`. A timeout raises an uncaught exception, so the run stops without a summary. It fails closed. |
| D1 case count | **Resolved in documents**; the `run_all` docstring still lists 6 behaviours (R5) | |
| D2 timings | **Resolved** | |
| D3 Trace 45 `.cast` | **Resolved** | Re-recorded with real timestamps and described that way. |
| D4 absolute wording | **Partly** — see **R6** | Fixed in every top-level document. Leftovers in proofs and verdict labels. |
| D5 evidence tier and plain-English line | **Resolved** | `README.md` line 78. |
| D6 §18.9 heading, non-root | **Resolved** | |
| D7 mock `ShellExecuteExW`; lane-07 native pre-fix | **Resolved** | Wording says "non-executing mock … no live Windows qube was run" everywhere I looked. Lane 07 now runs native pre-fix builds under both compilers. |
| D8 M3 wording | **Resolved**, one ambiguous phrase (N9) | |
| D9 lab address / key name in Round-1 review | **Resolved** | Replaced with placeholders. My scan of the suite, ledger and Trace 45 for lab addresses, key file names and private-key headers found none. The only pattern hit is the host-name redaction regex inside `run_all_pc_proofs.py`. |
| D10 Trace 45 Part 2 command | **Resolved** | The full `unshare -m … runuser -u ubuntu …` line is shown. |

---

## 2. Required changes

### R1. Lane 04 still files XSA-543 under "Class C" and "zero cross-boundary `PC` control" (Round-2 B1, blocking)
Round 2 asked: "Make the lane-04 JSON agree with lane-17e." It was half done.
- `verdicts/lane-04-11327-xen-ring-minus1.json`:
  - top-level `pc_control_class` now says "Class D modeled … on 11327-01" (good);
  - but `verdict` is still `ZERO_RING_MINUS1_OR_QUBES_R43_CROSS_BOUNDARY_PC_CONTROL__…`;
  - `qubes_r43_cross_boundary_pc_controlled_pre_fix` is still `0`;
  - `advisory_verdicts[0].pc_control_class` is still "Class C (… data-only P2M RW retention in 11327-01 [XSA-543/QSB-126] …)", and its summary says 11327-01 does not control Xen Ring -1 `RIP` with no caveat.
- `proofs/lane-04-11327-xen-ring-minus1.md` line 8 says the four defects including `11327-01` "are **Class C** inside Ring -1" and that `11327-01` "never controls Xen Ring -1 `RIP`". The table on line 22 of the same file says "Class D".
- Why it matters: this is the one finding with an official bulletin (QSB-126) that says other qubes including `dom0` can be attacked. A stale writable mapping to another domain's page carries the same untested page-reuse question that `00a` now states openly. "Never" is not supported.
- **Fix:** in the JSON, change the `verdict` string and `advisory_verdicts[0]` to match the top-level class, and either set the pre-fix cross-boundary field to the modeled value or rename it so it clearly means "Ring -1 `RIP` inside the function itself". In the proof, change line 8 to the wording `00c` already uses ("`0` indirect branches inside the function itself; Class D modeled; not live-tested; QSB-126 …").

### R2. Lane 15 builds its `pc_guard` harness with Clang UBSan and no `-fno-sanitize=function` (Round-2 T2, blocking)
- `lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py` lines 219–228 compile `test_pc_gpgsign_jcat.c` (which includes `pc_guard.h` and uses `pc_poison_with_canary_fn`) with `clang -O1 -fsanitize=address,undefined -fno-sanitize-recover=all`. It is the only lane with a Clang + UBSan `pc_guard` build that lacks the flag.
- I compiled the suite's own self-test with exactly those flags: **rc=5**, the canonical wild-pointer case is misreported.
- `reproducers/pc-control-proofs/README.md` line 36 says "lanes that run Clang UBSan pass `-fno-sanitize=function`". That is false for lane 15.
- Effect today: none that I could find. Lane 15 also has a native `gcc` build, and the lane passes.
- **Fix:** add the flag in lane 15 (one line, or reuse the helper lanes 07 and 12 already have), then regenerate that lane's log.

### R3. The "unknown" state exists in the struct but nowhere a reader can see it (Round-2 T3, blocking)
- `pc_guard.h` header comment, lines 13–14: "adds `pc_unknown = 1` … printing `msg_valid=%d` explicitly". `pc_guard_print_report()` prints neither `msg_valid` nor `pc_unknown`.
- My probe (`_exit(1)` with no canary, default-action `abort()`, `SIGKILL`, and a wild jump after the code under test reset `SIGSEGV` to default) gives `msg_valid=0 pc_unknown=1` in the struct, and the printed line is `… pc=0x0 addr=0x0 pc_in_rx_text=0 … PC_CONTROLLED=0`.
- The published logs contain **92 such lines** across 8 lanes (04: 8, 05: 16, 06: 18, 07: 16, 08: 10, 12: 12, 15: 2, 17c: 10). Each prints `PC_CONTROLLED=0` for a run where the guard saw nothing, and several lane summaries then count them, for example "PASS (gcc pre-fix ASan/UBSan): … heap-buffer-overflow (canary_hits=0, PC_CONTROLLED=0)".
- No file under any `lane-*` directory reads `pc_unknown`. Five harnesses read `msg_valid`, and they use it to *accept* the no-telemetry case pre-fix.
- The self-test has no case that expects `pc_unknown == 1`.
- The README does describe the state (line 36), so this meets the "document as a limit" bar. The header comment is still wrong, and the printed lines still say `0` where the tool's own answer is "unknown".
- **Fix (small):** print `msg_valid=%d` and, when set, `PC_CONTROLLED=UNKNOWN` (or append `pc_unknown=1`) in `pc_guard_print_report()`; add one self-test case; correct the header comment. Then lane summaries for sanitizer-stopped pre-fix runs should say "sanitizer stopped the run before any branch; `PC` state not observed" and point to the native run or the disassembly as the evidence.

### R4. Verdict JSONs and proofs that were not regenerated still carry the old `pc_in_rx_text` value (Round-2 B4, blocking)
- Tool changes landed at 10:49 (`pc_guard.h`), 10:57 (`elf_cfg_check.py`) and 11:05 (`py_ast_boundary_check.py`). Logs were regenerated after that. **16 of 21 verdict JSONs and 14 of 21 proofs are dated 07:56:45.**
- Concrete mismatch: the top-level field `pc_in_rx_text_pre_fix` is `1` in the verdict JSONs of lanes 05, 06, 07 and 17c, while the regenerated logs of those same lanes print `pc_in_rx_text=0` for 16, 18, 16 and 10 pre-fix lines.
- **Fix:** regenerate or hand-correct the affected verdict fields (state the value per build type: native vs sanitizer), then refresh `SHA256SUMS.txt`.

### R5. Leftovers of the SMEP argument and the 6-case list in code (Round-2 B3 / D1)
- `run_all_pc_proofs.py` line 21 (docstring): "Linux SLUB +512 freeptr & **SMEP** upper-word wrap". Round 2 named this docstring. Lines 8–14 of the same docstring still list 6 calibration behaviours; the self-test has 10.
- `lane-17-obscure-m4b-m5-kernel-slub-callbacks/tests/test_pc_obscure_slub_callbacks.c` lines 593–602: six comments still read "canonical userspace -> SMEP #PF!", 200 lines below the comment at 375–376 that correctly says SMEP is not active in PV `dom0`. Program output and logs are clean (no SMEP text).

### R6. Absolute wording survives one level down (Round-2 D4 / B5)
The advisories say "not observed on the tested paths". Their own proofs and verdict labels still say more:
- `proofs/lane-01-11315-blkback.md` line 3 and 11: "Direct `PC` Control **Structurally Absent**"; line 17: the patch "**guarantees** zero post-free dereference and zero `PC` control".
- `proofs/lane-05-xen-s1-p1.md` line 5: "every patched path **guarantees** zero … `PC` control"; its JSON verdict is `…_GUARANTEED_ZERO_OOB_UAF_PC_CONTROL_POST_FIX`.
- `verdicts/lane-17-obscure-m2-m8-format-signext.json`: `pc_control_class = NONE_PROVEN_ABSENT`.
- `proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md` line 6: the USB controller "can **never** DMA into Xen hypervisor `.text`, `dom0` memory, or any sibling qube's RAM"; line 11: a grantee "can never retain" the mapping post-fix; line 14: "**guaranteeing** `PROBE_MAPPED = 0` in both CPU EPT and shared VT-d/AMD-Vi IOMMU P2M tables". These come from a standalone model plus one live EPT probe (Trace 33).
- `proofs/lane-12-qwt-splitgpg-c.md` line 64 heading: "Post-Fix Zero-Hit Absence Guarantee". `verdicts/lane-13-…json`: "guarantee 0 memory corruption, 0 PC control".
- **Fix:** same replacement Round 2 asked for: "not observed on the tested paths, models and binaries".

### R7. `run_all_pc_proofs.py` cannot be executed directly
- Line 1 is `import re`; the `#!/usr/bin/env python3` line is line 2. The file is mode `0755`.
- Running a copy directly gives `Exec format error` from `execve`, and a shell then tries to run the Python source as a shell script (`import: not found`, followed by the docstring as a command). On a desktop with ImageMagick installed, `import re` is a real screenshot command.
- Every documented command uses `python3 -B …`, which works, so no published instruction is broken.
- **Fix:** move `import re` below the docstring with the other imports.

---

## 3. Non-blocking notes

- **N1. Folder-01 README overstates `events_base.o`.** `advisories/01-in-qubes-threat-model-qsb/README.md` line 24 says `01-HIGH` "has `0` indirect calls in `events_base.o`/`xen-blkback.ko`". True for `xen-blkback.ko` (all 109 functions) and for the two named functions in `events_base.o`; the whole object has them in 31 of 87 functions. The advisory itself and the root README scope this correctly. Copy their wording.
- **N2. What `PC_CONTROLLED=0` from `pc_guard.h` means should be stated once.** The guard reports control in three situations: the canary function ran, the fault address is outside every `r-x` mapping, or the faulting instruction is an indirect branch or return. A hijack to valid executable code that does not fault is not seen. My probes: a call redirected to libc `_exit` gives `exit=0 … PC_CONTROLLED=0`; a call into the middle of another function gives `PC_CONTROLLED=0`; a call into a fresh `rwx` page holding `ret` gives `PC_CONTROLLED=0`. This is fine for the suite because the lanes poison with canary or sentinel values, but the README "Scope & limits" entry should say so. In the other direction the guard is conservative: `call *0x18(%rax)` with a NULL base is reported as `PC_CONTROLLED=1` although it is a plain NULL load, and `leave` (`0xc9`) is counted as a return.
- **N3. `elf_cfg_check.py` limits not yet written down.**
  - GOT/PLT slots are always counted as fixed, whatever the RELRO state. Probe: a `-fno-plt -z norelro` binary whose `direct()` reaches `puts` through a **writable** `.got` (`jmp *…(%rip)`) passes `--assert-zero-indirect-calls` with rc=0. The README says the tool classifies "Full-RELRO vs writable RIP-relative slots"; that holds for non-GOT sections only. GOT overwrite is covered separately by M3, so say that here.
  - The README says the switch-base check "scans the straight-line basic block". In that same block it only notices a two-operand write to the 64-bit register name. Probes: `mov %esi,%edx` and `push %rsi; pop %rdx` before the `movslq` are both accepted as a verified `.rodata` switch (rc=0); `mov %rsi,%rdx` is caught (rc=1); an overwrite in an earlier block is accepted (documented). Compiler output will not contain these patterns, so this is latent.
- **N4. `py_ast_boundary_check.py` is a pattern list, not a proof.** README line 40 says it "Proves Python-level AST properties". Of 20 further constructs I tried, 11 are not flagged: `subprocess.getoutput()` and `getstatusoutput()` (both run a shell), `os.spawnlp(…, "sh", "-c", x)`, `os.posix_spawn("/bin/sh", …)`, `asyncio.subprocess.create_subprocess_shell()`, `e = eval; e(x)`, `s = os.system; s(x)`, `self.sp.run(x, shell=True)`, `getattr(builtins, "ev"+"al")`, `subprocess.run(args=["sh","-c",x])`, `types.FunctionType(code, {})()`, `jinja2.Template(x)`, and `Popen(c, **kw)` (the last one is documented). A grep of 11 key Qubes Python repos in the lab mirror found no non-test use of `getoutput`, `getstatusoutput`, `os.spawn*` or `posix_spawn`, so I see no effect on current verdicts. Say "flags a fixed list of patterns; no finding is not a proof".
- **N5. Two lane-07 native pre-fix cases are not deterministic.** Across the published log and my 4 runs, `39_MED_S3_01_usbip_host_unlink_uaf` ends `exit=0` or `SIGSEGV`, and `48_MED_0002_stub_rx_num_urbs_read` ends `exit=0` or `SIGABRT`, differently per run and per compiler. The lane passes either way because it accepts any outcome with `PC_CONTROLLED=0`, and the ASan builds of the same cases are stable. The published per-case exit codes for these two cases therefore will not reproduce exactly; say so in the lane-07 proof.
- **N6. One tier slip in the root README.** `README.md` line 84 says QWT `F3` `%n` "**is blocked by** Windows UCRT's default". Every other document says "modeled under". No Windows qube was run. Supporting facts I checked in the lab mirror: `qubes-windows-utils` builds with Visual Studio 2022 project files, and neither it nor `qubes-core-agent-windows` calls `_set_printf_count_output`. Use "modeled".
- **N7. The headline count should mention the harness-only hits.** "Not observed in 64 of 67" is the README's summary, but the suite's own verdicts record `PC_CONTROLLED=1` in three more places that are not counted: lane 06 (three QEMU callbacks inside the qube's own stubdomain, when the unit harness poisons the freed object), lane 10 (local, in-qube PipeWire teardown) and lane 04 (upstream standalone `xenstored`, blocked on Qubes R4.3). Each is disclosed in its proof and advisory, and the ledger's Class B and Class C rows explain the rule. One sentence in the README would stop a reader from finding these and thinking they were hidden.
- **N8. Plain English.** The README's opening sentence for this section is clear. The three bullets under it run to several hundred words each of offsets, symbol names and flags. Consider keeping one short sentence per case in `README.md` and leaving the detail to the ledger.
- **N9.** Proof 17a line 20: "Intel CET `IBT, SHSTK` on signed FC41 `qubes-guid`, `pacat-simple-vchan`, and `qemu-system-i386`" reads as if all three were signed RPMs. Only `qubes-guid` is; the table below it is correct.
- **N10. Small items.** The lane-05 log prints "`19/18` p1-xen-419 patch SHA-256 digests verified". The self-test prints "10/10" unconditionally although case 9 is compiled only on x86-64. `SHA256SUMS.txt` covers `logs/`, `proofs/`, `verdicts/` and `reviews/` but not the suite source or Trace 45.
- **N11. Lane 13 writes temporary directories inside the repository.** `lane-13-core-admin-restore-dispvm/tests/test_pc_core_admin_suite.py` calls `tempfile.TemporaryDirectory(dir=LANE_DIR)` in 11 places, so every run creates and removes `tmp*` directories next to `tests/` (the lane directory's modification time moves on each run; that is what I saw during another session's run). They are removed on normal exit, but this contradicts the `run_all` docstring ("zero binaries or caches touch the repo") and README line 25 ("strictly inside `/tmp/pc_*`"), fails on a read-only checkout, and leaves litter if a run is killed. Point them at the scratch directory instead, or correct the two sentences.

---

## 4. What holds up (verified in this review)

- `pc_guard.h` catches every one of its 10 calibration cases in 26 build configurations, and correctly reports a return-address overwrite with a non-canonical value, a NULL call, a jump into a non-executable ELF header, and a canary reached from a second translation unit.
- `elf_cfg_check.py` now fails on indirect calls through writable pointers in relocatable objects, on retpoline thunk calls, and on missing function names.
- `py_ast_boundary_check.py` flags all 8 constructs Round 2 listed.
- The 5 lanes I re-ran pass and reproduce the published logs apart from the two lane-07 cases in N5.
- The headline numbers I re-derived are right: `xen-blkback.ko` 109 functions with 0 indirect branches; `qrexec-daemon` 4,919 instructions with 0 dynamic indirect calls; Trace 45 totals and timings.
- `00a`, `00c`, `01-HIGH` and advisory 40 now describe their `PC` findings at the tier that was actually shown: lab-assisted, modeled, mock, or not observed. `01-HIGH` keeps "we do not claim RCE is impossible".
- Trace 45 shows the exact commands, including the fail-closed check, and its `.cast` is a real-time recording of the same text.
- No lab address, key file name or private-key material is present in the suite, ledger, reviews or Trace 45.

## 5. Required before sign-off

1. R1: make the lane-04 JSON and proof agree with `00c` and lane 17e.
2. R2: add `-fno-sanitize=function` to the lane-15 Clang build; regenerate its log.
3. R3: print the unknown state, add a self-test case, correct the header comment.
4. R4: bring the 07:56 verdict JSONs (at least lanes 05, 06, 07, 17c) in line with the regenerated logs; refresh `SHA256SUMS.txt`.
5. R5–R7: remove the SMEP leftovers and the 6-case list, replace the remaining "guarantee / never / structurally absent / proven absent" wording, and fix the `import re` line.

After these, I would expect a `PASS` without another full review; a diff check of the touched files is enough.

## 6. Cleanup

All scratch files were under `/tmp/pc_rev_fable3_work` on the AWS host and have been removed. Suite temp directories (`/tmp/pc_all_*`, `/tmp/pc_lane*`) were cleaned by the suite itself. No file under `tracker-wt` was modified. This review file is outside `tracker-wt`.
