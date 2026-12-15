BLOCKING: none

NON-BLOCKING:
- Recipient, publication date and embargo status | Keep. Xen’s [security policy](https://xenproject.org/developers/security-policy/) supports reporting directly to the security team. The proof README confirms the 13 December publication date.
- Subject, opening and affected configurations | Keep. The subject follows `xen.md` §5. The opening identifies the guest, precondition, affected process and tested revision without claiming host-wide impact. The stub-domain qualification and pinned libvirt comparison limit the scope appropriately (D4.1, T7).
- Regression history and classification question | Keep. The four commit references distinguish the original fixes, the correction and the regression. Asking Xen to classify the observed effect avoids treating the earlier XSAs as proof of present severity (W4, T4).
- Callback timing | Resolved. “It clears the node and only then reads that backend node” matches `evidence-libxl-eject.md`, “Added for round 6,” lines 30–44 of `libxl_disk.c`. The text no longer implies that every watch notification causes a backend read.
- Observed crash, API check and untested consequences | Keep separate. The report identifies who performed each check and explicitly limits the inferred consequences. The evidence supports that distinction (W4, S3, T7).
- Source references and stable branches | Keep. The references identify the relevant functions and revision. The stable comparison claims identical event setup code, without implying live tests on those branches. This follows Xen’s reporting guidance cited in `evidence-libxl-eject.md`, “Added for round 6.”
- Reproduction, diagnostic excerpt and proof link | Keep. The numbered steps and one diagnostic excerpt make the report independently understandable. The dated attribution distinguishes the guest run from the dom0-assisted runs. The single proof permalink preserves the supporting records without filling the mail with logs.
- Fix description and regression checks | Keep. Naming the existing helper explains the intended correction without submitting a patch. The extra checks in the tested build are disclosed, so its result is not attributed to the path change alone. This respects [Stefano Stabellini’s request](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html) for reports without patches.
- Prose and disclosure | No remaining D0 objection. The revised sentences distinguish observations from inference and use consistent Xen terminology. Keep the model disclosure on one physical line as required by `ctx-mail.md`. PR-specific HTML folds and patch trailers do not apply.

CHOICE: n/a

VERDICT: ready
