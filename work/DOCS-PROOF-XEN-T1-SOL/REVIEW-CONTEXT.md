# Scope and evidence for the proof review

This is a report of an existing privileged dom0 reliability observation. It is not a reproducer, security advisory, upstream submission, or fix. Check the two new pages together. Keep the exact build identifiers, the normal-use permission control, the selected outcome lines and the exact provenance disclosure. Review the scope of the result as well as the lead and the readability of the rendered pages.

The original evidence shows three CLI runs and one additional client-library run. The normal-use permission control succeeded. The kernel logged a segmentation fault, `xenstored.service` showed no tasks despite its active status, and each follow-up read timed out with exit 124. No assertion, guest-to-dom0 boundary crossing, or patched result was observed.

The proof author's checks compare the selected console lines by exact bytes with the original logs. The capture is from an unmodified Xen 4.22.0 release image built with the recorded packaging revision, with KSM set to 0 in dom0 and on the host. The build ID is not a Git revision. The public excerpts contain outcomes only and omit the requests that caused the crash and the lab's identifiers.

Both files are new. There is no before image of an existing page. The long exact console lines are in their own scrolling blocks, not in the primary text flow.
