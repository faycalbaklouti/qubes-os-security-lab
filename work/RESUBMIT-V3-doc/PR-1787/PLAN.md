# Plan: QubesOS/qubes-doc#1787 to the 15 Dec standard

Author: Claude Opus 5.5, lane RESUBMIT-V3-doc, 16 Dec 2026. Facts: `FACTS.md` (written after this round), decision: `DECISION.md`.

## Problem

In "Opening a single TCP port to other network-isolated qube" on the firewall page, the policy rules of examples 1 and 2 use `*` as the argument, so the client qube can reach every TCP port on localhost of the target qube; the open PR changes both to `+444`. Its code meets the rules, but its body (282 visible words, testing narration in the visible text, five folds with the full logs, the older `Models used:` line) doesn't meet the 15 Dec text rules.

## Code

- A. Keep commit `d7a88f06` (tree `a2102025`, 2 insertions, 2 deletions). It is the smallest change, written by Claude Fable 5.2, tested end to end on 14 Dec and shape-reviewed (ship). No push and no new CI run.
- B. Rewrite it. There is no reason: nobody asked for a change, qubes-doc has no tests to split out, and no smaller fix exists than the two lines.

Choice: A, with a new removal-only shape round on the same tree (`RESUBMIT-V3-doc-PR-1787-shape`).

## Text

- 1. Keep the posted body and replace only its last two lines with the one-sentence disclosure. It still mixes testing into the visible text and folds the full logs, which the 15 Dec rules forbid.
- 2. A new short body from `FACTS.md`: what breaks for the reader of the page and the security grounds in the first paragraph, what the change does in one or two sentences, the bold "Testing and verification" fold (three to five sentences with the proof link), one plain fold with the decisive lines, then the disclosure sentence.
- 3. One or two sentences and no fold, like most qubes-doc bodies. A `sec` item must state its four grounds, and the 15 Dec rules want the testing fold and the proof link, so this is too short.

Maintainers' preference: short bodies that say what the page now says and why, with an issue line when one exists (doc-style.md section 9: merged human doc PRs since 2024 have a median of 7.5 words; unman, #1701: "Remove details of preloaded disposables from r4.2. These are a feature introduced in r4.3 and were included in error."). Reviewers read the Read the Docs preview and run the steps themselves (#1631). So option 2, kept as close to option 3 as the grounds allow.

Visible: the problem (sentence 1 without code names); the grounds (a compromised client qube, controlling only its own qrexec calls, reaches other localhost services of the target qube through a dom0 policy rule meant for one port; precondition: the recipe plus a second local service; shown on Qubes OS 4.3.2 with a service on port 8443); the change (both rules name port 444, as example 3 names 445); the example 3 effect in one clause, because a doc reviewer can check it on the page.

Testing fold: where it ran (Qubes OS 4.3.2 on bare metal, three throwaway app qubes with the page's names), before, after and reverted, examples 1 to 4 still work, the docs build with 0 warnings, Debian templates not tested, the proof link.

Decisive-lines fold: the policy line and the port 8443 result with dom0's decision, page as written against the change (`logs/connecttcp.txt` lines 43, 57-59, 73 and 118, 131-133, 151).

Left out: the `r4.3` branch (not on the proof page; maintainers backport), the history of the examples, earlier heads, how it was found, model names (the proof page lists them per step).

Last line: `Written with AI assistance: AI models found the problem, wrote the change and this text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.`

Title: unchanged, `Limit qubes.ConnectTCP examples to one port [sec:low]`.

## Choice

Code A and text 2, decided after council round 1 (`COUNCIL/RESUBMIT-V3-doc-PR-1787/round-1/RESPONSES.md`), with these changes to the plan above:

- Folds: one plain fold per run below the bold testing fold (page as written, with this change, normal use), each with the command and the few output lines; no fold for the docs build (the PR's Read the Docs check succeeded on `d7a88f06`) and none for the revert (one sentence in the testing fold, rows on the proof page).
- The test qubes are "three Fedora 44 app qubes with no net qube"; the folds say the log shows the page's names in place of their unique names. Not tested: Debian templates and the `sys-gui-vnc` setup.
- Visible: "a second service on port 8443, named in no rule, answered the client qube"; the release goes into the testing fold.
- The proof README is republished: its header names the signed commit `d7a88f06` (same tree and message as the tested `a7918c81`), and its stale model line gives way to the disclosure sentence; the pipeline adds the per-step model table from the item's `models` record. The body links it as `PROOF_URL`.
- Disclosure: `Written with AI assistance: AI models found the problem, wrote the change and this description, and ran the tests on Qubes OS 4.3.2; no one checked the results by hand.`
