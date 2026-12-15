# DOCS-PROOFS-03, round 7 (prose, part 3 of docs.patch): answers to every point

Author of the revision: Claude Opus 5.5. The round is incomplete: both Gemini critics timed out after 900 s. GPT 6.3 Astra is the valid critique, and every point of it is answered. Part 3 is core-admin-linux 7000, apt-partial and xen-efi, and the 6 core-admin pages. Every claim was checked against the published logs and scripts before the page changed.

## GPT 6.3 Astra

Blocking

1. apt-partial title and lead. Fixed: "APT downloads packages as root while the Qubes updater updates a Debian template"; "The updater gives the `partial` subdirectory the wrong owner and mode" (after-run.log shows `archives` at 0755 root:root and `archives/partial` at 0700 _apt:root with the fix).
2. apt-partial coverage and warnings. Fixed from unit-ci.log: "The run printed one collection warning and a `RuntimeWarning` about a coroutine that was never awaited. The record states 100% coverage for the new method. The published coverage report shows only the whole file, at 62%."
3. 1000: the effect on both disposables, and the backup step. Fixed: "both disposables listed `accept` after a qubesd restart, and the named disposable then got 3 of 3 pings through the firewall qube". The logs say `backup rc=0` and `restore rc=2` (line 53 and 54 of both), so the page says "In the main script the backup worked with both packages, but the restore failed with exit 2".
4. 1005: the reused named disposables and the 14 s. Fixed from raw/run-1005fix.log lines 80 to 90: both named disposables already existed, so the run created neither and shows no start and stop of the normal one. The table cell says "stays, reused", the text says so, and the fold summary says "the normal command runs and its disposable is gone at the check 14 s later".
5. Latency page: "works as intended". Fixed. Every first balance was logged as "urgent (below pref)", so the page now says: "qmemman logged each of those balances as urgent because the qube was below its preferred memory, so these runs don't isolate the check for a raised maximum." "The rule for a raised maximum works" and "So `is_balance_req_for_raised_max()` works as intended" are gone.
6. Latency page: when the key was written, `lock_wait`, and the journal times. Fixed from raw/raise.py, raw/analyze.py and raw/run.sh: "There the new key was already visible when `qvm-prefs` returned, 0.13 to 0.14 s after its start"; `lock_wait` is "how long a qube start still held the lock after the write"; the journal fold says its times are from the mark that the run script logs just before it starts `raise.py`.
7. Both #1006 pages: the holder and the churn. Fixed from hold.py and churn.py: "A holder in m4 requested 1900 MiB and allocated 1856 MiB"; "alternates between allocating and freeing 85 MiB, one change per second".
8. 1006: "almost every memory report", balances and the 13 qubes. Fixed. The title is "qmemman writes thousands of memory targets a minute under load" (21119 targets in 240 s). The lead gives the targets and the bursts, the table row is "bursts of target writes", and the definition says that the record counts each burst as one balance (raw/count.py). "13 qubes were running when each arm started" (raw/run-1006.sh logs the count before the warm-up).
9. 1007: the byte counts and the backup exit code. Fixed from raw/tarhash.py: "The hashes cover everything after the header, and the byte counts are those of the whole stream." The table says "done, rc 0, rc 0" and the fold summary "the backup completes, verify and restore exit 0" (the log prints no exit code for the backup).
10. 1010 title. Fixed: "New qubes inherit protected tags from the tag-created-vm-with feature of their creator". It no longer says who set the feature, and the lead says that dom0 set it in the test.

Non-blocking

11. Raw links and "Files lists the files". Accepted in part: "[All files](#files)." on every page. The raw-log lines stay right after the lead and status, which name the tested revision.
12. 7000 table captions and the repeated result. Accepted: the two tables have the headings "Detach and attach" and "Partition visibility", and the repeated sentence on #246 is gone. The comparison with the 3-line rule stays.
13. 7000 KSM sentence. Accepted: memory sharing doesn't change the device lists and attach results, and the checks don't measure how often the race occurs.
14. xen-efi. Accepted in part: the excerpt now names logs/log-30-serial-reboot1.txt and says that `...` marks a cut. The GRUB row keeps "same as patched" and "same as shipped"; the sentence below the table says that both plugins give the same result there.
15. 1000 opening and excerpts. Accepted: the condition is in the opening paragraph, and both excerpts are folded under summaries that state their outcome. The four-row table stays visible.
16. 1005 "the stock column above". Accepted: "the stock rows of both tables".
17. Latency page wording. Accepted: the rates are given without a cause ("With it, 0.8-3.2 updates per second remained here"); the proposed watch "would remove the wait for a memory report after a raise"; run.sh "reinstalls the stock package and then checks it with `rpm -V`".
18. 1006 section name and lead. Accepted: the section is "Why the target changed later". The paired counts stay in the lead as well as the table, because they are the result.
19. 1007 hashes. Accepted: the eight long writer lines are folded under "The eight writes: the same hashes and sizes with both packages, and less user CPU time with the pull request".
20. 1010 lead and order. Kept: the lead already says that dom0 set the feature and what the new qube got on main and with the pull request. The setup block comes first because the table refers to its values.
21. Hand-written command blocks (raised for part 1 in round 5) are changed here too: 1005, 1006 and 1010 use role names, and the verbatim log lines show the values as run.
