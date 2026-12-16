# RESUBMIT-V3-linux-utils - SUMMARY (16 Dec 2026)

Lane model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5). No VM, qube or lab was started.

| PR | keep or rewrite | commits | diff before -> after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-linux-utils#156](https://github.com/QubesOS/qubes-linux-utils/pull/156) | rewrite (zlib `crc32_z()` in place of the hand-written slicing-by-4 table) | 3: test, checksum with zlib, 64 KiB chunks (head 442aee14, tree 04cb1399, on main 3272160) | 5 files +531/-9 -> 7 files +41/-105 | CI commands (imgconverter, qrexec-lib check with coverage flags, gptfixer) pass on main and on every commit; new test passes on main's code and fails without the empty-buffer guard; gcc ASan+UBSan pass | proof-for-publish/QubesOS__qubes-linux-utils__156 (bare-metal Qubes OS 4.3.2 run of 15 Dec reused: same library byte for byte) | JUDGE-QUEUE/items/RESUBMIT-V3-linux-utils-PR-156.json (pr-revision) |

## #156 in short

- Decision (PR-156/DECISION.md): the old head kept a second CRC-32 implementation (142 lines of tables) next to zlib,
  which the repository already uses (gptfixer) for the same CRC-32, plus a 382-line test, tests inside the fix
  commits and `Co-authored-by` trailers. The revision makes `Crc32_ComputeBuf()` call `crc32_z()`, keeps the 64 KiB
  buffer as its own commit and puts a 22-line test first.
- An earlier rework (RESUBMIT-CODE-linux-utils-w2, 15 Dec) chose the same design, but its transcript is not on aws2,
  so I wrote every line again in this session. Built from both trees, libqubes-rpc-filecopy.so.2, crc32.o and
  copy-file.o have the same sha256, so its bare-metal proof applies (PR-156/unit/compare.log).
- Council: plan round 1 blocking (5 points, all answered from evidence), patch round 2 clean, shape round 3 `ship`
  on tree 04cb1399, prose round clean (cut text taken). All rounds have RESPONSES.md on the lab host.
- Title: `Faster file copy checksum and 64 KiB chunks [perf:low]` (was `qrexec-lib: ... [perf:mid]`): prefix dropped
  to match this directory's commit style, priority lowered to match the maintainer's "Low priority" label.
- No reply file: no maintainer asked for the change.

## Style-check WARNs answered

- shape `size`: 134 changed non-test lines; 102 of them delete the hand-written table and byte loop, 17 non-test lines
  are added. No smaller change removes the second CRC-32.
- Commit messages, PR body, proof README: 0 FAIL, 0 WARN.

## Found while working (tracker note, not a PR)

- The earlier rework's proof had a "revision-clang-werror" log that actually ran gcc (the Makefile sets `CC=gcc`). I
  removed it from this lane's proof copy and its traces. clang can't build qrexec-lib at all, on main too, because
  the Makefile passes `-pie` in compile steps; no user impact.

## Models (step -> model)

| Step | Model |
|---|---|
| finding | unknown (attribution.json after DEEP-ATTRIB); the problem was reported by users (QubesOS/qubes-issues#5866) |
| verification | Claude Opus 5.5 (RESUBMIT-CODE-linux-utils-w2, 15 Dec, bare-metal runs, by its notes); Claude Opus 5.5 (this lane: CI per commit, arms, same-library check) |
| code and tests | Claude Opus 5.5 (this lane) |
| review | GPT 6.3 Astra (this lane's plan, patch, shape and prose rounds); GPT 6.3 Astra (earlier rework rounds, 15 Dec); original pre-posting review unknown |
| text | Claude Fable 5.1 (prose_writer.py draft), GPT 6.3 Astra (cut round), Claude Opus 5.5 (structural edits, evidence narrowing, disclosure, commit messages, title, proof README edits) |
| kind judgement | Claude Opus 5.5 with GPT 6.3 Astra: perf:low |

This session's transcript: /srv/lanes/RESUBMIT-V3-linux-utils/out.jsonl on aws2 (all assistant messages
anthropic/claude-opus-5-5).

## Resume, 16 Dec: proof README

The proof README of #156 was rewritten in this session (Claude Opus 5.5), style-check 0 FAIL 0 WARN. It drops one
claim the page didn't show and states both interrupted-copy runs exactly (see NOTES.md). Item field
proof_author_lane is now RESUBMIT-V3-linux-utils. Code, bundle and body are unchanged. Model for this step: proof README
text by Claude Opus 5.5 (this lane, transcript /srv/lanes/RESUBMIT-V3-linux-utils/out.jsonl on aws2).


## Hold fix, 16 Dec 09:09 UTC (Claude Opus 5.5)

The pre-judge held PR-156 because one sentence of body.md was rewritten after prose round 1. Prose round 2 (cut-only, GPT 6.3 Astra, clean) reviewed the whole body and title as they stood. body.md is now that round's cut text byte for byte (sha256 06eb7ce4...), and the title is unchanged. The item file has the new body hash, the round-2 council record and the updated models. Code, tree 04cb1399 and the bundle are unchanged. style-check gives 0 failures and 1 WARN (T1 on the cut opener "During file copies,"), which I left as cut. The reason is in COUNCIL/RESUBMIT-V3-linux-utils-PR-156-prose/round-2/RESPONSES.md.

## Hold fix r2 (2026-12-16T10:37:49Z)
| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #156 | rewrite (code unchanged since 16 Dec 05:02; new body) | 3 (test, zlib, 64 KiB) | +531/-9 (5 files) -> +41/-105 (7 files) | CI on each commit, test arms, bare-metal copies | proof README updated, republish needed | JUDGE-QUEUE/items/RESUBMIT-V3-linux-utils-PR-156.json (updated 2026-12-16T10:37:49Z) |

Body r2: prose_writer (Claude Opus 5.5) -> cut round 1 of RESUBMIT-V3-linux-utils-PR-156-body-r2 (GPT 6.3 Astra, clean) -> two whole-sentence deletions. style-check pr-body: 0 FAIL, 1 WARN (S6 on the one-sentence disclosure, kept by rule).
Models this resume: Claude Opus 5.5 (facts, plan, assembly, responses, proof README edit; this session), Claude Opus 5.5 via prose_writer.py (draft), GPT 6.3 Astra (plan rounds 1-2, cut and reader round).

