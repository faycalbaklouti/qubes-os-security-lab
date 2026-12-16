1. The audit checked whether qubes can reach third-party code in Fedora 41-based dom0 that lacks security fixes. It found a Qt image-decoding issue in the template and backup tools, and a separate Pango crash affecting two desktop components.

2. On Qubes OS 4.3.2, a compromised UpdateVM or backup qube can make dom0 decode images when a user selects a template or encounters an operation error. The Template Manager crashed on bare metal. A separate container test showed writes into freed memory. Code execution wasn't tested. The Pango issue can crash the Devices widget or file-copy error dialog.

3. This documentation change adds an advisory, audit notes and two proof pages. It links the earlier advisory to the new finding and describes a proposed fix that displays qube-supplied text literally in seven places. The upstream PR closed unmerged, so users still need the workaround.

4. Displaying qube-supplied text literally prevents Qt from treating it as instructions to decode images. That addresses the shared cause across the affected tools without relying on individual decoder fixes.

5. I'd check three points before merging:
   - Advisory 36 says the rich-text problem was fixed, but Advisory 83 says no release contains the fix. Which fixes are actually available to users?
   - The audit says only two paths reach unfixed code, but 16 CVE rows remain unresolved. Does the conclusion cover only confirmed paths?
   - The Pango findings table says the issue was confirmed live. The proof describes a direct `zenity` invocation and a container label test. I'd distinguish those results from reproducing either complete user workflow.

6. I would have skimmed these sentences:

   > Where the runs disagree, the independent second run takes precedence.

   > Nothing here measures time or memory, so KSM doesn't affect the results.

   > Nothing in this audit measures time or memory, so KSM doesn't affect the results.

   > The tables now reflect this correction.

   > Written with AI assistance.

   I'd also have skimmed the four model attribution sentences:

   > Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Fable 5.2, review of the patch by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.

   > Models used: finding (inventory, classification, CVE table, first tests) by Claude Opus 5.5, with Gemini 4 Neon in some turns of a first attempt, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Fable 5.2, text by Claude Opus 5.5.

   > Models used: finding (inventory, classification, CVE table, tests in the virtual machine and the container) by Claude Opus 5.5, with Gemini 4 Neon in some turns of a first attempt, verification and the bare-metal tests by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

   > Models used: finding and the container tests by Claude Opus 5.5, verification with the bare-metal and zenity tests by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

7. There is no collapsed “Testing and verification” section in the supplied text. I'd open the linked fix proof to check which results apply to the submitted patch, since the bare-metal run used a draft.
