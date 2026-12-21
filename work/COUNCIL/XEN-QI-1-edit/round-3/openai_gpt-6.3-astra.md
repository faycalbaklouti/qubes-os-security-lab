BLOCKING:
- T7: “neither the security team nor xen-devel has replied” | The 11:59 UTC mailbox check establishes no reply on the report thread. It doesn't independently establish that nobody replied on xen-devel. The previous draft isn't independent evidence, and I couldn't verify the public archive. | Put “As of 21 Dec, there was no reply to the report or either follow-up.” before the sentence about the public posting. Retain the 11 Dec reference.

NON-BLOCKING:
- S6, T2: “with a boot-tested patch in a follow-up on 10 Dec and another follow-up on 21 Dec” combines two events in a trailing clause. | Split after “2 Dec.” Then: “The 10 Dec follow-up included a boot-tested patch. A second follow-up went out on 21 Dec.” Keep the dates, but omit the unverified contents of the second message.
- Scope and placement: retain the existing security grounds, evidence links, trace folds and workaround. Keep the related issue after the workaround and before the disclosure. | D3.7–D3.8 and [#11331](https://github.com/QubesOS/qubes-issues/issues/11331) favor a reference over combining two problems. The PR-only D2.6 spoiler requirement doesn't apply.
- W7: “the patch above” makes the reader look back past the report history and workaround. | “Related: #11435, a second ioreq path that the Xen 4.19.6 patch doesn't fix.” This identifies the limitation without duplicating the other report, consistent with [the project's preference for linking existing material](https://github.com/QubesOS/qubes-doc/pull/1676).
- Review scope and handoff | Use the granted fourth round for the changed sentences against the live body. Check for intervening edits or quoted text, rerun D6 on the final issue body, and requeue its new SHA-256 as the written decision requires. Keep these process details out of the issue.

CHOICE: A, with the narrower reply-status claim. B adds unsupported detail. C gives the second problem space that belongs to the demonstrated impact of this one, contrary to [#11331](https://github.com/QubesOS/qubes-issues/issues/11331) and the security-summary guidance in [#9044](https://github.com/QubesOS/qubes-issues/issues/9044).

VERDICT: blocks submission
