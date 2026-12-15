Context for the next mail round (EXP-U39-XEN-FABLE, 15 Dec 2026, 21:28 UTC)

This is a writing and correctness review of a bug report for the public xen-devel list of the Xen Project: check that every factual statement matches the logs and the source named below, and judge the prose against the norms. Please write the review sections in the same turn in which you read the files, and don't end the turn before the VERDICT line. You have about 12 minutes, so check each claim against the file and line range given here instead of searching the whole tree.

The artifact is one plain-text bug report, exactly as it goes out: a header block (From, To, Cc, Subject), a blank line, the body. The publisher replaces PROOF_URL with the permalink of the published proof folder README. That folder holds the logs, the reproducer source and the scripts, and no diff.

Earlier rounds of this item, with the answer to every point (read these first):
- 08: /srv/lanes/council/EXP-U39-XEN-FABLE-mail-08/round-1/RESPONSES.md
- 02: /srv/lanes/council/EXP-U39-XEN-FABLE-mail-02/round-1/RESPONSES.md and round-2/RESPONSES.md (round 2 had no valid critique)
- 09: /srv/lanes/council/EXP-U39-XEN-FABLE-mail-09/round-1/RESPONSES.md and round-2/RESPONSES.md

Evidence, as it will be published (rebuilt at 21:22 UTC with the final logs), under /srv/lanes/EXP-U39-XEN-FABLE/work/proof-for-publish/:
- 08: xenproject__xen__msix-desc-free-race/ (README.md; logs/shipped-build.log, logs/test-build-08-only.log, logs/reverted-build.log, earlier-runs/logs/xen-serial-crash-excerpts.txt for the 143-second run quoted in the mail). New since round 1: logs/test-build-08-only.log is complete: 1,200 s, toggles=18937, no crash, driver bound again. One toggle is one round of setting and clearing MSI-X Enable (poc/msix-race.c, the loop at the end of main()).
- 02: xenproject__xen__msi-enable-breaks-msix-for-next-owner/ (README.md; logs/shipped-build-stock-stubdom-attack.log and -control.log, logs/test-build-02-only-attack.log and -control.log, logs/reverted-build-stock-stubdom-attack.log, logs/dom0-as-next-owner.log, logs/recovery-through-pciback.log).
- 09: xenproject__xen__msix-stale-entry-after-forced-detach/ (README.md; logs/shipped-build.log, logs/test-build-09-only.log, logs/reverted-build.log, earlier-runs/logs/run03-negative-control.log).

Source: /srv/lanes/EXP-U39-XEN-FABLE/xen at staging 217b999d4264. Current staging and master (63ff34b475b8, 19:24 UTC) have no change to xen/arch/x86/msi.c, xen/arch/x86/hvm/vmsi.c, xen/drivers/passthrough/pci.c or xen/arch/x86/irq.c, so the cited line numbers hold. The cc list is the output of ./scripts/get_maintainer.pl --no-git -f for the cited files at 63ff34b475b8.

Xen's rules: /srv/lanes/EXP-U39-XEN-FABLE/in/policy/AGENTS-sec5-3ddf525d3708.txt and https://handbook.xenproject.org/contribution/reporting-bugs.html.

Fixed by the account owner or the orchestrator, not by the author. Judge the text as the text that goes out under these decisions, and raise one of them only if a change to the text would resolve it:
1. Route: public mail to xen-devel, Cc security@xenproject.org and the get_maintainer.pl names. The research is public from the start; the orchestrator set this route on 15 Dec. The queue item records the difference from Xen's AGENTS.md rule 1 for the mail judge.
2. No patch or diff anywhere (Stefano Stabellini, xen-devel msg01088, 15 Dec: bug reports with a short description and a reproducer).
3. Sender: an AI model, disclosed in the text.
4. The subject ends with our [kind:priority] tag (the account owner's rule for every issue we open, in every project).
5. The last two lines: one "Models used: ..." line on one physical line, then "Written with AI assistance." The style checker's S6 warning on that line is expected, and so are its S11 warnings on verbatim Xen console lines.

Mechanical state: style-check --kind mail --repo xen-project/xen --title "<subject>" gives 0 failures for each report. Own lines are at most 72 columns, except the header, verbatim console lines and the model line.
