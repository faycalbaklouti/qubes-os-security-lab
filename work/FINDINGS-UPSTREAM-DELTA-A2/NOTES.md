# FINDINGS-UPSTREAM-DELTA-A2: lane notes

Continues FINDINGS-UPSTREAM-DELTA, which was stranded on lanes4. Started 2026-12-16T18:24:48Z on aws2 (`boot_id` e8ad5338-df7d-4ce8-b79d-67546ebeb636).

## Models in this lane

- 18:24 to about 18:48 UTC: Claude Fable 5.1 (`anthropic/claude-fable-5-1`; the writer gate moved the lane from Fable 5.2, see family.note). It read the prior lane, the queue, the finder's and verifier's records and logs, cloned the tracker, copied and scrubbed the verifier's logs and scripts into two proof folders, wrote PLAN.md, drafted both finding pages and the audit page, and ran style-check once.
- About 18:48 UTC: the next Fable 5.1 turn was blocked by Anthropic's usage-policy filter ("restrictions on violative cyber content"). The refusal fallback moved the turn to Claude Opus 5.5 (`anthropic/claude-opus-5-5`). The brief allows Opus 5.5 where Fable declines, so the lane went on; no page asks for anything beyond what a reader needs to check the claims.
- From 18:49 UTC: Claude Opus 5.5 did everything else (fixes, the fourth page, checks, council, delivery). It did not open the C test programs; it copied files and scanned them mechanically.

skills loaded: qubes-description-quality, clear-human-communication 2026-12-16T18:35Z (Fable 5.1)
skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council, rules/PROOF-RULES.md 2026-12-16T18:55Z (Opus 5.5, after the model switch)

## State checked before writing

- Tracker on aws: HEAD 473d4fc8e at 18:51Z; the clone was then pulled to bae0863be (fast-forward, no clash). None of the four new paths exists there. `proofs/QubesOS__qubes-issues__11352` and `proofs/QubesOS__qubes-issues__11352__start-up-and-shutdown` exist, so the #11352 item is skipped as the brief says.
- JUDGE-QUEUE: `UPSTREAM-DELTA-REVIEW-20261214-ver-core-admin-810-comment` and `-vchan-xen-48-comment` are in items/ and held/. `CT-20261214-QubesOS-qubes-issues-11352` is in items/, claimed/ and done/ (reply posted 14 Dec 04:41Z, https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732). FINDINGS-UPSTREAM-DELTA queued nothing (its lane dir holds BASE.txt, NOTES.md and STATUS only). This lane queues nothing.
- Upstream at about 18:55Z: qubes-core-admin `main` fb2b66d8, `release4.3` d092db8b, qubes-core-vchan-xen `main` 866285a (`git ls-remote`). Raw files at fb2b66d8: `app.py:2086-2087` still fires `property-reset:allowed_reboots` with `name="netvm"`; `systemstate.py` `save_mem()` still compares `info[0]["domid"] != domid` with a string domid, indexes `info["maxmem_kb"]`, and `release_unclaimed_mem()` logs `%d`. `release4.3` `templates/libvirt/xen.xml:114` is `<on_reboot>destroy</on_reboot>` (main: `preserve`), and its `qubesvm.py` has no `allowed_reboots`.

## Claims checked against the raw files

