# Context for the critic: what this artifact is

`docs.patch` rewrites 14 pages of our own public audit tracker (faycalbaklouti/qubes-os-security-lab), against tracker `main` at `7a81f735`. They are documentation pages, not a PR body or an issue: the nine active reports about Qubes isolation and the README of their folder (`advisories/01-in-qubes-threat-model-qsb/`), and the three reports and the README about community VPN guides (`advisories/03-community-vpn-guides-leaks/`). Upstream issues and PRs link to these pages. The owner of the tracker asked for better prose and a clearer rendered page.

The new text starts from texts that an earlier lane wrote and fact-checked over ten council rounds (DOCS-ADV-01, parts A to D, held after round 10 with 8 open points that were fixed but not reviewed). This lane merged the status edits that `main` got on 17 December, refreshed every status line to 18 December 2026, and smoothed the prose in places.

## Rules of the task

- Lead with what breaks, who is affected and what to do.
- Keep every fact: numbers, versions, dates, verdicts, commands, link targets. Verbatim trace, log and command blocks stay byte for byte inside, including comments in them that are out of date; the prose next to such a block says so.
- Don't rename, move or delete files.
- Correct out-of-date statements only from the sources below.
- No lab host names, IP addresses of lab hosts, internal lane names or lab qube names in the prose. Model names appear only in the model line at the end of each page.
- Pages with a security claim keep the four grounds in their first paragraphs: who the attacker is and what they control, the boundary, the precondition, and what was shown.

## Facts that changed since the base texts were written, now on the pages

1. `qubes-gui-daemon` 4.3.20 (QSB-128) reached the stable `current` repository on 16 December 2026 (updates-status#7078). Source: `main` of 17 Dec, UPSTREAM-STATUS.md, the r4.3 repository index read on 18 Dec 07:23 UTC.
2. QSB-132 of 17 December 2026, "Override-redirect window state confusion for minimized windows", is the bulletin for 08-MEDIUM; the fix is `qubes-gui-daemon` 4.3.21, in security-testing and current-testing only (updates-status#7116, index of 18 Dec). Its impact statement assumes that the user minimizes the window; in the tests of 08-MEDIUM the qube's own GUI messages minimized it.
3. marmarek merged qubes-gui-daemon#193 on 17 December 2026 at 13:55 UTC, head `cd07eadd039f`, 3 commits (GitHub API). The merged code is the third version (record `proofs/QubesOS__qubes-gui-daemon__193-r4`), not the first version that Trace 42 tested. qubes-issues#11351 is closed and labelled `P: critical`.
4. QSB-131 of 15 December 2026 covers XSA-552 with Xen 4.19.6-9 (the bulletin text).
5. On 18 December 2026 the QSB-129 kernels (7.3.7-2, 6.18.66-2, 6.12.120-2) and the newer 6.18.68-1, 7.3.9-1, 6.12.122-1 were still only in the testing repositories; the stable repository's newest were 6.18.64-1, 7.3.5-1 and 6.12.118-1 (index of 18 Dec 07:23 UTC).
6. qubes-core-admin#1000: ben-grande reviewed it on 16 December 2026; the revision (head `e8e2776588af`, two commits) compares `.rules`; record `proofs/QubesOS__qubes-core-admin__1000-r3` says that the live run of 14 Dec used the earlier form and that no new live run was made.
7. qubes-core-admin#999: split on 16 December 2026 into three commits (head `641d76b6963e`) with the same tree as the single commit `31f2251218f7` (record `proofs/QubesOS__qubes-core-admin__999-commits`).
8. qubes-gui-daemon#198: revised on 16 December 2026 to one new commit (head `cddf08544b6a`) that replaces the first version; bare-metal record `proofs/QubesOS__qubes-gui-daemon__198-revision`.
9. qubes-core-agent-linux#704: revised on 16 December 2026 (head `bb68edc878d2`, three commits); bare-metal record `proofs/QubesOS__qubes-core-agent-linux__704-conntrack`.
10. qubes-core-agent-linux#705: revised on 16 December 2026 (head `f63ea85cb44b`); bare-metal record `proofs/QubesOS__qubes-core-agent-linux__705-v3`; label `openqa-pending`, and the openQA summary comment of 17 December lists it in a combined run.
11. The forum guides #35168, #3354 and #13749 are unchanged (since July 2025 and September 2023); courtesy notes are drafted and the owner decided on 17 December to post them (UPSTREAM-STATUS.md).

## What to check

Whether each page now says first what breaks, for whom, and what to do; whether any sentence states more than its source; whether any statement is still out of date; and what a reader would skip.
