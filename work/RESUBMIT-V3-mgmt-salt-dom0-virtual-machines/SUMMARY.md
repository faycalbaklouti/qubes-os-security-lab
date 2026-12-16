# RESUBMIT-V3-mgmt-salt-dom0-virtual-machines: summary (16 Dec 2026)

Lane model: Claude Opus 5.5 (Fable 5.2 access constrained). No subagents. Nothing pushed or posted.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#101](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101) | rewrite, smaller: quoting fix only, empty-field fallback change dropped | 1 (no unit tests exist, CI only builds, so no test commit) | 2 files +10 -6 -> 2 files +2 -2 | host RPMs of base and branch built, installed in dom0 of bare-metal Qubes OS 4.3.2; stock and base fail on `!!`, `!$6$...`, `*` (pillar render error, unrelated state exit 1); branch renders all 5 fields, state exit 0; stock restored, `rpm -V` clean | `proof-for-publish/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101-quote-hash/` (to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101.json` (pr-revision) |

## PR #101

- Decision: `PR-101/DECISION.md`. The new commit `f5009650` (tree `56868d63bfa399f3ec548cd4703a78cbbd638eb1`)
  single-quotes `password-hash:` in both sys-gui pillar files. Every line was written in this lane by Claude Opus 5.5.
- Councils: round 1 plan (GPT 6.3 Astra, 4 blocking, all answered), round 2 removal-only shape on the final tree
  (GPT 6.3 Astra, ship), round 3 prose cut-only (GPT 6.3 Astra, clean). RESPONSES.md in every round.
- Order for the judge: the issue edit `RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389` goes first, with its
  sentence about #101 cut to "#101 quotes the hash"; otherwise `Fixes` becomes `Related to`.
- Tracker note (non-security, not for upstream): `TRACKER-NOTE-sys-gui-password-hash-not-in-qube-pillar.md`.
  sys-gui-gpu's pillar top also targets the qube, so it may get the `123456` fallback; sys-gui-vnc's
  targets dom0 only, so its qube may never get the hash.

## Model record

| step | model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 (12 Dec earlier run; 16 Dec builds and end-to-end run in this lane) |
| code | Claude Opus 5.5 (this lane) |
| review | earlier: Claude Fable 5.2, Gemini 4 Carbon, Claude Opus 5.5; this lane: GPT 6.3 Astra (rounds 1-3) |
| text | Claude Opus 5.5 (prose_writer.py, facts, commit message, disclosure), cuts by GPT 6.3 Astra |
| kind judgement | [bug:low] kept by Claude Opus 5.5 |

No refusal fallback answered in this lane (all assistant messages `claude-opus-5-5`).

## style-check results and WARN answers

- Commit message `--kind commit-msg`: 0 failures, 0 warnings. Branch `--kind shape`: 0 failures, 0 warnings.
- Body `--kind pr-body`: 0 failures, 1 WARN (S6 on the disclosure sentence, which must be one sentence).
- Proof README `--kind issue`: 0 failures, 7 WARN, all W11 (identifier density) on lines that must name exact
  commands, packages and files so a reader can repeat the run; kept.

## Lab use

perf2bm dom0 under `/root/e2e/LOCK` (05:40-05:42 UTC), START and END lines in SWAP.log, signed stock RPM
reinstalled (`rpm -K` OK, `rpm -V` clean), pillar tops back to `qvm.top`. No qubes or VMs were created.

## Pre-judge hold, automatic round 1 (answered 16 Dec, 08:07 UTC)

The hold: the issue edit of QubesOS/qubes-issues#11389 was already posted at 07:21:34Z and still says #101 "also gives `!`
instead of the hash of `123456` for an empty field", which this revision no longer does. The fix is outside this lane: lane
RESUBMIT-V3-ISSUES-qi-11 has to queue a new issue-edit that cuts that line to "QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101
quotes the hash." The orchestrator needs to brief that lane. The item's notes and a new `depends_on` field now say so. The
branch, tree, title and body are unchanged (`Fixes QubesOS/qubes-issues#11389` stays, as the judge said), so this needed no
new council round. This step was done by Claude Opus 5.5.
