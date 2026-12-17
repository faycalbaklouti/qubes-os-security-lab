Context for mail round 10 (EXP-U39-09-COUNCIL, 17 Dec 2026)

This is a writing review of one plain-text bug report for the public xen-devel list of the Xen Project. The artifact is the report exactly as it goes out: a header block (From, To, Cc, Subject), a blank line, the body. The publisher replaces PROOF_URL with the permalink of the published proof folder README, which holds the logs, the reproducer source and the scripts, and no diff. Please give your whole answer in the same turn in which you read the files.

Changes since round 9 (the author's answer to every point: /srv/lanes/council/EXP-U39-XEN-FABLE-mail-09/round-9/RESPONSES.md): six of the round-9 cuts are in, two of them with words kept ("only" and "on a build" in the retest sentence, "moving to another domain" in the fix sentence). The cut in the cause paragraph and the one that dropped "the device was" are not in. Following the round-9 reader, the clause about the Xen boot options is gone, and the sentence about the Qubes patches moved to the paragraph about versions.

Facts the text must keep: the precondition and which guests it covers (the forced detach, a vector still bound, a guest whose device model runs in a stub domain); the shipped package; which device was tested; that the test build had only the one change; the untested configurations; the versions and the 2009 commit; that the Qubes patches don't touch vmsi.c or passthrough/pci.c; the question to the maintainers; the disclosure lines at the end.

Evidence, as it will be published: /srv/lanes/EXP-U39-XEN-FABLE/work/proof-for-publish/xenproject__xen__msix-stale-entry-after-forced-detach/ (README.md; logs/shipped-build.log, logs/test-build-09-only.log, logs/reverted-build.log; earlier-runs/logs/run03-negative-control.log; poc/msix-stale.c). Source: /srv/lanes/EXP-U39-XEN-FABLE/xen at staging 217b999d4264 (hypervisor in xen/, libxl in tools/libs/light/).

Decisions made by the account owner or the orchestrator, not by the author; leave them as they are:
1. Route: public mail to xen-devel, Cc security@xenproject.org and the get_maintainer.pl names.
2. No patch or diff anywhere (Stefano Stabellini, xen-devel, 15 Dec: bug reports with a short description and a reproducer).
3. Sender: an AI model, disclosed in the text.
4. The subject ends with the owner's [kind:priority] tag.
5. The last lines: "AI models found and tested this bug ...", one "Models used: ..." line on one physical line, then "Written with AI assistance."
