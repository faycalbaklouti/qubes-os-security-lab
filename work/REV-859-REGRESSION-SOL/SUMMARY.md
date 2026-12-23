# QubesOS/qubes-core-admin#859: no comment queued

Duplicate of https://github.com/QubesOS/qubes-core-admin/pull/859#issuecomment-7562631031, with the startup-cache trade-off discussed in [QubesOS/qubes-issues#11370](https://github.com/QubesOS/qubes-issues/issues/11370#issuecomment-7655543657). The author benchmarked filling the cache on startup and explained why waiting for the next sample was acceptable. The merge omitted that change.

The [published audit](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7efe7d078c63b0bc35fc18eaeb954a0463b5a4b5/docs/audits/upstream-delta-2026-12-22.md) adds a CLI observation, not a separate failure beyond the cache trade-off. A deterministic unit/CLI harness against `f4313e562fcf` showed `Running|0` with `qvm-ls --raw-data -O NAME,STATE,MEMORY` until the next sample. The default listing is unaffected. There was no live Xen or dom0 reproduction.

[The getter change](https://github.com/QubesOS/qubes-core-admin/commit/d4eb008c34e8eb0a787c0c120ff3df9b57e5b26e) made `admin.vm.CurrentState` report `cputime` in milliseconds. The author [said they intended to match the stats stream](https://github.com/QubesOS/qubes-issues/issues/11370#issuecomment-7636159663). The getter docstring still says nanoseconds, but the audit found no affected caller.

Checked the live PR discussion, review comments, cross-references, submissions index, action ledgers, and judge queue. No dedicated fix PR or queued comment was found. [QubesOS/qubes-core-admin#992](https://github.com/QubesOS/qubes-core-admin/pull/992) addresses missing keys for a domain already in a sample, not a missing domain.

Round 1 council recommended keeping the evidence in the tracker. The independent review and responses are under `COUNCIL/REV-859-REGRESSION-SOL/round-1/`. No public draft, final-text review, or comment style-check was needed after applying the duplicate stop. No code, queue manifest, GitHub post, or push.

skills loaded: github, bun, clear-human-communication, qubes-maintainer-review, qubes-code-quality, qubes-description-quality, qubes-submission-council, 2026-12-22T20:41Z
guide read: qubes-core-admin, 2026-12-22T20:44Z

Models used: Gemini 4 Neon (original audit); GPT 6.3 Astra (independent harness verification); GPT 6.2 Sol (source and duplicate check, plan, lane record); Gemini 4 Neon (round 1 council). Both audit lane transcripts and the plan council receipt matched those models.
