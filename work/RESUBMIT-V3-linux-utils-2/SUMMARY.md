# RESUBMIT-V3-linux-utils-2 - SUMMARY (16 Dec 2026)

Lane model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5; transcript: 38 assistant messages, all anthropic/claude-opus-5-5).
No VM, qube or lab was started; nothing to remove.

| PR | keep or rewrite | commits | diff before -> after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-linux-utils#157](https://github.com/QubesOS/qubes-linux-utils/pull/157) | keep (code and commit unchanged, new body) | 1: 3f04e1ca on main 3272160, tree cd173011 | 1 file +1/-1 -> same | CI test commands (imgconverter 14 OK, qrexec-lib check with coverage flags, gptfixer) pass on main and on 3f04e1ca; clean `-Werror` build, no warnings; no unit fixture reaches the line | proof-for-publish/QubesOS__qubes-linux-utils__157 (bare-metal official, fixed and reverted runs of 15 Dec, reused: same tree) | JUDGE-QUEUE/items/RESUBMIT-V3-linux-utils-2-PR-157.json (pr-keep) |

## #157 in short

- Decision (PR-157/DECISION.md): the one-argument fix sits in the owner, `process_one_file_link()`, and matches every
  sibling `do_exit()` call. There are no tests to split out, and nobody has reviewed it. I made the same edit myself on
  a fresh branch from main; the tree is identical (cd173011).
- Council: plan round 1 had 1 blocking point (separate per-run folds), accepted. Shape round 2: `ship` from Gemini 4
  Neon on tree cd173011; GPT 6.3 Astra failed in that round. Prose round (item -body, round 1): clean, 9 cuts taken,
  one fold summary restored. Every round has RESPONSES.md on aws2 and on the lab host.
- Title unchanged: `qrexec-lib: name the refused symlink, not its target [bug:low]`. No reply file.

## Style-check WARNs answered

- commit-msg `prefix` (`qrexec-lib:` not in the checker's top six): this directory's history uses `qrexec-lib/pack:`
  and `qrexec-lib/unpack:`, and the guide lists component prefixes. The signed commit stays.
- commit-msg `W12` possessive in "Send the link's own path instead, which is what the sender's message expects": kept.
  A force-push only for wording would replace a signed, unreviewed commit with the same tree.
- shape: 0 FAIL, 0 WARN. PR body: 0 FAIL, 0 WARN.
- Testing fold: seven short sentences (62 words), above the three-to-five guide. This is answered in the prose round's
  RESPONSES.md.

## Found while working (tracker note, not a PR)

- None in the code. Local-only: a plain `make -C qrexec-lib` after `make check` with coverage flags fails to link
  (`__gcov_*`) unless `LDFLAGS=--coverage` is kept or the tree is cleaned. This is documented in the guide; no user impact.

## Models (step -> model)

| Step | Model |
|---|---|
| finding | none: reported by a person (unman, QubesOS/qubes-issues#10936) |
| verification | Claude Opus 5.5 (IF2 nested lab, 13 Dec; RESUBMIT-CODE-linux-utils-w2 bare metal, 15 Dec; this lane CI per commit) |
| code | Claude Opus 5.5 (IF2, 13 Dec); re-derived to the identical tree by Claude Opus 5.5 in this lane |
| review | unknown (JQ-IF2 pre-posting); GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (15 Dec rounds); GPT 6.3 Astra (plan, prose); Gemini 4 Neon (shape) |
| text | Claude Opus 5.5 (prose_writer.py draft and structural edits), GPT 6.3 Astra (cuts) |
| kind judgement | Claude Opus 5.5, with GPT 6.3 Astra agreeing in plan round 1: bug:low |

## Proof to publish

- proof-for-publish/QubesOS__qubes-linux-utils__157/ (README.md, logs/runs.log, traces.md, build/builds.txt,
  scripts/, unit/ci-per-commit.log); `git check-ignore` reports only the `!proofs/**/*.log` allow rule.


## Resume, 16 Dec 2026 (proof README rewrite)

skills loaded: qubes-description-quality, clear-human-communication (2026-12-16T08:11:23.548Z); writer model claude-opus-5-5.

- proof-for-publish/QubesOS__qubes-linux-utils__157/README.md was written again in this session (Claude Opus 5.5).
  It is built from PR-157/FACTS.md, the branch, the code at main 3272160, logs/runs.log, build/builds.txt, scripts/ and
  unit/ci-per-commit.log. None of the old README's prose was reused. The old file is kept unpublished at
  PR-157/old-proof-README-by-RESUBMIT-CODE-linux-utils-w2.md.
- The decisive excerpt in the README was compared line by line with logs/runs.log: every line matches exactly. All 7
  relative links resolve, including ../QubesOS__qubes-issues__10936/ in the tracker, and the README is not
  ignored by the tracker. The claims were re-checked: unpack.c has blob d4ec1924 in v4.3.19, v4.3.20 and main, and
  every validator refusal goes through the changed do_exit(). On 16 Dec no test-x1 qube exists on either bare-metal host.
- style-check --kind issue: 0 FAIL, 0 WARN (PR-157/logs/style-proof-readme.txt). The first round failed on "nested lab" and
  "KSM" in the prose, so those words were dropped. The KSM state stays on the page through the `ksm 0` host line at
  the top of the linked logs/runs.log.
- Queue item: "proof_author_lane": "RESUBMIT-V3-linux-utils-2", plus one sentence in the notes. The code, bundle, body
  and every other field are unchanged.
- No VM or qube was started.
