1. The igb driver can move an existing MAC filter from one receive pool to another when both request the same address. The patch keeps a separate entry for each pool while preserving queue steering on i210.

2. A VF can take the PF’s receive entry, causing the PF to stop receiving frames addressed to it. PF macvlan interfaces and other VFs can lose their entries too. The PF can also take a VF’s entry when updating its unicast list. The delivery behavior was demonstrated on an emulated 82576; real hardware remains untested.

3. The driver checks the queue before reusing a matching entry. If the queues differ and neither filter is a steering filter, it looks for another entry. If none is free, it returns `-ENOSPC`.

4. The queue identifies a receive pool for ordinary filters, but steering filters need to change queues. The exception preserves the behavior introduced by commit `872f923c5b38` on i210, which has no VFs.

5. I’d want to know how real 82576 and I350 hardware handles duplicate receive addresses across pools. Does the original owner reliably keep receiving its frames? I’d also check whether the additional register consumption makes the existing VF filter slot leak on `-ENOSPC` more significant, and verify that i210 steering still works.

6. I would have skimmed or skipped these sentences:

   - “An AI code review found this.”
   - “AI tools wrote this patch, the test scripts and this message, and ran the tests.”
   - “AI agents wrote this patch, its message and the test scripts, and ran the tests.”
   - “Models of other families reviewed the patch and the message.”
   - “Models used: patch, test scripts and test runs by Claude Fable 5.2.”
   - “Models used: message, test runs and rebase by Claude Opus 5.5.”
   - “Models used: review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.”
   - “Written with AI assistance.”

7. Yes, although there is no collapsed “Testing and verification” section in this rendering. I’d open one to check the before-and-after receive results and the hardware coverage. The visible test paragraph already answers both questions.
