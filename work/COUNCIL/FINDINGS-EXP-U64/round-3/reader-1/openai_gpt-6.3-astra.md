1. This is a measured boot audit of coreboot, SeaBIOS and Dasharo on an emulated board. It documents one low-priority SeaBIOS security issue, several bugs and the evidence for dismissing other suspected security issues. It also explains what the findings mean for Qubes OS users.

2. Users who rely on firmware PCRs for sealing secrets or remote attestation can miss a change to executable firmware. The SeaBIOS issue requires measured boot, no CBFS verification and a protected bootblock with the rest of the flash writable. The audit identified no physical board with that combination. The default Qubes OS Anti Evil Maid configuration doesn't rely on those PCRs.

3. It adds an advisory, an audit report and five proof pages. It documents the affected configurations, experimental results, limitations and what a fix should accomplish. It doesn't submit a firmware fix.

4. The audit distinguishes missing measurements that defeat a security guarantee from missing measurements that leave an incomplete record. The distinction rests on what the attacker can change under each configuration. The narrow prerequisites and lack of an identified affected deployment explain the low rating.

5. I'd check three things before merging:
   - Does any supported physical board have the flash protection and firmware configuration the advisory requires? If none is known, is the distinction between demonstrated behavior and practical exposure clear throughout?
   - The audit table says adding the payload with CBFS verification rewrote the bootblock. The Anti Evil Maid proof says it *probably* did. Do the first run's records establish that, or is it an inference from the second run?
   - Can a reader independently verify the Dasharo event log replay results? The proof says the logs contain PCR values but no replay output.

6. I would have skimmed these sentences, particularly where they recur across the proof pages:

   > KSM merges identical pages and can affect timing and memory use, but not PCR values.

   > It merges identical memory pages, which can change timing and memory figures but not PCR values.

   > The audit notes list the other findings.

   > The audit notes list all findings.

   > Where the two runs differ, the second run stands.

   > Each boot used the sealed Qubes OS system.

   > The logs are copied unchanged.

   > Nothing else was changed.

   > Written with AI assistance.

7. There is no collapsed section titled “Testing and verification” in the supplied text. I'd open the PCR comparison and the two Anti Evil Maid journals. Those are the shortest way to check the central claim and distinguish successful token unsealing from proof that the secret appeared on screen.
