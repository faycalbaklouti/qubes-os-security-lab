# QubesDB daemon: two claims refuted, a few clean-ups kept

> **Second review pass (30 November 2026).** The first QubesDB patch was withdrawn because its limits were shared between a qube's writes and dom0's own writes. It was rebuilt as 8 single-change commits: [`qubes-core-qubesdb.patch`](../../patches/qubes-core-qubesdb.patch) ([WITHDRAWN.md](../../patches/WITHDRAWN.md) explains what changed).

| | |
|---|---|
| **Severity** | INFO, code hygiene. An earlier MEDIUM label and "in threat model" placement were rejected by two reviews. |
| **Why this is not a security bulletin** | The two headline claims turned out to be wrong. What remains cannot be reached by a qube in a harmful way: each qube has its own daemon in dom0, so the worst case is that a qube breaks its own channel. |
| **How it was proven** | A C test harness built with AddressSanitizer and UBSan. Not reproduced on the live Qubes lab. |
| **Hostile review** | Covered by the first and second reviews ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md), [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md)). |
| **Fix** | [`patches/qubes-core-qubesdb.patch`](../../patches/qubes-core-qubesdb.patch). **6–8 December 2026:** commits 1/8–4/8 are strict-`git am`-verified as [`pass2-unified/qubes-core-qubesdb-pass2-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-qubesdb-pass2-main.patch) (4 commits; applies on `main` `ec67cc96a3` and on `v4.3.4` `ec6e82998c`, now also the `release4.3` head, directly after the rebased `s6` QubesDB patch and without `11322-*-main`, which upstream merged as pull request `#86`; apply-only check on `ec6e82998c`) and [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-qubesdb-pass2-r43.patch) (all 4 commits 1/8–4/8 for `v4.3.3` `aeb3c8d848` trees, on top of `11322-*-r43` + `s6` `r43`; it no longer applies to the `release4.3` head); commits 5/8–8/8 do not apply on that stack and were not carried (whether `s6` covers 6/8 was not checked). |

## Plain-English summary

QubesDB is a small key and value store that dom0 uses to hand settings to each qube. The first audit of its daemon reported two memory-safety problems reachable from a qube. Both hostile reviews checked them and found they do not happen in the real program. This page records that, and lists the minor clean-ups that are still worth taking.

The one real problem found in this daemon is different: a qube can make its dom0 helper grow without limit. It was found later, by the second review, and is described in [the dom0 denial-of-service advisory](06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md). Subsequent remediation (`744b162`) updated `patches/qubes-core-qubesdb.patch` to fix that DoS as well (16 MiB buffer/DB quotas, `QDB_MAX_WATCHES 4096`, and checked `buffer_append()` callers, verified by `PASS_QUBESDB_CAPS_ASAN`).

## Refuted claims

| Earlier claim | Why it is wrong |
|---|---|
| "Removing an empty key reads before a heap buffer." | In the daemon, the key is never on the heap. It sits inside a message header on the stack, directly after a one-byte type field. The read lands on that type byte, finds no match, and the function returns cleanly. The sanitizer report existed only because the test called the function directly with a heap string. |
| "A qube can desynchronise the message stream with watch commands that carry a body." | The daemon rejects watch and unwatch commands that arrive from a qube. A qube that sends extra bytes after an OK reply only confuses its own stream. |

## What remains

| What | Result of review |
|---|---|
| A copy from a null pointer when memory runs out while replacing a value. | The daemon already exits on out-of-memory. Same outcome. Hygiene. |
| A key that fills its whole field without a terminator is silently cut. | Fixed by the patch. |

## Fix and how it was tested

[`patches/qubes-core-qubesdb.patch`](../../patches/qubes-core-qubesdb.patch) (commit `b24b35c`, 5 files).

[`patches/qubesdb-linux-utils-evidence.md`](../../patches/qubesdb-linux-utils-evidence.md) records the first version (commit `8364db1`): 5 of 14 harness cases pass before, 14 of 14 after. The published patch is a later revision. Note that the "before" failures include the refuted case above.

Open points from the reviews:

- The harness is not built with `-Werror`.
- The new "discard the body" path uses a blocking read, so a local client that announces a body and never sends it can stall the daemon.
- A length check in the daemon still differs by one from the client's, and the Python binding is not touched, although the first audit listed findings in it.

## Technical details

| Item | Location |
|---|---|
| Empty-key removal | `daemon/db-core.c:163-166`; header layout in `include/qubesdb.h:123-132` |
| Watch commands from a qube rejected | `daemon/db-cmds.c`, `verify_hdr()`, lines 100-104 |
| Out-of-memory copy | `daemon/db-core.c:139-152` |

Original first-pass audit notes: [`audit/phase1/qubesdb.md`](../../audit/phase1/qubesdb.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class B (`0` dynamic indirect calls across 13 compiled `.o` objects; `72/72` runs `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: `#11322` only copied 35–45 unzeroed stack/padding bytes out of a fixed 72-byte `struct qdb_hdr` (a read-only disclosure with zero memory write), and the unpacker, UTF-8, GPT, `parse_socket_ident`, `input-proxy`, and `#![forbid(unsafe_code)]` `qubes-rpm-oxide` bugs never divert `RIP`. `elf_cfg_check.py` across `qubesdb-daemon`, `libqubesdb.so`, and 15 compiled `.o` objects confirms **`0` dynamic indirect calls** in `qdb-client.o`, `db-cmds.o`, `unpack.o`, `qfile-unpacker.o`, `qfile-dom0-unpacker.o`, `unicode.o`, `gptfixer.o`, `input-proxy-{sender,receiver}.o`, and `qrexec-agent.o`. Obscure-mechanism suites ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`/`M8`, [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M9`/`M11`) also confirm `0` `%n` format strings, `AT_SECURE=1` `LD_PRELOAD` scrubbing, and `O_CREAT | O_EXCL | O_NOFOLLOW` rejection of `.bashrc` and `/proc/self/mem` symlinks (`72/72` `pc_guard` runs `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-11-11322-qubesdb-unpacker-p5.md`](../../verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md) (JSON verdict: [`lane-11-11322-qubesdb-unpacker-p5.json`](../../verification/pc-control-proofs/verdicts/lane-11-11322-qubesdb-unpacker-p5.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
  ```