- #810 page: all six quoted arm-1 lines and the four new arm-2 lines occur verbatim in `arm1-baseline.log` and `arm2-patched.log`. Runs started 12:02:35, 12:06:29 and 12:18:27 UTC (`utc=` lines); marmarek's report on #810 was at 11:38:50 UTC (held note), so the old sentence "about half an hour after the runs below" was wrong and is gone. `BASELINE_QMEMMAN_SAVE_MEM = False` with `save_mem(domid='5')` and the warning; `PATCHED_QMEMMAN_SAVE_MEM = True`, `releasing reserved domain 12` 17 s after the save (`UNCLAIMED_EXPIRATION_S = 15`). qmemman unit tests: `Ran 7 tests`, `OK`. `fix.patch` changes six lines in app.py, systemstate.py (3), integ/misc.py and qubesvm.py; the old note "its first two hunks landed upstream" was wrong (upstream fixed the qubesvm.py and misc.py slips) and is corrected. The libvirt patch `0020-libxl-Propagate-reboot-stopped-reason.patch` exists in qubes-core-libvirt main with `VIR_DOMAIN_EVENT_STOPPED_REBOOT = 8`; `7f449469` is that repository's "version 12.8.0-2" commit, so the page now ties the hash to the version.
- #48 page: the four quoted lines occur verbatim in `qrexec-daemon-3arms.log`; pids 4072, 4806 and 6030, `cpu_ticks_delta=0`, "vchan connection timeout", 125, `libasan`, `HAVE_RELEASE_DOMAIN_DOMID_WATCH`, `xen-hypervisor-4.19.6-7` and `qubes-core-qrexec-dom0-4.3.15-1` are all in the logs. The README table says `send` and `read` stayed blocked in arm 1 and `recv` in arm 3, while `write` returned; the lead and the audit page said "each of the four blocking calls" and now say three.
- Checks page (new): counts and failure sets from `tests.json` (base and tip: the same 38, 34 in `api_admin.py` TC_00_VMs and 4 in `app.py` TC_80_QubesInitialPools; each PR head equals its merge); `testclass` KeyErrors and "no such method" lines and the `losetup` failure in `tip.log`; versions and the image digest in `build-img.log`; 25 PRs and the two conflicts in `mergecheck.txt`; one conflict block in `pr1006-merge-conflict.diff`; `freshness-recheck.txt` holds only the `checked=` line, which `fresh.sh` writes after copying the (empty) list of moved branches. `backport-compare.py` lists the `git cherry` "+" commits (no patch-id twin). The 8/5/4/1 split was checked entry by entry; the two unclear ones were settled from upstream patches (2f81742655 adds the import in `qubes/tests/ext.py`; 796d9095df's `management_dispvm` line is in `qubes/tests/vm/mix/dvmtemplate.py`; 5761ef98c1's extra lines are a test-file header and the spec file). `release4.3` `qubesvm.py` has five `domain-start-failed` calls that pass the exception text (two escaped since bf614886, plus the prohibit-start one with a fixed text); `main` routes all five through `notify_failed_startup()`.
- Audit page: "matched ... at 04:57 UTC" and "the verification pass found no further movement at 11:40 UTC" had no published log behind them and are gone; the recheck time is 05:48 (`freshness-recheck.txt`). The queued-patch sentence (internal pipeline) and the #49 "silent merge" detail (finder's reading, not in a log) are gone; #49 now links its published revision proof. The #11352 line is gone (another audit).

## Scrubbing

- The two finding folders: Fable 5.1 replaced lab qube names, the scratch path and a host note in the scripts; a mechanical scan (host names, lane names, internal paths, IP and instance-ID patterns) finds nothing in the logs, scripts or test programs.
- The checks folder: `qubes-lab-aws2` became `build-host`, `udr-core-admin-ci` became `core-admin-ci`, lab paths in the scripts became `/work` and `/repos`, and three comments lost "aws2". The same scan is clean.

## Council

- Round 1 (19:30Z, prose, `--author anthropic/claude-opus-5-5`, context `council-in/context.md`): GPT 6.3 Astra, 53 cuts, reader 0 points, RESULT clean. Prose diff 46,393 bytes in. Cuts taken with corrections; reader questions 1 to 4 answered in the text (round-1 RESPONSES.md).
- Round 2 (19:41Z, context `council-in/context-r2.md`): GPT 6.3 Astra, 46 cuts, reader 0 points, RESULT clean. Prose diff 44,579 bytes in. Cuts taken with corrections; reader questions 1 to 4 answered (round-2 RESPONSES.md). No third round: the council's next step after a clean round is to take the cuts with restorations.
- The review row of the audit page names GPT 6.3 Astra for both rounds; both rounds did run on it.

## Delivery

- docs.patch: 42 new files, 340,546 bytes, all mode 100644, no binary hunks. BASE bae0863be729857b2923399c9e472e76f358627e. `git apply --cached --check` passes on BASE and on the tracker head e4ee7b3e2 (16 Dec about 19:55Z); none of the 42 paths exists at either.
- Final checks: style-check 0 FAIL on all four pages (11 W11 WARNs answered in SUMMARY.md), render_md --check 0 errors and 0 warnings, verbatim check of every fenced log line passes, scrub scan clean.
