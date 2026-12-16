1. The report shows that Anti Evil Maid setup and installation work with an emulated TPM 2.0 on Qubes OS 4.3.2, despite the documented TPM 1.2 requirement. It stops short of proving that sealing and unsealing work because the test machine lacks Intel TXT.

2. Users following the package README on TPM 2.0 get a missing-file error when checking kernel support. The documentation also tells them that only TPM 1.2 is supported. The sealing failure on this test machine is expected.

3. The report documents the test results and their limits. An existing PR updates the documentation page but leaves the package README unchanged. A proposed change to the README is not stated.

4. Refusing to seal is correct because the PCRs provide no evidence of what booted without a measured launch. Why the documentation update excludes the package README is not stated.

5. I'd check whether the documentation distinguishes successful TPM 2.0 setup from verified end-to-end support. I'd also ask what TPM 2.0 users should run instead of the README's kernel check.

6. I would have skimmed these sentences:
   - “The KVM host had KSM on.”
   - “Neither timing nor memory affects these results.”
   - “Models used: runs by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. The results and limitations are already visible. I'd open the linked setup and sealing logs to check the two failures against the report.
