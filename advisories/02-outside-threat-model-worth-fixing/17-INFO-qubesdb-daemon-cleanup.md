# <a name="qubesdb-daemon-two-claims-refuted-a-few-clean-ups-kept"></a>QubesDB daemon: two reported memory-safety bugs do not happen, a few clean-ups remain

Two memory-safety bugs that the first audit reported in the QubesDB daemon do not happen in the real program. You don't need to do anything.

The clean-ups that remain are not security vulnerabilities under the Qubes threat model, because a qube cannot reach them in a harmful way. Each qube has its own daemon in dom0, so the worst case is that a qube breaks its own channel. They are still worth taking because the daemon runs in dom0 and reads what a qube sends.

| Status | 15 December 2026 |
|---|---|
| Severity | INFO, code hygiene |
| Threat model | Outside. The two headline claims turned out to be wrong. |
| Shown by | A C test harness built with AddressSanitizer and UBSan, for the error paths. Normal QubesDB use also passed on bare metal with pull request #89. |
| Upstream | Both remaining items are part of open pull requests. See [Upstream](#upstream). |
| Fix | One patch in this repository, rebuilt as 8 single-change commits |

## Plain-English summary

QubesDB is a small key and value store that dom0 uses to hand settings to each qube. The other QubesDB findings of this audit are on other pages.

The second review found that a qube can make its dom0 helper grow without limit, which [the dom0 denial-of-service advisory](06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) describes. The leak of dom0 stack bytes through QubesDB headers is on [page 18](18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md).

A first fix for that growth, commit `744b162` in `patches/qubes-core-qubesdb.patch`, was withdrawn on 30 November 2026. Its 16 MiB buffer and database quotas also counted the writes of dom0 itself. The withdrawn commit also set `QDB_MAX_WATCHES 4096` and checked the `buffer_append()` callers. Its harness reported `PASS_QUBESDB_CAPS_ASAN`. The rebuilt limits are described on the [denial-of-service page](06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md#part-2-the-qubesdb-limits), and they are part of the open [qubes-core-qubesdb#88](https://github.com/QubesOS/qubes-core-qubesdb/pull/88).

## Refuted claims

### Claim 1: removing an empty key

The earlier claim was: "Removing an empty key reads before a heap buffer."

It is wrong. In the daemon, the key is never on the heap. It sits inside a message header on the stack, directly after a one-byte type field. The read lands on that type byte, finds no match, and the function returns cleanly. The sanitizer report existed only because the test called the function directly with a heap string.

### Claim 2: watch commands that carry a body

The earlier claim was: "A qube can desynchronise the message stream with watch commands that carry a body."

It is wrong. The daemon rejects watch and unwatch commands that arrive from a qube. A qube that sends extra bytes after an OK reply only confuses its own stream.

## What remains

The daemon copies to a null pointer when memory runs out while it replaces a value. The daemon already exits on out-of-memory, so the outcome is the same. This is hygiene.

A key that fills its whole field without a terminator is silently cut. The patch fixes this.

## Fix and how it was tested

[`patches/qubes-core-qubesdb.patch`](../../patches/qubes-core-qubesdb.patch) holds 8 single-change commits. [WITHDRAWN.md](../../patches/WITHDRAWN.md) explains what changed from the first patch.

[`patches/qubesdb-linux-utils-evidence.md`](../../patches/qubesdb-linux-utils-evidence.md) records the testing of the first version, commit `8364db1`. 5 of 14 harness cases pass before and 14 of 14 after. The "before" failures include the refuted empty-key case above. The published patch is a later revision.

### Verified successors (6 to 8 December 2026)

Commits 1/8 to 4/8 are verified with strict `git am` as two files.

[`pass2-unified/qubes-core-qubesdb-pass2-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-qubesdb-pass2-main.patch) holds the 4 commits. It applies on `main` `ec67cc96a3` and on `v4.3.4` `ec6e82998c`, which was also the `release4.3` head when this was checked. It goes directly after the rebased QubesDB patch of the IPC saturation series (`s6`). The stack-leak fix `11322-*-main` is not needed below it, because upstream merged that fix as [qubes-core-qubesdb#86](https://github.com/QubesOS/qubes-core-qubesdb/pull/86). On `ec6e82998c` only the apply step was checked.

[`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-qubesdb-pass2-r43.patch) holds all 4 commits 1/8 to 4/8 for `v4.3.3` `aeb3c8d848` trees, on top of `11322-*-r43` + `s6` `r43`. It no longer applies to the `release4.3` head.

Commits 5/8 to 8/8 do not apply on that stack and were not carried. Whether the IPC series covers commit 6/8 was not checked.

### Upstream

Both remaining items are part of open pull requests of this audit.

[qubes-core-qubesdb#89](https://github.com/QubesOS/qubes-core-qubesdb/pull/89) checks the allocation before the copy when the daemon replaces a value. It ran on bare-metal Qubes OS 4.3.2 on 12 December 2026 as a regression check. Its error path needs a failed allocation, so only its sanitizer harness covers it ([proof][proof89]).

[qubes-core-qubesdb#88](https://github.com/QubesOS/qubes-core-qubesdb/pull/88) rejects a key without a terminator. It also carries the limits per qube from the dom0 denial-of-service advisory.

### Open review points

The new "discard the body" path uses a blocking read. A local client that announces a body and never sends it can stall the daemon.

A length check in the daemon still differs by one from the check in the client. The Python binding is not touched, although the first audit listed findings in it.

## Technical details

The empty-key removal is at `daemon/db-core.c:163-166`. The header layout is in `include/qubesdb.h:123-132`.

Watch commands from a qube are rejected in `daemon/db-cmds.c`, `verify_hdr()`, lines 100-104.

The out-of-memory copy is at `daemon/db-core.c:139-152`.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether the QubesDB bugs, and the unpacker and helper bugs checked with them, could let a qube take over the instruction pointer (`RIP`) of a program. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). On the entries it tested, the QubesDB leak copied 35 to 45 unzeroed stack and padding bytes out of a fixed 72-byte header. How many bytes leak depends on the length of the entry path, and the leak is a read-only disclosure with no memory write. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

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

## Corrections to this page

| Date | Correction |
|---|---|
| 30 November 2026 | The first QubesDB patch was withdrawn, because its limits were shared between the writes of a qube and the writes of dom0 itself. |
| 30 November 2026 | The patch was rebuilt as 8 single-change commits. |
| 15 December 2026 | The bare-metal regression run of pull request #89 was added. |

An earlier MEDIUM label and an "in threat model" placement were rejected by two reviews.

This page earlier gave the patch as one commit, `b24b35c`, touching 5 files. The published file holds 8 commits.

The reviews noted that the harness was not built with `-Werror`. The rebuilt test program builds with `-Wall -Wextra -Werror` and sanitizers, as WITHDRAWN.md records.

An earlier version of this page said the daemon copies from a null pointer when memory runs out. It copies to one: the destination of the copy is the failed allocation.

## Review records

<details>
<summary>The reviews and the first-pass audit notes (links)</summary>

First review: [`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md). Second review: [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md).

The second-pass sweep of this folder, [`k9-fable.md`](../../verification/adversarial-review/second-pass/k9-fable.md), re-checked this page under "Advisory 10". It ran on Claude Opus 5.5 after Claude Fable 5.2 refused.

Original first-pass audit notes: [`audit/phase1/qubesdb.md`](../../audit/phase1/qubesdb.md).

</details>

[proof89]: ../../proofs/QubesOS__qubes-core-qubesdb__89/README.md

Models used: review by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
