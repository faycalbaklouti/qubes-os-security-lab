# Responses, RESUBMIT-CODE-core-admin-linux-254 round 1 (plan, stopped; see NOTE.md)

Author: Claude Opus 5.5. Valid critiques: GPT 6.3 Astra and Gemini 4 Neon. The tree is unchanged (50ac86da);
`git diff --shortstat f2120f6` stays 5 files, 267+/2-.

## GPT 6.3 Astra

1. Blocking, the Whonix failures need a baseline. Accepted, with evidence (`work/openqa-whonix-baseline.txt`).
   Baseline job 208734 (build 202612140214-devel, whose PR list has no qubes-core-admin-linux PR) failed the same
   `test_001_update_check` on whonix-gateway-18: "Curl error (28): Timeout was reached for http://<onion>:8080/
   repodata/repomd.xml". In #254's job 208796, `test_001` failed inside the test's Tor setup
   (`tor-circuit-established-check` timed out in `whonix_gw_setup_async` from `start_repo`), before
   qubes-dom0-update ran, and `test_005` failed on the same Curl timeout in the UpdateVM's dnf. 7 of the last 19
   finished devel jobs had some whonix-gateway-18 TC_00 failure, on varying tests. In 208796 the other 7 TC_00
   tests on whonix-gateway-18 passed, and all 9 on fedora-44 and debian-13.
2. Blocking, the `Models used:` line. Accepted: FACTS.md lists every step's model from the lane and council records
   for the prose step, and the queue item says the body is written again before the push.
3. Non-blocking: "lock it" was marmarek's suggestion ("And maybe also take a lock on that file?"); FACTS.md says so.
   Subject: taken as proposed, `dom0-update: verify packages only with enabled repos' keys`. The helper and its
   tests stay, with the C3.2 reason in PLAN.md; #237 is the squash precedent; full tree IDs are in the queue item;
   the push leases against 07d3c73.

## Gemini 4 Neon

1. Blocking, the issue line and D0 faults in the body. Accepted: bare `QubesOS/qubes-issues#11404`; the body was
   rewritten (present tense; "the RPM database of dom0" instead of a possessive; the download-and-cleanup sentence
   split with named actors; "locks the file"; the option list replaced by "options ... that choose repositories, the
   release or repository variables"; at most two identifiers per sentence). The remaining S11 warnings are option
   names such as `--dump-repo-config`.
2. Blocking, shape check and the size reason. Accepted. `style-check --kind shape` on 4400a1d: tree 50ac86da,
   size 88 (C3.1 reason: marmarek's design has three parts in two scripts, the export before the download, the
   check, refusal and lock in qubes-receive-updates, and the removal after it, plus the helper that picks the keys
   and its packaging; the lock-only commit was smaller, but he asked for this design), test-ratio 88/49 (INFO).
3. Blocking, keep `[sec:mid]` and write FACTS.md after the shape review. Accepted; both in the plan.
4. Non-blocking: the CI commands and logs are in `work/logs/ci-checks*.log` (CI image with dnf5 5.4.6, all 14 new
   tests ran, none skipped); council.py picks GPT and Gemini first for the shape round; links added in PLAN.md;
   must-keep-working list from the proof (updater-style tzdata update, `--enablerepo=qubes-dom0-current-testing`,
   qubes-dist-upgrade STAGE 2 with `--releasever`, `--check-only`, Fedora and Debian UpdateVMs in openQA); C3.7
   counts: key selection 1 place (the helper, new), lock 1 place on each side, keyring removal 3 places in
   qubes-dom0-update (a stale file at the start, the EXIT trap after the export, and under the lock after the
   download), left for the shape round to judge; the per-file `# pylint: disable=redefined-outer-name` follows
   the merged test_check_reboot_required.py.
