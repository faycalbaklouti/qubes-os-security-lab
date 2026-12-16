# RESUBMIT-V3-unman-shaker: lane notes

Lane run by Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, provider anthropic). The lane was queued on Fable; the
writer gate ran it on Opus 5.5 while Fable 5.2 access is constrained. Every file in this lane dir is written by
Claude Opus 5.5, except the PR bodies (written by `prose_writer.py`, model in each `PR-<n>/WRITER-MODEL.txt`) and the
council critiques (models in each round's SUMMARY.md).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T01:22Z

guide read: none exists for unman/shaker 2026-12-16T01:24Z. No `references/repos/shaker.md` under the code skill and no
`STYLE-*/repos/shaker.md` on the lab host. Conventions come from the repository: 318 commits on `main` (312 by
unman, 5 "NAME", 1 tlaurion); 209 subjects read `<Component> - <summary>`, none uses a `component:` prefix; unman's
commits have no bodies; the one merged contributor PR, #21 (tlaurion), went in through merge 49ae740 with its own
subject "Update git.spec". No CI, no tests, no CONTRIBUTING, no AI policy.

## State read on 16 Dec

- `git ls-remote` 01:30Z: `main` 963a992539822518245dfb40533f909e33cac51e, `refs/pull/36/head` 45a08709459b30a9d7b90869b3eef21c7cba59ee,
  `refs/pull/37/head` 8958e89375eba105636c5096f717fbc33a2aae80; the fork branches `git-check-repo-argument` and
  `gh-cli-signing-key` are the same commits.
- GITHUB-SNAPSHOT taken 2026-12-16T00:55:17Z: both PRs open, mergeable, 0 comments, 0 reviews, last update
  12 Dec 13:43 UTC (ours).
- Duplicate check (01:28Z): anonymous search `repo:unman/shaker` lists 38 items; the only ones about these fixes are
  our #36 and #37. Tracker `docs/submissions.md` rows 255-256. JUDGE-QUEUE: only the held
  `RESUBMIT-CODE-unman-shaker-36` (held 16 Dec 00:01Z by the orchestrator for the 15 Dec standards); nothing for #37.
- Earlier reworks reused: `RESUBMIT-CODE-unman-shaker` (PR 36, 15 Dec: keep, proof P2 published at tracker
  c0f8d995) and `RESUBMIT-CODE-unman-shaker-w2` (PR 37, 15 Dec: same tree re-derived, container matrix on Fedora 42,
  43 and 44; its live template run produced no result; held, never queued).

## Examples for the writer

unman/shaker has no PR written by its maintainer: unman pushes to `main` directly. The only merged PR is #21 by
tlaurion. So the three examples are the body of #21 and two of unman's own issue texts (#9 and #34), the closest
maintainer-written prose in the repository (`examples/`, read with the anonymous API at 01:29Z).

## Resumed session, 16 Dec 02:40Z

The first run ended at 02:30Z after 20 turns in a row failed with provider connection errors (502), before it
queued anything or wrote STATUS. This session is Claude Opus 5.5 again (`PI_MODEL=claude-opus-5-5`).

skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-16T02:43Z

- Nothing was left running: no council or writer process of this lane, and no qube, VM or lock of it on either
  bare-metal host (checks between 02:45Z and 02:50Z; the first run never started a lab, the trees are unchanged).
- State again: `git ls-remote` 02:44:40Z gives the same heads (#36 45a0870, #37 8958e89, `main` 963a992);
  GITHUB-SNAPSHOT 03:03:15Z: both open, 0 comments, 0 reviews, no linked issue. Our #38 changes only the tee line
  of `git-qrexec`, so #36's check holds with it in either merge order (PR-36/DECISION.md).
- Files the first run had only on aws2 are now in the lane dir: PR-36/PLAN.md, the second #37 writer output, and
  the scrubbed `containers/` scripts and check log of the #37 proof page (a scratch path and a host name removed).
- #37 got a PLAN.md and a plan round (`COUNCIL/RESUBMIT-V3-unman-shaker-PR-37-plan/round-1`, GPT 6.3 Astra): it
  chose to keep the commit, and its three blocking points were about the text. FACTS.md was revised (key table to a
  fold, one trace fold per run, `Result: False` for nodejs quoted in the after fold, a lead without code names, and
  the inaccurate "dnf's import also fails" corrected), the body was written again by `prose_writer.py` (item
  `RESUBMIT-V3-unman-shaker-PR-37-r3`) and cut in prose round 3. That writer session finished its text at
  03:06:49Z, but the tool's wrapper hit its 1800-s subprocess timeout at about 03:35:55Z and wrote no output file,
  so the text is the session's final message (`PR-37/WRITER-MODEL.txt`). A new writer run would have needed a
  fourth prose round, so I didn't start one. I stopped the session's orphaned memory-run supervisor (pid 3469741)
  with SIGTERM at 03:37Z; no process of this lane's writer runs is left.
- #36: its one trace fold was split into before and after folds (the same point), then prose round 3.
- Both proof pages: the long model sentence became a `Models used:` paragraph of short sentences (a table fails
  style-check, which accepts model names only on that line); both render cleanly on desktop and phone, light and
  dark (`render_md.py`, 0 errors).
- Left as published: the #36 proof scripts and logs of 15 Dec name the lane in comments and in the swap-log line;
  no secret, host name or address.
