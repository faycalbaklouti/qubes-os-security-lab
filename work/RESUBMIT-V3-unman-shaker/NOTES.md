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
