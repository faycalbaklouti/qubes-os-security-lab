1. This documents how far Anti Evil Maid gets with an emulated TPM 2.0 on Qubes OS 4.3.2. Setup and installation succeeded, but sealing correctly failed because the VM lacked Intel TXT. The test also exposed a discrepancy between the documentation and the package’s behavior.

2. Users following the package README on TPM 2.0 are told that only TPM 1.2 is supported and encounter a missing file during the kernel check. The test does not establish whether the complete process works on TPM 2.0 hardware with Intel TXT.

3. The change records the test results, links the surviving evidence and explains why the full serial log is missing. It identifies a separate documentation PR that leaves the package README unchanged. No package fix is described.

4. The emulated TPM lets the author test setup and installation without physical hardware. The text explains why sealing must fail without a measured launch and why only excerpts of the serial log are available.

5. I’d check that the surviving excerpt contains the cited tboot messages and that the other logs support the reported results. I’d also ask whether the package README correction is tracked separately and whether anyone has completed a successful seal and unseal on TPM 2.0 hardware with Intel TXT.

6. I would have skimmed these sentences:

   > The KVM host had KSM on.

   > Neither timing nor memory affects these results.

   > Models used: runs by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, the note on the lost log by Claude Fable 5.1.

   > Written with AI assistance.

7. There is no “Testing and verification” fold in this rendering. The results are already visible. I would open the serial excerpt because the original log is unavailable and the screenshot starts after the relevant messages.
