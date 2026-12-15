# RESUBMIT-CODE-app-linux-split-gpg2 lane notes

WORKING: RESUBMIT-CODE-app-linux-split-gpg2 - setup and investigation

model: this session runs on Claude Opus 5.5 (anthropic/claude-opus-5-5; the writer gate chose it while Fable 5.2 access is constrained, see /srv/lanes/.fable.state and family.note). Two short retries ran on the same model through ai-gateway-anthropic/claude-opus-5-5.
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T11:48Z
guide read: qubes-app-linux-split-gpg2 (references/repos/qubes-app-linux-split-gpg2.md and families/apps.md) 2026-12-15T11:48Z
rules read: /srv/lanes/rules/REVIEW-RULES.md, PROOF-RULES.md, JUDGE-QUEUE/README.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md 2026-12-15T11:55Z

## Inputs
- PR: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43, head e1983c03b8c3d1dfc2d233dc1d00a394dade4d02, base main c72f19ce425e16f5120322422c52ad1568ffcbb2 (git ls-remote on 15 Dec: main unchanged).
- Snapshot taken_at 2026-12-15T11:00:23Z: no reviews, one codecov bot comment, no maintainer comment on the PR or on QubesOS/qubes-issues#11366 (labels there: C: split-gpg2, P: default, affects-4.3, cryptography, needs diagnosis, pr submitted).
- Our records: tracker docs/submissions.md lines 213-214; proof folder proofs/QubesOS__qubes-app-linux-split-gpg2__43/ (bare metal 4.3.2, 12 Dec). No JUDGE-QUEUE item, claim, done or held record for this PR before this lane.

## Session 2 (resumed 2026-12-15T14:06Z)

model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, provider anthropic), the writer gate's choice while Fable 5.2 access is constrained.
resume check: the first attempt (11:46-13:10Z) only investigated (no lab VM, lock, build or monitor was started; checked in attempt-1/out.jsonl); it ended on provider errors ("model suspended" then gateway ECONNRESET, 20 turns in a row).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T13:30Z
guide read: qubes-app-linux-split-gpg2 (references/repos/qubes-app-linux-split-gpg2.md, families/apps.md) 2026-12-15T13:30Z
rules read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md 2026-12-15T13:30Z

WORKING: RESUBMIT-CODE-app-linux-split-gpg2 - decision and plan

- Snapshot taken_at 2026-12-15T13:08:50Z: PR 43 and qubes-issues#11366 last updated 2026-12-12T13:56Z; no review, only the codecov bot. main c72f19ce, PR head e1983c03 (git ls-remote 15 Dec).
- Baseline on main (aws2, gpg 2.4.4, Python 3.12, pylint 4.2.0, mypy 2.4.1): ./run-tests.sh --coverage 27 tests OK (1 skipped); pylint 10.00/10; mypy --strict no issues (work/base-*.log).
- Reproduced on main (C1.1): new TC_Server.test_015_key_usage fails at the first PKDECRYPT after SETKEY <[SC] primary>: b'S INQUIRE_MAXLEN 4096\n' != b'ERR 67108989 Wrong key usage\n' (work/arm-base.log).
- GnuPG 2.4 hidden recipients, measured on main: gpg sends SETKEY <[SC] primary> + PKDECRYPT before the [E] subkey; prompt hook called twice (work/probe-base.log). So refusals must be error replies that keep the connection (command_SCD precedent), not Filtered.
- Decision: rewrite (PR-43/DECISION.md). Plan: option C (PR-43/PLAN.md).
- Duplication (C3.7): keygrip lookup with refresh: 1 place on base, 2 on the PR head (_lookup_key, setkeydesc); target 1.
- shortstat before (main...PR head): 2 files changed, 403 insertions(+), 14 deletions(-).

