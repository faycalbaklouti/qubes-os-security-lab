BLOCKING: none

NON-BLOCKING:
- W4, T7: “The guest then gets the event data of that vCPU.” The preceding “may have entered” and the correction about non-zero stack levels in `RESPONSES.md` make this conclusion too categorical. | “The guest can then get event data from that vCPU.” Likewise, change “the slot still holds” to “the slot can still hold”. Keep “an earlier ring-3 entry”.
- S6, W7: “The swapped build does that, and on it these XTF tests still pass” makes the reader resolve two references before reaching the regression results. | “The swapped build passes all three tests. These XTF tests also pass on that build: example, selftest, pv-iopl and xsa-296.”
- W4, T7: The revised opening, hardware qualifications, distinction between the device model and its kernel, and distinction between counted and recorded values keep observations separate from inference. | Retain these changes. Do not broaden the hardware or Qubes claims. See `SECURITY-WRITING.md` §§2–5 and [the review of QSB-108](https://github.com/QubesOS/qubes-secpack/pull/87).
- W7, S3, T2: The revised specification attribution, revert sentence, staging result order, explicit references to the event-data assignment and redirect, and first full assembly path resolve the earlier ambiguities. | Retain them. Keep the release-qualified references and omit the speculative event types and secondary run counts.
- W8, S7, T7: The separate control columns, regression results, single attributed excerpt and explicit staging limitation serve different purposes. | Keep them together in plain text. Leave complete logs and scripts at the proof permalink. D2.6 applies to PR bodies, not this mail.
- T1, T5: The component-prefixed subject, recipients, public-status sentence, affected releases, workaround, explanation of the proposed correction and absence of patch trailers fit the report format specified in `PLAN.md` and `AGENTS.md` §7. | Retain them. The [Xen submission guide](https://xenbits.xen.org/docs/unstable/process/sending-patches.html) supports the subject and recipient conventions. Keep the required one-line model disclosure despite the documented S6 warning.

CHOICE: Retain 3(a), the self-contained plain-text report, over the short pointer in 3(b). The archive should preserve the observed impact, qualifications, affected releases and decisive comparison without requiring the external page. Keep the full supporting material behind the permalink.

VERDICT: ready after the non-blocking changes
