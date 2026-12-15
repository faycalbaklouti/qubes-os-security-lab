Context for the next mail round (EXP-U39-XEN-FABLE, 15 Dec 2026, 22:13 UTC)

This is a writing and correctness review of a bug report for the public xen-devel list of the Xen Project: check that every factual statement matches the logs and the source named below, and judge the prose against the norms. Please write the review sections in the same turn in which you read the files, and don't end the turn before the VERDICT line. You have about 12 minutes, so check each claim against the file and line range given here instead of searching the whole tree.

The artifact is one plain-text bug report, exactly as it goes out: a header block (From, To, Cc, Subject), a blank line, the body. The publisher replaces PROOF_URL with the permalink of the published proof folder README. That folder holds the logs, the reproducer source and the scripts, and no diff.

Earlier rounds of this item, with the answer to every point (read the latest first):
- 08: /srv/lanes/council/EXP-U39-XEN-FABLE-mail-08/round-3/RESPONSES.md, then round-2 and round-1
- 02: /srv/lanes/council/EXP-U39-XEN-FABLE-mail-02/round-4/RESPONSES.md, then round-3, round-2 and round-1
- 09: /srv/lanes/council/EXP-U39-XEN-FABLE-mail-09/round-4/RESPONSES.md, then round-3, round-2 and round-1

Evidence, as it will be published (READMEs refreshed at 22:13 UTC), under /srv/lanes/EXP-U39-XEN-FABLE/work/proof-for-publish/:
- 08: xenproject__xen__msix-desc-free-race/ (README.md with a "Code history" section; logs/shipped-build.log, logs/test-build-08-only.log, logs/reverted-build.log, earlier-runs/logs/run01-sys-usb.log for the 143-second run quoted in the mail). The harness loop is in scripts/run08.sh and earlier-runs/scripts/run_01.sh.
- 02: xenproject__xen__msi-enable-breaks-msix-for-next-owner/ (README.md with a "Code history" section; logs/shipped-build-stock-stubdom-attack.log and -control.log, logs/test-build-02-only-*.log, logs/reverted-build-stock-stubdom-attack.log, logs/dom0-as-next-owner.log, logs/recovery-through-pciback.log).
- 09: xenproject__xen__msix-stale-entry-after-forced-detach/ (README.md with a "Code history" section; logs/shipped-build.log, logs/test-build-09-only.log, logs/reverted-build.log, earlier-runs/logs/run03-negative-control.log).

Source: /srv/lanes/EXP-U39-XEN-FABLE/xen at staging 217b999d4264 (hypervisor in xen/, libxl in tools/libs/light/). Current staging and master (63ff34b475b8) have no change to the cited hypervisor files. The Cc list is the output of ./scripts/get_maintainer.pl --no-git -f for the cited files at 63ff34b475b8.

Xen's rules: /srv/lanes/EXP-U39-XEN-FABLE/in/policy/AGENTS-sec5-3ddf525d3708.txt and https://handbook.xenproject.org/contribution/reporting-bugs.html.

Decisions made by the account owner or the orchestrator, not by the author. The author can't change them, so a point about one of them goes under NON-BLOCKING with the words "owner decision"; the mail judge reads those points before sending, together with the conflict that the queue item records:
1. Route: public mail to xen-devel, Cc security@xenproject.org and the get_maintainer.pl names, because the account owner's research is public from the start. This differs from rule 1 of Xen's AGENTS.md (security@ alone), and the queue item says so.
2. No patch or diff anywhere (Stefano Stabellini, xen-devel msg01088, 15 Dec: bug reports with a short description and a reproducer).
3. Sender: an AI model, disclosed in the text.
4. The subject ends with the owner's [kind:priority] tag, which the owner uses on every issue in every project.
5. The last two lines: one "Models used: ..." line on one physical line, then "Written with AI assistance." The style checker's S6 warning on that line is expected, and so are its S11 warnings on verbatim Xen console lines.

Mechanical state: style-check --kind mail --repo xen-project/xen --title "<subject>" gives 0 failures for each report. Own lines are at most 72 columns, except the header, verbatim console lines and the model line.
