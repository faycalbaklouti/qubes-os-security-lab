1. This page retracts five claims from an earlier analysis of a live Qubes security demonstrator. The demonstrator showed an information leak and a kernel use-after-free, but did not establish that a guest could execute code in dom0.

2. Readers relying on the earlier logs and notes could overstate the security impact in advisories or reports. Which Qubes users or configurations are affected by the underlying bugs is not stated.

3. It retracts the claims about repeated, attacker-controlled counter increments, corrects two mistakes in the earlier analysis, and narrows the description of what the demonstrator proved.

4. Later checks showed that the earlier analysis counted unrelated events and relied on incorrect assumptions. Recording the corrections explicitly lets readers understand why the earlier conclusions no longer hold.

5. I'd check that the linked README incorporates all five corrections, that the original logs are clearly marked as superseded, and that the revised claims link to the evidence supporting them.

6. I would have skimmed these sentences:
   - “The decisive check showed:”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. Yes. I'd want to see the evidence behind the retractions, especially the revised limit on what the demonstrator established. There is no “Testing and verification” section in the rendered text.
