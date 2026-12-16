# RESUBMIT-V3-builderv2-2: summary

skills loaded: qubes-submission-council 2026-12-16T04:36Z (read before deciding). No code, commit message
or submitted text was written in this lane, so qubes-code-quality and qubes-description-quality
were not applied to any artifact.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-builderv2#273](https://github.com/QubesOS/qubes-builderv2/pull/273) | keep unchanged (superseded by fepitre's #275) | 1, unchanged (988b6b6) | 1 file, +3/-1, unchanged | none run (no change) | existing tracker proof, unchanged | none: superseded, see PR-273/DECISION.md |

## #273

fepitre's open QubesOS/qubes-builderv2#275 covers the same bug in full. Its fix commit
(4a98321301e8) says "Supersedes QubesOS/qubes-builderv2#273", and an identical commit
(b462830d) closed QubesOS/qubes-issues#11391 on 14 Dec. #275 also verifies on the full ISO
build path and adds tests in their own commit, which #273 lacks. So #273 adds nothing, and
I left it unchanged with no queue item, as the orchestrator's note asked. Details and the
comparison table are in PR-273/DECISION.md.

Follow-up for the orchestrator (not queued): once #275 merges, #273 can be closed with one
line pointing to it, or left for the maintainer to close.

Tracker-only remark (not for posting): #275, like #273, leaves out Fedora keys by repo
section name, so a kickstart that names its Fedora updates repo [updates] would have that
key imported. No bypass was demonstrated.

## Models

| Step | Model |
|---|---|
| Reading the thread, duplicate check, decision (this lane) | Claude Opus 5.5 (anthropic/claude-opus-5-5) |
| Code, text, council rounds | none (no artifact produced) |

## Style-check / WARNs

None: no text or branch was prepared.
