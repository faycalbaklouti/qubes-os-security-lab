# dom0 denial of service: one qube can stall memory balancing, or grow a dom0 process without limit

> **Upstream (checked 12 December 2026):** [`QubesOS/qubes-core-qubesdb#88`](https://github.com/QubesOS/qubes-core-qubesdb/pull/88) (open).

> **Second review pass (30 November 2026): moved out of the Qubes threat-model folder.** Availability only. The qmemman parser bug was shown on the installed dom0 code but was not triggered from a running qube. **The first QubesDB patch was withdrawn:** its limits were shared with dom0's own writes, so a qube could block them. The rebuilt [`qubes-core-qubesdb.patch`](../../patches/qubes-core-qubesdb.patch) counts only what the qube itself wrote, never refuses dom0's writes, and answers a qube over its limit with an error instead of exiting. The qmemman fix stays in [`qubes-core-admin.patch`](../../patches/qubes-core-admin.patch). Decisions and evidence for each claim: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

| | |
|---|---|
| **Severity** | **MEDIUM operational availability DoS** (default-install, zero-interaction, cross-boundary `dom0` DoS; outside the QSB bar per Qubes's XSA DoS policy; historical `LOW` filename retained so links do not break) |
| **Qubes threat model** | Outside, as decided in the second review pass: availability only. The Qubes project's XSA tracker says it does not classify mere denial-of-service attacks as affecting the security of Qubes. |
| **How it was proven** | Part 1: the installed dom0 code on the live Qubes 4.3.2 lab raises the error when given the bad value. Part 2: source review only. |
| **Hostile review** | Second pass: the Claude lane confirmed both mechanisms, and Gemini placed both outside the threat model as LOW (ledger rows QSB07-QMEMMAN and QSB07-QUBESDB). The ledger moved both out of the threat-model folder. |
| **Fix** | Part 1: [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch). Part 2: [`patches/qubes-core-qubesdb.patch`](../../patches/qubes-core-qubesdb.patch), rebuilt in the second pass (8 commits; only a qube's own writes count against its limits). **5 December 2026:** the Part 1 commit is strict-`git am`-verified as commit 1/2 of [`pass2-unified/qubes-core-admin-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-r43.patch) (identical `git patch-id` on `main`). The Part 2 limit commits (7/8 and 8/8) have **no** verified successor: they do not apply on top of the verified `11322` + `s6` QubesDB patches, and [`pass2-unified/qubes-core-qubesdb-pass2-*`](../../patches/verified/post-saturation/pass2-unified/README.md) carries only commits 1/8–4/8. |

## Plain-English summary

**Part 1: stalling the memory manager.** dom0 runs a service (`qmemman`) that moves spare memory between qubes. Each qube reports how much memory it uses by writing a number into a place it owns. dom0 accepts any string of digits, with no length limit. A number about 310 digits long makes the calculation fail with an error. The bad value stays in place, so every later balancing round fails too. While this lasts, memory is no longer rebalanced, and a new qube that needs memory freed for it cannot start. Shutting down the offending qube ends it.

**Part 2: unlimited memory growth.** Each running qube has a small helper process in dom0 (`qubesdb-daemon`) that stores key and value settings for it. The qube itself is allowed to write entries. There is no cap on how many. A compromised qube can keep writing new entries and make its helper process in dom0 grow until dom0 runs short of memory.

## Affected shipped packages

Tested on Qubes OS 4.3.2 updated from the `current` and `security-testing` repositories:

| Part | Where | Package | What we know |
|---|---|---|---|
| 1 | dom0 | `qubes-core-dom0-4.3.53-1.fc41.noarch` | The error was raised by this installed package on the live lab. |
| 2 | dom0 | `qubes-db-dom0-4.3.3-1.fc41.x86_64` | Installed on the lab. The missing limit was read in the source; tag `v4.3.3` has no entry or size cap in `daemon/db-core.c`. Not reproduced. |

## Real-world impact

- **Who can attack:** any running qube that is compromised. No user action is needed.
- **Part 1 effect:** memory balancing stops for the whole system and qubes that need memory freed cannot start, until the offending qube is shut down. Running qubes keep running.
- **Part 2 effect:** dom0 memory use grows. In the worst case dom0 runs out of memory. The second review noted that a systemd memory limit on the service would contain it.
- **Limits:** nothing is read or modified across qubes. The attacker gains no access.

## Step-by-step verification

> **Second review pass:** the test files named below belong to the first version of the patch. For the rebuilt patch, follow its [evidence summary](../../verification/adversarial-review/second-pass/patch-evidence/qubes-core-qubesdb/summary.md).

**Part 1.**

What was shown live, in dom0 of the updated lab ([`traces/04-qmemman-310-digit-dom0-freeze.txt`](../../traces/04-qmemman-310-digit-dom0-freeze.txt), replay [`.cast`](../../traces/04-qmemman-310-digit-dom0-freeze.cast)):

```
$ python3 -c 'import qubes.qmemman.algo as a; d=type("D",(),{"domid":"9","mem_used":a.sanitize_and_parse_meminfo("9"*310),"mem_max":2**31})(); a.pref_mem(d)'
  File "/usr/lib/python3.13/site-packages/qubes/qmemman/algo.py", line 56, in pref_mem
    mem_used = dom.mem_used * CACHE_FACTOR
OverflowError: int too large to convert to float
```

This runs the installed parser and calculation in a separate Python process. It does not touch the running memory manager, so it is safe to run. The same traceback appears in the full live capture, [`traces/01`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 203-206.

What the first review added: on the base source, both the balancing function and the function that frees memory for a new qube raise this error once one qube has a poisoned value.

What was not shown: a real qube writing the value and a real qube start then failing. The value is 310 bytes long, and the Xen audit found that the store dom0 uses for these values accepts entries up to 2,048 bytes.

**Part 2.** Source review only. The path is: a qube sends a write command over its channel to dom0, `daemon/db-cmds.c:734-737` hands it to `handle_write()`, and `daemon/db-core.c:92-161` stores it. Each entry can have a key of up to 63 bytes and a value of up to 3,071 bytes. Nothing counts entries or bytes. No live `dom0` OOM capture was run; the fix is verified by the C AddressSanitizer/UBSan test harness `tests/test_qubesdb_caps.c` (`PASS_QUBESDB_CAPS_ASAN`).

To check your own system, see [Check and recover: dom0 memory manager](../WORKAROUNDS.md#13-dom0-memory-manager-check-and-recover).

## Verified fix

> **Second review pass:** this section describes the first versions. The Part 1 fix is in the rebuilt `qubes-core-admin.patch`. The Part 2 patch described below (commits `df548f2` + `744b162`) was withdrawn because its limits were shared between a qube's writes and dom0's own writes; the rebuilt patch counts only the qube's own writes and answers a qube over its limit with an error ([evidence](../../verification/adversarial-review/second-pass/patch-evidence/qubes-core-qubesdb/summary.md)).

**Part 1:** [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch) (commit `5995681`). In `qubes/qmemman/algo.py` a reported value longer than 16 digits is now rejected, the same way a non-numeric value already was.

How it was tested: 7 tests in `qubes/tests/test_security_hardening.py`, of which `test_m1_oversized_meminfo_rejected_no_overflow` covers this bug. All 7 fail on the unpatched code and all 7 pass with the patch. This was run again against commit `5995681` while this page was written.

Things a maintainer should know before applying it:

- The patch is one commit that touches 13 files and also fixes six unrelated dom0 issues, described in [dom0: `qubesd` can fail to start or save](11-LOW-dom0-qubesd-startup-and-save-failures.md). The first review called it "not minimal". For this advisory only the change to `qubes/qmemman/algo.py` is needed.
- The first review read an earlier revision of this patch. It found the changes for this bug and for three of the others correct, and did not audit 9 of the 13 files.

**Part 2:** [`patches/qubes-core-qubesdb.patch`](../../patches/qubes-core-qubesdb.patch) (commits `df548f2` + `744b162`). Adds overflow-safe `size_t` math and a 16 MiB cap (`BUFFER_SIZE_MAX`) in `daemon/buffer.c`, checks all four `buffer_append()` callers and `handle_write()` in `daemon/db-cmds.c` (disconnecting peers cleanly on overflow), and enforces per-daemon limits of 16,384 entries (`QDB_MAX_ENTRIES`), 16 MiB total stored value bytes (`QDB_MAX_TOTAL_BYTES`), and 4,096 watches (`QDB_MAX_WATCHES`) in `daemon/db-core.c`. Hostile-reviewed in `verification/adversarial-review/05-gemini-carbon-tcb-and-c-patch-challenge.md` and verified with `tests/test_qubesdb_caps.c` under `-Wall -Wextra -Werror -fsanitize=address,undefined` (`PASS_QUBESDB_CAPS_ASAN`, zero leaks); not live-reproduced via `dom0` OOM.

## Immediate workaround

**Part 1.** There is no tested way to prevent it before the fix. Recovery is simple: shut down the offending qube, and balancing resumes. If you do not know which qube it is, shut down the least trusted running qubes first.

One idea that is sometimes suggested is to turn off memory balancing for untrusted qubes with `qvm-prefs <qube> maxmem 0`. The first review marked that as unverified, and it was not tested here, so it is not offered as a workaround.

**Part 2.** No workaround was tested. Shutting down the qube ends its helper process in dom0 and frees the memory.

Commands for the self-check: [WORKAROUNDS.md, section 13](../WORKAROUNDS.md#13-dom0-memory-manager-check-and-recover).

## Technical details

| Item | Location | Notes |
|---|---|---|
| No length limit on the reported value | `qubes/qmemman/algo.py:42-44` | `isdigit()` is the only check before `int(...) * 1024`. |
| Overflow | `qubes/qmemman/algo.py:56` | `dom.mem_used * CACHE_FACTOR` converts to float. About 306 digits or more overflow; 300 digits still work. |
| Error is swallowed, value stays | `qubes/tools/qmemmand.py:167` | The service catches the error and keeps running, so it never exits and is never restarted. |
| Unlimited entries | `qubes-core-qubesdb`, `daemon/db-cmds.c:734-737`, `daemon/db-core.c:92-161` | Writes from the qube are accepted for any valid path. |

## What the reviews said

- First review ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md)): Part 1 "confirmed (DoS only)", to be kept in the threat-model folder only "if DoS is accepted". It also rejected an earlier workaround that relied on systemd restarting the service, because the service never exits.
- Second review ([`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md), "Missed" item 1): found Part 2 and rated it MEDIUM, denial of service.

Original first-pass audit notes: [`audit/phase1/core-admin.md`](../../audit/phase1/core-admin.md) and [`audit/phase1/qubesdb.md`](../../audit/phase1/qubesdb.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** **`lane-11-11322-qubesdb-unpacker-p5`:** Class A1 / Class B (`0` dynamic indirect calls across 13 compiled `.o` objects; `72/72` runs `PC_CONTROLLED = 0` pre & post); **`lane-13-core-admin-restore-dispvm`:** Class A2 (memory-safe Python 3 / Admin API / Pillow PNG logic — `PC_CONTROLLED = 0` on tested paths and `0` command executions both pre-fix and post-fix)
- **What the proof shows:** In plain English: `#11322` only copied 35–45 unzeroed stack/padding bytes out of a fixed 72-byte `struct qdb_hdr` (a read-only disclosure with zero memory write), and the unpacker, UTF-8, GPT, `parse_socket_ident`, `input-proxy`, and `#![forbid(unsafe_code)]` `qubes-rpm-oxide` bugs never divert `RIP`. `elf_cfg_check.py` across `qubesdb-daemon`, `libqubesdb.so`, and 15 compiled `.o` objects confirms **`0` dynamic indirect calls** in `qdb-client.o`, `db-cmds.o`, `unpack.o`, `qfile-unpacker.o`, `qfile-dom0-unpacker.o`, `unicode.o`, `gptfixer.o`, `input-proxy-{sender,receiver}.o`, and `qrexec-agent.o`. Obscure-mechanism suites ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`/`M8`, [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M9`/`M11`) also confirm `0` `%n` format strings, `AT_SECURE=1` `LD_PRELOAD` scrubbing, and `O_CREAT | O_EXCL | O_NOFOLLOW` rejection of `.bashrc` and `/proc/self/mem` symlinks (`72/72` `pc_guard` runs `PC_CONTROLLED = 0`).

In plain English: these `qubesd`, disposable-firewall, backup-restore, `qmemman`, and app-icon bugs live in Python 3 logic and XML/tag state, so they do not perform native memory writes on the tested Python/shell paths (`PC_CONTROLLED = 0` observed) or hijack `RIP`. `py_ast_boundary_check.py` across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC) confirms **`0` `ctypes` pointer writes, `0` `eval`/`exec`/`compile`, `0` `pickle`/`marshal`, and `0` guest-interpolated `shell=True` calls**, while obscure-mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`) confirm Jinja2 `autoescape=True` SSTI immunity, `lxml` external-entity (`XXE`) rejection, and `.bashrc`/`/proc/self/mem` symlink rejection in `appicons_create` (`13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0` pre & post).
- **Proof artifacts & recorded trace:** [`lane-11-11322-qubesdb-unpacker-p5.md`](../../verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md), [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) (JSON verdict: [`lane-11-11322-qubesdb-unpacker-p5.json`](../../verification/pc-control-proofs/verdicts/lane-11-11322-qubesdb-unpacker-p5.json), [`lane-13-core-admin-restore-dispvm.json`](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
  ```

