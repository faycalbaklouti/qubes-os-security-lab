1. This revises 26 proof pages covering Qubes OS and related projects. It explains what each test established, which revision it tested, and where to find later results, corrections or withdrawn patches.

2. Maintainers and users following an older proof link could mistake a test of an earlier patch for evidence about the current revision. For example, the first SecureDrop fix exported to a drive labelled `CLÉ`, while the revised fix rejects that label.

3. The change puts the findings and before-and-after results near the top of each page, identifies the tested revisions, links subsequent tests and spells out what the tests did not cover. It also records upstream decisions and who wrote and reviewed the documentation.

4. Keeping the original test records alongside links to later revisions preserves the evidence behind earlier reports. Readers can see which conclusions still hold without confusing a simulated test with a live run or a withdrawn fix with the proposed solution.

5. I would check that the revision links resolve, the result tables agree with the original logs, and the stated upstream decisions match the correspondence. I would also ask about three passages:
   - Advisory 20 says no RemoteVM means “nothing here applies.” Does that refer only to H02-01? The disposable policy findings appear independent of RemoteVM.
   - The disposable fetch record describes 39 checks and says the log starts with 25 passing checks. Are those 25 additional checks or part of the 39?
   - The GRUB opening describes allocation failures without mentioning until much later that the test injected them. Could that qualification appear with the result?

6. I would skim these sentences, particularly after encountering them on several pages:

   - “Only host names, addresses and instance IDs would be replaced for publication.”
   - “Nothing here depends on timing or memory accounting.”
   - “KSM was off in dom0, and nothing here depends on timing or memory.”
   - “No claim in the mailed series was contradicted.”
   - “The live KVM test used a Whonix gateway and workstations on the real Tor network.”
   - “The scripts are in `scripts/`.”
   - “The throwaway qubes, template and policy file were removed afterwards.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.”
   - “Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open in this text. The proof pages already show the results, setup and limitations. I would follow the linked revision records and raw logs when checking a particular claim.
