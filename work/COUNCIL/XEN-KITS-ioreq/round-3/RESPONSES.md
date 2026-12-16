# XEN-KITS-ioreq, answers to round 3

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Round 3 was incomplete: Gemini 4 Neon gave
the only valid critique (no blocking points, "ready after the non-blocking changes"). GPT 6.3 Astra returned only
an opening line, and Gemini 4 Carbon timed out (900 s). Both count as not done. The revision applies Neon's
non-blocking points, so round 4 judges a changed text.

## Gemini 4 Neon

Non-blocking:
- "only from the device model": accepted. XSM_DM_PRIV also admits the control domain, so the sentence is now "Xen
  refuses these operations to domains without device-model privileges over the guest."
- "the Xen heap": accepted ("goes back to the page allocator").
- "meant for pages that Xen allocated": accepted. The error-path sentence is split, and the helper is "meant for
  pages that Xen allocated for the ioreq server itself".
- Bare "It" in step 3: accepted ("The call fails with -EPERM.").
- "cleared ... pointers": accepted ("the NULL page and mapping pointers").
- Fix paragraph tense and pronoun: accepted ("In the build I ran, the rollback ran only when allocating the buffered
  ioreq page failed. On that build, tot_pages stayed at 32752, ...").
- Design trade-off (narrowing the rollback, or a guard in ioreq_server_free_mfn()): not added. A patchless report
  states the property ("the error path never releases a page that was mapped from a guest frame") and leaves the
  design to the maintainers.
- Repeated scope opener: accepted ("I didn't build or run staging 217b999d4264 or the stable branches.").
- Models used S6: kept on one line.

## GPT 6.3 Astra and Gemini 4 Carbon

No valid critique in this round. The round-4 context asks every critic to read only the listed files.
