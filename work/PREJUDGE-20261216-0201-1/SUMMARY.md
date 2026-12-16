# PREJUDGE-20261216-0201-1: summary

Judge lane on aws2, 16 Dec 2026 02:02-02:10 UTC. Judge model: Claude Opus 5.5 (anthropic/claude-opus-5-5) for every step, with no refusal fallback.

| Item | Decision | Reason | Style checks (output in evidence/) |
|---|---|---|---|
| RESUBMIT-V3-Gizooyx-qubes-os-helper-2 (Gizooyx/qubes-os-helper#2, pr-revision) | hold (text only) | Code, tests, commits, councils, authorship and proof pass, and tree d4677e2d is approved. The visible body mixes one past-tense cause bullet ("Formula detection accepted any name...") with three present-tense change bullets. With no lead-in, they render as a single list (D0 S7, D2.1). "without decoding it or parsing options" also misstates the change. Fix: the prose step of lane RESUBMIT-V3-Gizooyx-qubes-os-helper moves that cause into the prose or drops it, restores "or treating it as an option", runs one cut-only prose round and re-queues with the same tree. | commit-msg fix: 0 fail, 0 warn. commit-msg tests: 0 fail, 0 warn. shape (--last-review 2026-12-12T13:44:42Z): 0 fail, 0 warn, tree d4677e2d, 29 non-test lines. pr-body: 0 fail, 4 warn |

## The four pr-body warnings

- W11 (three file names in "I showed this ..."): they are what was shown, part of the security grounds. Acceptable.
- W12 (two possessives in "the qube's commands in dom0's next terminal"): they name both sides of the boundary. Acceptable.
- S11 (two parentheticals in "Affected actions: ..."): acceptable as the precondition, though the prose fix may split it.
- W5 on "underscores": a false positive, since it's the noun for the `_` character.

## What I checked

- Live state: PR head ddc2c72 and main 53da352 (git ls-remote). No comment or review by anyone but us on PR #2 or issue #1 (snapshot 01:58:57Z plus the HTML pages; the API was rate-limited).
- Bundle: sha256 matches. HEAD 704a5c7, tree d4677e2d = tree_hash = the shape round's TREE_HASH, fix tree 35c94233. The diff equals the council's final.diff.
- Tests: pytest on base, fix and tests gave 119, 119 and 123 passed. With the fix reverted under the tests commit, the 4 new tests fail.
- Authorship: the lane transcript on aws2 is all claude-opus-5-5. prose_writer MODEL.txt (the models that actually answered) is claude-opus-5-5. There is no Gemini span on any submitted file. lanes4 doesn't resolve from aws2, but no transcript was missing.
- Proof page (tracker 8f07a23): it holds every number and claim of the body, and all six decisive lines appear verbatim in trace-live.log. Its Models used line matches attribution.json and the transcripts.

## Model record

| Step | Model |
|---|---|
| Reading records, transcripts and the live PR, running tests and style checks, the verdict, this summary | Claude Opus 5.5 |

No council round was re-run, and no subagent was started.
