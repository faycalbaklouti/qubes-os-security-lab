# Plan: QubesOS/qubes-core-admin#999 brought to the 15 Dec standards

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3), 16 Dec 2026.

## Problem

A temporary firewall rule (`expire=`) stays in force in the net qube after it expires when qubesd restarts before the expiry, or when a disposable inherits the rule from its disposable template: only `Firewall.save()` arms the expiry timer. The open PR (head 31f22512, one commit, +111 -14) fixes that, but it mixes the fix and its tests in one commit and its body predates the 15 Dec rules (475 visible words, full logs in the folds, a `Models used:` line).

## Code: options

1. Keep the production files of 31f22512 byte for byte and only rebuild the commits. The live runs of 14 Dec tested the backport of this commit to 4.3.53, built as an RPM; its two production files have the same added and removed lines as this commit (backport-equivalence.txt, proof at tracker c4d15cec), so they still hold. main was not run live, and 4.3 needs the fix too.
2. Rewrite to marmarek's sketch from his 11 Dec review (https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763): `_expire_rules()` removes expired rules from `self.rules` and returns the next expiry to its callers. On 15 Dec we asked him whether he still wants that over the current single scheduling helper (https://github.com/QubesOS/qubes-core-admin/pull/999#issuecomment-7736512086), and he hasn't answered. Rewriting now would answer our own question for him and need a new live run.
3. Shrink further. The three shape rounds of 14 Dec on this tree (COUNCIL/REV-999-SHAPE, rounds 1 to 3, GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon) found nothing more to remove after round 1.

Choice: 1. The design question waits for his answer; nothing else in the tree needs to change.

## Commits: options

a. Fix, then all tests. Fails the rule that every commit passes: main's `test_006_auto_expire_rules` breaks on the fix commit alone, because it gives its rule a 1970 timestamp (`loop.time() + 5`), which `save()` now drops from `self.rules`, and its last check compares a list with itself.
b. Three commits. First a `tests:` commit that passes on main and after the fix: `TestVM` is listed in its app's domains, and `test_006` gets a real timestamp, leaves offline mode, runs its timer and checks the rules saved after the expiry (written again in this lane). Then the fix (the two production files of 31f22512). Then a `tests:` commit with the four tests that fail without the fix (`test_008` to `test_010`, `test_190_domain_load_firewall_broken`), unchanged from 31f22512.
c. One commit, as now. Against the 15 Dec rule.

Choice: b. It is the order marmarek asked for on #859 ("write such test first, to see the failure and only then fix it"); ben-grande asked for the tests that pass before the change to come first (#1006), and the rule of 15 Dec (C4.7) puts the new regression tests in a separate commit. The final tree differs from 31f22512 only in the last assertion of `test_006`.

## Text: options

Body, written by prose_writer.py from FACTS.md and the final diff:

A. What breaks, the security grounds with what was shown, then cause and fix in behaviour terms (only `save()` started the timer; loading and cloning start it now, and qubesd loads every firewall at start, logging a warning for a file it can't load). One sentence says why the existing `test_006` changed (C4.3). Then the bold Testing fold (three to five sentences, proof link), one fold with the decisive lines (case A 8 s after expiry, stock and patched), `Fixes QubesOS/qubes-issues#11319` and the disclosure sentence.
B. "See commit message." plus the grounds, the fold and the trailer. Shorter, but the grounds and the reason for the `test_006` change would then sit only in commit messages, and the fix commit's message doesn't carry the grounds.

Choice: A, aiming at the size of the contributors' PRs here (median 61 visible words, guide section 6) plus the grounds a `sec` item needs.

Title: unchanged, `firewall: schedule rule expiry on load and clone [sec:mid]` (the fix commit's subject plus the tag).

Reply: none. Nobody asked for this change, and the thread's open question is ours to marmarek. A push that keeps the code and only splits the commits doesn't need a comment.

## Decision after plan round 1

Round 1 (GPT 6.3 Astra) blocked on three points, answered in round-1/RESPONSES.md. Changes: the first `tests:` commit checks the rules saved after the expiry; the last `tests:` commit changes that check back to the firewall's own list (`fw.rules`), which fails without the fix. The final tree is therefore the tree of 31f22512 (66e8a93b), byte for byte. A new shape round runs on it. The before and after folds quote both cases; the regression checks and the unit arms are sentences in the Testing fold, with the proof link.

## Records

Proof: the live runs, their regression checks and the earlier unit results stay on the published page (tracker c4d15cec). A short new proof folder records the per-commit CI runs and the three unit arms of this layout, and links the live proof. Models for the `models` field come from RESUBMIT-ATTRIB/attribution.json, the REV-999-DEDUP lane records and this lane's transcript.
