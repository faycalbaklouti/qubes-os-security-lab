# PLAN: rework of Kicksecure/systemcheck#8 (code and text)

## Problem

`etc/sudoers.d/systemcheck` still gives `user` five `NOPASSWD` rules for commands systemcheck now
runs only through privleap: `journalctl --boot --no-pager`, `journalctl --boot --no-pager
--priority=0..4`, `apparmor-info --boot`, `dmesg ""` and `/usr/sbin/anondate` (any arguments).
privleap gives the raw journal and `apparmor-info` only to the `systemcheck` account and lets
`user` see them through `log-checker`; where `user` can run sudo, these rules skip that.

The open PR already removes exactly these five lines, but its one commit was written by Gemini and
its message is wrong (says four rules, a container test, `[low priority]` in the subject, `Fixes #7`
twice). The PR body was written by Gemini as well.

## Code options

A. Keep the five-line deletion, write it again by hand on current master, new commit message.
   Tree identical to the tested head, so the 13 Dec Qubes-Whonix 18 proof still holds.
B. Also remove other rules that look obsolete (`journalctl ... -u whonix-firewall`, the
   `systemctl status` rules, `ifconfig`, `cat /sys/...`), since systemcheck calls privleap for
   most of them too. Bigger diff, needs a new proof, crosses no boundary (privleap already lets
   `user` read those), and it is a cleanup the maintainers didn't ask for.
C. Comment the rules out with a note instead of deleting. Leaves dead lines; the file's history
   (`0a0248ea`, `07b9148d`, `f10896c5`) deletes or edits rules outright.

Maintainers' preference: A. Evidence: Aaron Rainbolt's own commits on this file are single-purpose
("Only allow dmesg to be run without a password if run without arguments", "Remove duplicate sudoers
config line").
Nothing in the repository asks for wider cleanups from outside contributors.

## Commit layout

One fix commit. No test commit: the repository keeps no tests (AGENTS.md: tests live in
org-ai-assisted/dist-ai), and the behaviour is a removed sudoers rule, which is checked by `visudo
-c` and `sudo -l` in the end-to-end run. Regression check: the dist-ai `systemcheck-tests` suite
(which CI runs and which reads this sudoers file) on base and on the new head.

Commit message, Aaron's style (capitalised imperative, no prefix, short body):

    Remove sudoers rules that privleap actions replaced

    systemcheck reads the boot journal, kernel messages and apparmor-info
    output only through privleap (log-checker), and runs anondate through
    fixed-argument privleap actions. The NOPASSWD sudo rules for these
    commands are no longer used, and where user can run sudo they let it
    read the full boot journal as root without going through log-checker.

    Fixes #7

## Text options (PR body, written by prose_writer.py)

1. Short what-and-why for Patrick and Aaron, then the bold Testing and verification fold with 3-5
   sentences and the decisive lines (base: journalctl rc=0; head: "a password is required"; kept
   rule still works), proof link, `Fixes #7`, disclosure sentence.
2. Same, plus a fold with the full sudo -l listing. Rejected: the full logs stay on the proof page.

Say up front that a default Qubes-Whonix 18 install isn't affected (user-sysmaint-split makes sudo
unexecutable for `user`), so the maintainer can weigh it. Say the dmesg rule wasn't exercised by
the test (empty-string argument) and that `apparmor-info` and `anondate` ran as root but exited
1 and 4 on their own. Title: keep "Remove legacy sudoers rules that bypass privleap [bug:low]" or
change to "Remove sudoers rules that privleap actions replaced [bug:low]" to match the commit.

Proof: new folder proof-for-publish/Kicksecure__systemcheck__8-v3 with the 13 Dec logs copied
byte for byte, the dist-ai suite results, and a README that states the base results exactly (the
old README says all five returned 0, which the log doesn't show).

## Choice

After round 1 (Gemini 4 Neon, answers in round-1/RESPONSES.md): option A, one commit, subject
narrowed to "Remove unused sudoers rules for boot logs and anondate"; PR title the same plus
`[bug:low]`. Body: visible what and why plus default-install scope, then the bold Testing and
verification spoiler, then one plain fold with the decisive before and after lines. The dist-ai
suite is reported only as a base-against-head comparison. Commit references:
https://github.com/Kicksecure/systemcheck/commit/0a0248ea,
https://github.com/Kicksecure/systemcheck/commit/07b9148d,
https://github.com/Kicksecure/systemcheck/commit/f10896c5.


## Hold fix, 16 Dec (pre-judge round 1)

Problem: the body ticks the Kicksecure template's "Legal agreements accepted" box, which agrees to the
organisation's Terms of Service, Privacy and Cookie Policy, E-Sign Consent, DMCA and Imprint on the
user's behalf. Nobody recorded the user's decision to accept them, so the box can't stay ticked.

Options:
A. Drop both template checklists (Mandatory and Optional). The live #8 body has carried neither since
   13 Dec and no maintainer asked for them; lane RESUBMIT-V3-Whonix-kloak fixed the same hold this way.
   The Optional box "tested it locally" only repeats the Testing and verification fold.
B. Keep the template, leave the legal box unticked. Merged maintainer PRs (ex1.md, Kicksecure/systemcheck)
   use the template with the box ticked, so this keeps its shape, and an unchecked box leaves acceptance unconfirmed.
C. Keep it ticked. Rejected: only the user can accept legal terms.

Maintainers' preference: they use the template on their own PRs, but they haven't asked for it on #8 in
three days. The existing PR omits the checklist, but no maintainer has confirmed an exception.

Everything else in body.md stays byte for byte; title.txt is unchanged. Then one cut-only prose round
(council item ...-PR-8-body, round 4) on the result, taking its cut text.

Choice, after the plan round (GPT 6.3 Astra, answers in COUNCIL/RESUBMIT-V3-Kicksecure-systemcheck-PR-8/round-3/RESPONSES.md):
B with the Optional Checklist dropped. The Mandatory Checklist and its links stay with the box unticked, so
the body claims no consent. Whether the user accepts the terms (and the box gets ticked) is a decision for
the orchestrator, recorded in the queue item's notes.

## Hold fix, 16 Dec (pre-judge round 2)

The orchestrator decided (ORCHESTRATOR-DECISIONS.md, 08:13Z and 09:17Z): remove the Mandatory Checklist
entirely, as the posted #8 body has none; no user decision on Kicksecure's legal terms is needed for that.
This is option A above, which replaces choice B. Everything else in body.md stays byte for byte, and
title.txt and tree bac8eb6d are unchanged. Then round 4 of council item ...-PR-8-body (cut-only, granted
by GRANT-ROUND-4), taking its cut text. No new plan round: the orchestrator settled the choice and granted
only the prose round.
