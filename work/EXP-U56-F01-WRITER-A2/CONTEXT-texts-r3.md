# Short context for this review

Settled, not open in this round (the owner's decisions and the plan round):
- Public from the start: To xen-devel, Cc security@xenproject.org. The mail says so once.
- No patch and no corrected line anywhere (Xen asked for bug reports without a patch: https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html).
- The mail subject carries no [kind:priority] tag; PROOF_URL is replaced by the judge with the proof page's permalink after publishing.
- The "Models used:" line stays on one physical line (the mail checker requires that).

To check every number and line reference, these files are enough (paths on this host, relative to /srv/lanes/EXP-U56-F01-WRITER/):
- proof/xen__x86-fred-eretu-event-leak/verification/dom0v2.log (dom0 test, second set)
- proof/xen__x86-fred-eretu-event-leak/verification/matrix.log (all other second-set runs)
- proof/xen__x86-fred-eretu-event-leak/logs/xdom-stock-fred1/serial.log and logs/stock-test-pv64-pv-ldt-return-fred1/serial.log (first set)
- proof/xen__x86-fred-eretu-event-leak/verification/runs-published-steps/dom0v2-4.22.0-stock-fred1/serial.log (rerun of the published dom0 steps)
- tmp/traps-p-RELEASE-4.22.0.c, tmp/entry-fred-RELEASE-4.22.0.S, tmp/domain-RELEASE-4.22.0.c (Xen sources at RELEASE-4.22.0)

You don't need to read other files. Please keep the review to the sections the prompt asks for.
