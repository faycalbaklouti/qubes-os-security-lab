# <a name="dom0-denial-of-service-one-qube-can-stall-memory-balancing-or-grow-a-dom0-process-without-limit"></a>dom0 denial of service: a qube may stall memory balancing, and can grow a dom0 process without limit

A compromised qube can probably stop dom0 from rebalancing memory for the whole system, and it can make its helper process in dom0 grow without limit. The memory manager installed in dom0 fails on a reported value about 310 digits long, which a qube may write, but a qube doing so was not shown. The growth was shown on bare metal: 40,000 writes from one qube grew its helper process from 2,124 to 124,000 KiB. Nothing is read or changed across qubes. If new qubes stop starting, shut down your least trusted running qubes, as [WORKAROUNDS.md, section 13][wa13] describes.

These bugs are not security vulnerabilities under the Qubes threat model, because they affect availability only. The Qubes project's XSA tracker says it does not classify mere denial-of-service attacks as affecting the security of Qubes OS. They are still worth fixing because any qube of a default installation can reach them without user action.

| Status | 15 December 2026 |
|---|---|
| Severity | MEDIUM as an availability problem: default install, no user interaction, a qube affecting dom0 |
| Threat model | Outside: availability only |
| Shown by | Part 1: the installed dom0 code on a live Qubes OS 4.3.2 system raises the error when given the bad value. Part 2: live on bare metal, before and after pull request #88. |
| Upstream | Part 2: pull request [qubes-core-qubesdb#88][pr88], open |
| Fix | Patches in this repository for both parts, see [Verified fix](#verified-fix) |
| Workaround | None that prevents it. Recovery: [WORKAROUNDS.md, section 13][wa13]. |

## Plain-English summary

### Part 1: stalling the memory manager

dom0 runs a service (`qmemman`) that moves spare memory between qubes. Each qube reports how much memory it uses by writing a number into a place it owns. The memory manager checks only that the value is made of digits, not how long it is. A number about 310 digits long makes the calculation fail with an error. From the source, the bad value stays in place, so later balancing rounds would probably fail too.

While this lasts, memory would no longer be rebalanced, and a new qube that needs memory freed for it could not start. Shutting down the offending qube should end it. None of this was observed on a running system.

### Part 2: unlimited memory growth

Each running qube has a small helper process in dom0 (`qubesdb-daemon`) that stores key and value settings for it. The qube itself is allowed to write entries. There is no cap on how many. A compromised qube can keep writing new entries and make its helper process in dom0 grow until dom0 runs short of memory.

## Affected shipped packages

Tested on Qubes OS 4.3.2 updated from the `current` and `security-testing` repositories:

Part 1 is in dom0, in `qubes-core-dom0-4.3.53-1.fc41.noarch`. This installed package raised the error on the live test system.

Part 2 is in dom0, in `qubes-db-dom0-4.3.3-1.fc41.x86_64`, which is installed on the test system. The missing limit is in the source: tag `v4.3.3` has no entry or size cap in `daemon/db-core.c`. On 12 December 2026 it was reproduced on bare metal with a build of `v4.3.4`, the base of pull request #88 ([proof][proof88]).

## Real-world impact

| Question | Answer |
|---|---|
| Who can attack? | Any running qube that is compromised. No user action is needed. |
| Part 1 effect | Inferred from the installed calculation and the source, not observed: memory balancing would stop for the whole system, and qubes that need memory freed could not start until the offending qube is shut down. Running qubes would keep running. |
| Part 2 effect | dom0 memory use grows. In the worst case dom0 runs out of memory. The second review noted that a systemd memory limit on the service would contain it. |
| Limits | Nothing is read or modified across qubes. The attacker gains no access. |

## Step-by-step verification

The harness file names in this section, such as `tests/test_qubesdb_caps.c`, belong to the first version of the patch. For the rebuilt patch, follow its [evidence summary](../../verification/adversarial-review/second-pass/patch-evidence/qubes-core-qubesdb/summary.md).

### Part 1

This was shown live, in dom0 of the updated test system ([`traces/04-qmemman-310-digit-dom0-freeze.txt`](../../traces/04-qmemman-310-digit-dom0-freeze.txt), replay [`.cast`](../../traces/04-qmemman-310-digit-dom0-freeze.cast)):

```text
$ python3 -c 'import qubes.qmemman.algo as a; d=type("D",(),{"domid":"9","mem_used":a.sanitize_and_parse_meminfo("9"*310),"mem_max":2**31})(); a.pref_mem(d)'
  File "/usr/lib/python3.13/site-packages/qubes/qmemman/algo.py", line 56, in pref_mem
    mem_used = dom.mem_used * CACHE_FACTOR
OverflowError: int too large to convert to float
```

This runs the installed parser and calculation in a separate Python process. It does not touch the running memory manager, so it is safe to run. The same traceback appears in the full live capture, [`traces/01`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 203-206.

The first review added one finding. On the base source, both the balancing function and the function that frees memory for a new qube raise this error once one qube has a poisoned value.

What was not shown: a real qube writing the value and a real qube start then failing. The value is 310 bytes long, and the Xen audit found that the store dom0 uses for these values accepts entries up to 2,048 bytes.

### Part 2

On 12 December 2026 the growth was shown on bare-metal Qubes OS 4.3.2, with KSM off in dom0 ([proof][proof88]). As root in a test qube, `qubesdb-write` stored 40,000 entries of 3,000 bytes. With a build of `v4.3.4`, the base of pull request [#88][pr88], the helper process of that qube in dom0 grew from 2,124 to 124,000 KiB and kept all 40,000 entries. With the pull request it grew to 19,040 KiB and stopped at 5,592 entries, its 16 MiB value quota. A dom0 out-of-memory crash was not triggered, and the quota for queued replies was not exercised.

In the source, a qube sends a write command over its channel to dom0. The code at `daemon/db-cmds.c:734-737` hands it to `handle_write()`. Then the code at `daemon/db-core.c:92-161` stores it. Each entry can have a key of up to 63 bytes and a value of up to 3,071 bytes. Nothing counts entries or bytes.

The first version of the fix was verified by the C AddressSanitizer/UBSan test harness `tests/test_qubesdb_caps.c` (`PASS_QUBESDB_CAPS_ASAN`). The rebuilt patch has its own tests, listed in its [evidence summary](../../verification/adversarial-review/second-pass/patch-evidence/qubes-core-qubesdb/summary.md).

To check your own system, see [Check and recover: dom0 memory manager][wa13].

## Verified fix

Part 1 is fixed by the first commit of the current `qubes-core-admin.patch`. The first Part 2 patch was withdrawn in the second review pass and rebuilt, as [Part 2](#part-2-the-qubesdb-limits) explains.

### Part 1: the memory manager

Commit `1dd5be1` fixes the memory manager. It is the first of the 4 commits in [`patches/qubes-core-admin.patch`][p-admin]. In `qubes/qmemman/algo.py` a reported value longer than 16 digits is now rejected, the same way a non-numeric value already was.

It was tested with 7 tests in `qubes/tests/test_security_hardening.py`, of which `test_m1_oversized_meminfo_rejected_no_overflow` covers this bug. All 7 fail on the unpatched code and all 7 pass with the patch. This was run against `5995681`, an earlier revision of the same commit, and the result was recorded on 30 November 2026.

On 5 December 2026 the Part 1 commit was verified with strict `git am` as commit 1/2 of [`pass2-unified/qubes-core-admin-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-r43.patch). It has an identical `git patch-id` on `main`.

That commit touches 13 files. It also fixes six unrelated dom0 issues, described in [dom0: `qubesd` can fail to start or save](11-LOW-dom0-qubesd-startup-and-save-failures.md). The first review called it "not minimal". For this advisory only the change to `qubes/qmemman/algo.py` is needed. The first review also read an earlier revision of this patch. It found the changes for this bug and for three of the others correct, and did not audit 9 of the 13 files.

### Part 2: the QubesDB limits

The first Part 2 patch was [`patches/qubes-core-qubesdb.patch`][p-qdb] at commits `df548f2` + `744b162`. It was withdrawn because its limits were shared between the writes of a qube and the writes of dom0 itself, so a qube could block the writes of dom0. The rebuilt patch has 8 commits, from `c6b55f3` to `8256174`. It counts only what the qube itself wrote, never refuses a write by dom0, and answers a qube over its limit with an error instead of exiting ([evidence](../../verification/adversarial-review/second-pass/patch-evidence/qubes-core-qubesdb/summary.md)).

Pull request [qubes-core-qubesdb#88][pr88] is a separate implementation of limits per qube. In its live run of 12 December 2026, dom0 refused further writes at the quota. `qubesdb-write` in the qube still reported success, and the qube kept all 40,000 entries in its own copy ([proof][proof88]).

In this repository, the Part 2 limit commits (7/8 and 8/8) have **no** verified successor. They do not apply on top of the other verified QubesDB patches: the fix for the stack leak of [page 18](18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md) and the QubesDB part of the IPC saturation series. [`pass2-unified/qubes-core-qubesdb-pass2-*`](../../patches/verified/post-saturation/pass2-unified/README.md) carries only commits 1/8 to 4/8.

<details>
<summary>What the withdrawn first version changed (superseded)</summary>

The first version made these changes:

In `daemon/buffer.c` it added overflow-safe `size_t` math and a 16 MiB cap (`BUFFER_SIZE_MAX`).

In `daemon/db-cmds.c` it checked all four `buffer_append()` callers and `handle_write()`, disconnecting peers cleanly on overflow.

In `daemon/db-core.c` it enforced three limits per daemon. `QDB_MAX_ENTRIES` allowed 16,384 entries, `QDB_MAX_TOTAL_BYTES` 16 MiB total stored value bytes, and `QDB_MAX_WATCHES` 4,096 watches.

It was verified with `tests/test_qubesdb_caps.c` under `-Wall -Wextra -Werror -fsanitize=address,undefined` (`PASS_QUBESDB_CAPS_ASAN`, zero leaks). It was not live-reproduced via `dom0` OOM. Its hostile review is linked under [Review records](#review-records).

</details>

## Immediate workaround

For Part 1 there is no tested way to prevent it before the fix. Shutting down the offending qube should remove the value and let balancing resume. This was not tested. If you do not know which qube it is, shut down the least trusted running qubes first.

One idea that is sometimes suggested is to turn off memory balancing for untrusted qubes with `qvm-prefs <qube> maxmem 0`. The first review marked that as unverified, and it was not tested here, so it is not offered as a workaround.

For Part 2 no workaround was tested. Shutting down the qube ends its helper process in dom0 and frees the memory.

Commands for the self-check: [WORKAROUNDS.md, section 13][wa13].

## Technical details

The reported value has no length limit: in `qubes/qmemman/algo.py:42-44`, `isdigit()` is the only check before `int(...) * 1024`.

The overflow is at `qubes/qmemman/algo.py:56`, where `dom.mem_used * CACHE_FACTOR` converts to float. About 306 digits or more overflow. 300 digits still work.

The error is swallowed and the value stays. At `qubes/tools/qmemmand.py:167` the service catches the error and keeps running, so it never exits and is never restarted.

The entries are unlimited in `qubes-core-qubesdb`, `daemon/db-cmds.c:734-737` and `daemon/db-core.c:92-161`. Writes from the qube are accepted for any valid path.

## What the reviews said

In the second review pass of 30 November 2026, one reviewer confirmed both mechanisms and the other placed both outside the threat model as LOW. The earlier reviews are summarized in [Review records](#review-records).

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

Each part has its own check, below: the first for the memory manager, the second for the QubesDB part. Both consist of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for them. The QubesDB check also covered the header leak of [page 18](18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md).

A separate check asked whether a qube could take over the instruction pointer (`RIP`) of a program in this code, or make it run a command. No tested case did either, before or after the fix (`PC_CONTROLLED = 0` observed). That code is Python 3 logic with XML and tag state, and on the tested Python and shell paths it does no native memory writes.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check covers the Python code of `qubesd` and the disposable-firewall, backup-restore, memory-manager and app-icon code, which several pages share.

`py_ast_boundary_check.py` scanned all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC). It found `0` `ctypes` pointer writes and `0` `eval`/`exec`/`compile`. It also found `0` `pickle`/`marshal` and `0` guest-interpolated `shell=True` calls.

In the mechanism checks `M10`/`M11` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)), no tested template input executed code with Jinja2 `autoescape=True` (SSTI), and `lxml` rejected the tested external entities (`XXE`). In those tests `appicons_create` also rejected `.bashrc` and `/proc/self/mem` symlinks.

All `13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0`, before and after the fix.

The proof index files this result as Class A2 (memory-safe Python 3, Admin API and Pillow PNG logic): `PC_CONTROLLED = 0` on tested paths and `0` command executions, both before and after the fix.

The proof is [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
```

</details>

A separate check asked whether the QubesDB bugs, and the unpacker and helper bugs checked with them, could let a qube take over the instruction pointer (`RIP`) of a program. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). On the entries it tested, the QubesDB leak copied 35 to 45 unzeroed stack and padding bytes out of a fixed 72-byte header. How many bytes leak depends on the length of the entry path, and the leak is a read-only disclosure with no memory write.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

`elf_cfg_check.py` ran across `qubesdb-daemon`, `libqubesdb.so` and 15 compiled `.o` objects. Thirteen of the objects have `0` dynamic indirect calls, among them `qdb-client.o`, `db-cmds.o`, `unpack.o`, `qfile-unpacker.o`, `qfile-dom0-unpacker.o`, `unicode.o`, `gptfixer.o`, `input-proxy-{sender,receiver}.o` and `qrexec-agent.o`. Of the other two, `db-core.o` has one, the watch callback of the daemon in `qubesdb_fire_watches`, and the Rust object is covered by `#![forbid(unsafe_code)]` instead.

In the tested cases, the unpacker, UTF-8, GPT, `parse_socket_ident`, `input-proxy` and `#![forbid(unsafe_code)]` `qubes-rpm-oxide` bugs did not divert `RIP`.

The mechanism suites `M2`/`M8` ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md)) and `M9`/`M11` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)) found `0` `%n` format strings and saw `AT_SECURE=1` scrub `LD_PRELOAD`. They also saw `O_CREAT | O_EXCL | O_NOFOLLOW` reject `.bashrc` and `/proc/self/mem` symlinks.

`72/72` `pc_guard` runs end with `PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class B: `0` dynamic indirect calls across 13 compiled `.o` objects, and `72/72` runs with `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-11-11322-qubesdb-unpacker-p5.md`](../../verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-11-11322-qubesdb-unpacker-p5.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
```

</details>

Both checks can be re-run together from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
```

## Corrections to this page

| Date | Correction |
|---|---|
| 30 November 2026 | The second review pass moved this page out of the Qubes threat-model folder. |
| 30 November 2026 | The first QubesDB patch was withdrawn. Its limits also counted the writes of dom0 itself, so a qube could block them. It was rebuilt. |
| 15 December 2026 | The page said that Part 2 rests on source review only. A bare-metal run of 12 December had reproduced the growth and tested pull request #88. |

The file name keeps its old LOW label so that links do not break.

An earlier workaround relied on systemd restarting the memory-manager service. The first review rejected it, because the service never exits.

## Review records

<details>
<summary>What the earlier reviews found, the ledger rows and the first-pass audit notes</summary>

The first review called Part 1 "confirmed (DoS only)", to be kept in the threat-model folder only "if DoS is accepted". The second review found Part 2 and rated it MEDIUM, denial of service.

First review: [`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md).

Second review: [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md), "Missed" item 1.

Second pass: rows QSB07-QMEMMAN and QSB07-QUBESDB of the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md). The Claude reviewer confirmed both mechanisms, and Gemini placed both outside the threat model as LOW. The ledger moved both out of the threat-model folder.

The first Part 2 patch was hostile-reviewed in `verification/adversarial-review/05-gemini-carbon-tcb-and-c-patch-challenge.md`.

Original first-pass audit notes: [`audit/phase1/core-admin.md`](../../audit/phase1/core-admin.md) and [`audit/phase1/qubesdb.md`](../../audit/phase1/qubesdb.md).

</details>

[wa13]: ../WORKAROUNDS.md#13-dom0-memory-manager-check-and-recover
[pr88]: https://github.com/QubesOS/qubes-core-qubesdb/pull/88
[proof88]: ../../proofs/QubesOS__qubes-core-qubesdb__88/README.md
[p-admin]: ../../patches/qubes-core-admin.patch
[p-qdb]: ../../patches/qubes-core-qubesdb.patch

Models used: review by Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
