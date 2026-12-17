1. This is a follow-up to a xen-netback use-after-free report. It extends the reproduction to Linux 6.12.122 with bridged networking and explains why routed networking behaved differently on 6.12 and 6.18.

2. A guest disconnecting its network interface while the backend forwards its packets can cause the backend kernel to write to freed memory and crash. The reported crashes required an artificial delay. The author didn't test bridged disconnects without it.

3. The mail reports that adding an RCU read-side critical section prevented the observed faults. What the section covers is not stated.

4. Not stated. The mail explains the difference between bridged and routed networking, but assumes I remember why the proposed RCU section fixes the race.

5. There's no patch here to merge. I'd check the original report for the lifetime argument behind the RCU fix and ask whether the fault has ever occurred without instrumentation. I'd also distinguish the versions tested from the affected ranges inferred from source.

6. I skimmed these sentences:

   > There is still no embargo.

   > The finding, new proof and tracker are public: PROOF_URL

   > Written with AI assistance: Claude Opus 5.5 flagged the 6.12 package, checked the source and wrote this mail, Gemini 4 Neon ran the 6.12 tests on bare metal, and GPT 6.3 Astra reviewed the plan and the text.

7. There is no "Testing and verification" section to open. I'd follow the proof link to check the crash trace and the evidence that the delay fired with the RCU fix in place.
