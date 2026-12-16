# PREJUDGE-20261216-0757-3: summary

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL in this session; every step below was done by it, no fallback answered). Skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council (and the queue README) 2026-12-16 08:01 UTC. No subagents, no council.py runs, nothing posted.

Final read: the anonymous API quota was used up by other lanes (0 of 60 left at 08:14Z), so the final read used `git ls-remote refs/pull/N/head` and the public PR pages at 08:15Z, plus the snapshot of 07:20Z. All six heads equal the queued `pr_head_seen`; the pages show no comment or review by anyone but us since the times below (only cross-reference events from our own pushes).

| Item | Decision | Reason | style-check (body / commit-msg / shape) |
|---|---|---|---|
| RESUBMIT-V3-core-agent-linux-703 | post | Tree 87e1e5f6 = round-4 shape tree (round 4 granted by the orchestrator); body = prose cut text + permalink - one trailing space; nothing since our 9 Dec answers to valpackett. | 0 FAIL 2 WARN / 0 FAIL (4 + 1 WARN) / 0 FAIL 10 WARN |
| RESUBMIT-V3-core-agent-windows-PR-20-revision | hold | The push voids omeg's approval of 10 Dec and no ORCHESTRATOR-DECISIONS.md line accepts that (for gui-agent-windows PR-15 the orchestrator kept the approved code); body council rounds 1-2 have no RESPONSES.md. Orchestrator decides; then lane RESUBMIT-V3-core-agent-windows adds the RESPONSES.md files. | 0 FAIL 1 WARN / 0/0 / 0 FAIL 1 WARN |
| RESUBMIT-V3-freedomofpress-securedrop-workstation-PR-2071 | post | Tree unchanged (a5cf1f56), split into fix + tests, each passing lint and tests; body = cut text with two capitalisations repaired and one reader-skimmed sentence removed. | 0 FAIL 3 WARN / 0/0, 0/0 / 0 FAIL 2 WARN |
| RESUBMIT-V3-gui-agent-wayland-PR-1 | post | Gemini commit replaced by a 2-line Claude commit; tree f1b06355 = shape tree; body and title = cut texts + permalink. | 0 FAIL 2 WARN / 0/0 / 0/0 |
| RESUBMIT-V3-gui-daemon-3-PR-199 | post | 13-line Claude commit replaces the 247-line one; tree 245befb5 = shape tree; body = cut text + permalinks. | 0 FAIL 3 WARN / 0/0 / 0 FAIL 1 WARN |
| RESUBMIT-V3-linux-utils-PR-156 | hold | body.md rewrites one claim after the prose round ("Every template and dom0 ship zlib." -> "dom0 and the Fedora and Debian templates already have it."), which no round reviewed. Lane RESUBMIT-V3-linux-utils runs one cut-only round on the current body (or the orchestrator accepts the narrowing). Code and tree pass. | 0/0 / 0/0 x3 / 0 FAIL 1 WARN |

Full checker output per item: `style/<n>.txt` in this folder (703, 20, 2071, 1, 199, 156).

## WARN answers (one sentence each)

- 703 body lead: it names `qvm-connect-tcp` because the feature is defined as its UDP counterpart; S6 semicolon: the sentence is the cut round's text. Commit messages: the four WARNs are on wording maintainers have read since 9 Dec, the tests message S6 lists what the tests cover. Shape: size is a new 2k-line program a user asked for; prod-copy/same-stmt/test-copy are four-line `main()` bodies and test setup lines, accepted by shape round 4.
- 20 body W11: the three schemes are the exact allow-list. Shape size 39: reason in DECISION.md (all refusals sit in the one owner function).
- 2071 body headings and T6: the repository's own PR template (.github/PULL_REQUEST_TEMPLATE.md); S6: the required disclosure sentence. Shape same-stmt: two different errors from deeplow's sketch.
- 1 body S6 and W12 on line 1: kept as the cut text, since cut-only rounds take that text.
- 199 body lead: `/dev/xen/privcmd` is the symptom itself; two W11: the package maintainer needs the library, log line and function names. Shape same-stmt: the `#ifdef` pair for the two handle APIs, as elsewhere in the file.
- 156 shape size 134: 102 of the lines delete the table CRC replaced by zlib's crc32_z().

## Notes

- 2071: REV-2071-DEEPLOW shape round 4 said shrink (drop the unmount message); this lane's new shape round on the same tree said ship, and the round-4 answer cites #2070's title and legoktm's request for the issue's patch. I accept that answer; the code is already the posted head.
- 703: models of the 4-9 Dec code revisions are unknown, stated as such on the proof page, as the orchestrator decided.
- 199: the 15 Dec hardware run came from a lanes4 lane (no transcript); it is evidence only, tied to this commit by the RPM section comparison; code, body and proof README were written in the readable aws2 transcript.
- The comment-checker hook fired on six GitHub PR pages I downloaded for the final read; they were scratch downloads, not code, and I deleted them.

## Model record (this lane)

| Step | Model |
|---|---|
| reading records, transcripts, bundles, live PRs | Claude Opus 5.5 |
| style-check runs and git checks | Claude Opus 5.5 (tool runs) |
| verdicts and this summary | Claude Opus 5.5 |
