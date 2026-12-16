# PLAN: publish the results of the #11352 start-up, shutdown and stale-chain audit

Problem: the audit's results (an answer, one security finding, two bugs, known issues seen again, withdrawn claims,
clean checks) are spread over two lane folders, an already published proof page and the fix work's proof. Readers
of the tracker need one page per security finding, one audit page for the rest, and public evidence for each verdict.

## Options and choice

Proof folders:
1. Publish the whole verification session as one folder. Rejected: mixes five topics, needs a large scrub of
   console logs, and its stale-rule counts would sit next to the fix proof's different counts for the same cases.
2. One new folder only where no published evidence exists for a verdict: the 5-of-5 reproduction of the qubesd error.
   Reuse the published start-up page, its second check, the stale-rules proof, the forwarding proof and the earlier
   #11352 proof for everything else. Chosen (brief: reuse existing folders; one folder per finding).
3. Edit the published start-up README to add the Fedora repeats. Rejected: a queued reply pins its hash, and the
   brief forbids changing existing pages beyond what is needed.

Advisory placement for the stale-rules finding: folder 02, LOW, next free number 77. Folder 01 needs the strict QSB
bar; this is a window of seconds that needs earlier, less strict rules for the same address plus a slow rule load,
and the verifier called it not QSB material. Folder 02 already holds firewall timing findings that fall short of 01
(05, 49).

Audit page: docs/audits/exp-11352-order-2026-12-14.md in the shape of the other audit pages (exp-u47): lead, results
table, what was audited, how, findings, claims that didn't hold up, checked and found clean, not covered, links.

Not changed: the counts page that still carries the withdrawn sentence (its correction is queued with the reply to
ryrona2 and applied by the judge), README.md and index pages (documentation lanes add links).

Writer: Claude Opus 5.5 (writer gate, Fable unavailable). Checks: render_md.py --check, style-check --kind issue on
each page, council --kind prose on docs.patch until clean.
