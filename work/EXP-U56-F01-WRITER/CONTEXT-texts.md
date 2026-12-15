# Context for the council on the EXP-U56-F01 texts

What is judged: a public, patchless bug report for xen-devel (planned/xen-fred-eretu-mail.txt, exactly as it would be sent, PROOF_URL to be replaced by the judge with the commit permalink of the proof folder after publishing it) and the public proof page (proof/xen__x86-fred-eretu-event-leak/README.md).

Settled decisions (not open for this round, reasons in PLAN.md and the round-1 RESPONSES.md of item EXP-U56-F01-WRITER):
- Public from the start, To xen-devel with Cc security@xenproject.org: the owner's standing decision ("No embargo for our findings: treat them as public from the start; send Xen findings to xen-devel or tell the security list they are public, and never promise private-first reporting"). It conflicts with rule 1 of Xen's AGENTS.md; the mail states the public status once.
- No patch and no corrected line in the mail or the proof folder (Stefano Stabellini, https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html: "Bug reports without a patch, ideally with a short description and a reproducer").
- Subject without our [kind:priority] tag (Xen subjects are component: summary); queue tag [sec:low].
- The Qubes OS R4.4 scope and "R4.3 unaffected" belong in the opening lines (lane brief), after the Xen-terms grounds.

Evidence on this host (read-only for critics):
- Proof folder with all logs: /srv/lanes/EXP-U56-F01-WRITER/proof/xen__x86-fred-eretu-event-leak/ (logs/ = first set, verification/runs/ = second set, verification/runs-published-steps/ = rerun of the dom0 steps by the writer on 15 Dec 13:45Z; summaries in verification/matrix.log and verification/dom0v2.log).
- Lane notes with the duplicate check and every checked fact: /srv/lanes/EXP-U56-F01-WRITER/NOTES.md
- xen.git sources at the named commits: /srv/lanes/EXP-U56-F01-WRITER/tmp/traps-p-RELEASE-4.22.0.c, tmp/traps-p-217b999d4264.c, tmp/entry-fred-RELEASE-4.22.0.S, tmp/domain-RELEASE-4.22.0.c, and the bare clone /srv/lanes/EXP-U56-F01-WRITER/tmp/xen.git (git -C ... show <rev>:<path>).
- Xen's AGENTS.md (staging, unchanged since 5a6de28c70): /srv/lanes/EXP-U56-F01-WRITER/evidence/aws/EXP-U56/notes/xen-AGENTS.md
- Finder and verifier summaries (internal): /srv/lanes/EXP-U56-F01-WRITER/evidence/u56-SUMMARY.md, evidence/u56ver-SUMMARY.split.txt

Model record for the "Models used:" line (assistant messages counted in the transcripts): finder lane Claude Opus 5.5 477 + 86, Gemini 4 Neon 13 (one log recheck, after the main model declined a turn); verifier lane Gemini 4 Neon 49 and Gemini 4 Carbon 19, Claude Opus 5.5 0; texts by Claude Opus 5.5 (this lane). Reviewers: GPT 6.3 Astra and Gemini 4 Neon completed plan round 1 here; GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon completed the earlier review of the report plan (council EXP-U56-F01-xen-report round 1). The line is checked against the final rounds before the item is queued.

Please verify every number and line reference in the texts against these files.
