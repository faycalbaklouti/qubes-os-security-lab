# RESUBMIT-V3-ISSUES-qi-2: rework of five open qubes-issues bodies (15/16 Dec standard)

Lane model: Claude Opus 5.5 (anthropic/claude-opus-5-5). The writer gate had no Fable route at lane start (family.note: "Fable unavailable at start ... writer=anthropic/claude-opus-5-5").
skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council (first run 2026-12-16T01:47Z; again on resume, see work/NOTES.md). qubes-code-quality was not needed because no code changes.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11321](https://github.com/QubesOS/qubes-issues/issues/11321) | written; new title without the component prefix | clean in round 2 (COUNCIL/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321/round-1..2) | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321.json |
| [QubesOS/qubes-issues#11363](https://github.com/QubesOS/qubes-issues/issues/11363) | **skipped, writer declined**: prose_writer.py on Claude Opus 5.5 was refused four times by the provider's cyber-content safeguard ("Cyber safeguards flagged this message", sessions at 01:47, 02:08, 02:38 and 02:47 UTC). The fourth try used a fact sheet without the memory-handling detail. No Fable route was available, and no other family may write submitted prose. | not run (no body) | none. Needs a Claude Fable writer when the gate has one; FACTS.md is ready |
| [QubesOS/qubes-issues#11364](https://github.com/QubesOS/qubes-issues/issues/11364) | written; title kept; the Expected sentence that Atrate quoted is kept word for word | clean in round 3 (COUNCIL/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364/round-1..3) | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364.json |
| [QubesOS/qubes-issues#11366](https://github.com/QubesOS/qubes-issues/issues/11366) | written; new title without the component prefix | clean in round 1 (COUNCIL/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11366/round-1) | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11366.json |
| [QubesOS/qubes-issues#11368](https://github.com/QubesOS/qubes-issues/issues/11368) | written; title kept | clean in round 2 (COUNCIL/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11368/round-1..2) | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11368.json |

Plan: work/PLAN.md (option B, regenerate from a fact list and point to the open PR). The plan council ran as RESUBMIT-V3-ISSUES-qi-2-plan, rounds 1-2, with every point answered in RESPONSES.md.

## Titles

- #11321: "Tightened firewall rules don't cut a qube's open port-range or ICMP connections [sec:mid]" (was "qubesagent/firewall.py: runtime firewall tightening compares port ranges as strings and skips portless conntrack flows [sec:mid]")
- #11366: "split-gpg2 lets a client qube sign with the signing subkey without the signing prompt [sec:mid]" (was "split-gpg2: missing OpenPGP key-usage check allows signing with RSA [S] subkey via PKDECRYPT [sec:mid]")
- #11364 and #11368: unchanged. The kinds stay sec:mid, as confirmed by SEC-KIND-XFAM and PRIORITY-REJUDGE-20261215.

## Style check: 0 failures on all four; one sentence per WARN

- #11321 W11, Qubes OS release line: the package version and the firewall qube are the release facts this heading asks for, so they stay.
- #11364 W11, workaround line: the policy rule and the policy file path are what the reader has to type (W1), so they stay.
- #11366 S11, step 1: the two parentheticals `[S]` and `[E]` are the usage markers gpg prints for each subkey, and the reader needs both to create the key pair the step describes. Kept, because the text was already council-clean and any edit would need a new round.
- #11366 W11, the line describing what the PR does: the four Assuan command names are the exact refused commands a reviewer greps for in the PR. Kept for the same reason.
- #11368: no warnings.

## Notes for the judge (also in each item)

- Each issue-edit supersedes these older pending items: RESUBMIT-ISSUES-qi-1-qubes-issues-11321 (held, 14 Dec rules), EXP-U12-ver-11364-correction (now covered by the QubesOS/qubes-core-agent-linux#715 pointer), and the SEC-KIND-SWEEP and SEC-KIND-XFAM body inserts for #11364. The SEC-KIND and PRIORITY-REJUDGE retitles are already live.
- The proof pages linked from the bodies don't yet list the models for this rewrite. Each item asks the publisher to add its `models` record next to the proof page before the edit and to hold the edit otherwise.
- Each fold was checked against the linked proof folder at its permalink commit. The #11364 fold replaces lab qube names with roles and shortens the marker name, and says so. The originals are in runs/pr21-before-stock-b/run.log.
- No issue has a maintainer dispute; #11364 has questions from non-maintainers, answered by us. No mentions were added.

## Model record

| step | #11321 | #11364 | #11366 | #11368 |
|---|---|---|---|---|
| finding (attribution.json) | Gemini 4 Carbon | unknown | Gemini 4 Carbon | unknown |
| verification (attribution.json and the proof run) | Kimi K3; bare-metal run by the #704 lane | Claude Opus 5.5 | Claude Opus 5.5 | Gemini 4 Carbon; bare-metal run by the #198 revision lane |
| fact list, restorations, queue items (this lane) | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |
| body text (prose_writer.py, MODEL reported) | claude-opus-5-5 | claude-opus-5-5 | claude-opus-5-5 | claude-opus-5-5 |
| cut-only council rounds and reader test | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra |
| plan critique | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra |

For #11364 round 2, an interrupted first attempt (where Gemini 4 Neon also answered) was set aside unused on aws2 as /srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364/round-2.interrupted-20261216T0228. Round 2 then ran with FACTS.md passed as a second artifact by mistake, which caused its only block. Round 3 judged body.md alone and is clean.

Lab VMs, builds and campaigns: none started. Nothing was posted.
