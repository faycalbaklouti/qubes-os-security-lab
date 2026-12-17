1. This updates three security advisories to reflect upstream reports and new test results. It distinguishes the proposed onion-grater fix from the tracker patch, documents the Windows storage driver test results, and confirms the qubes-ansible problem after an actual backup restore.

2. Readers get outdated information about which findings have been reported and which fixes have been tested. The Windows advisory says the proposed checks were never tested, and the Ansible advisory says the revised patch still awaits testing. Both now have test results.

3. It adds upstream references, describes what each tested fix covered, and records the remaining limitations. The Ansible advisory now distinguishes the original test with a manually created qube from the later test with a restored qube.

4. The upstream proposals differ from the tested patches. Readers need to know which results apply to which version, especially because the Windows reconnect behavior remains untested.

5. I'd check that the linked proofs support the new claims and that the upstream reports describe the same changes. Why does the Ansible advisory retain MEDIUM when its PR is tagged `sec:low`? Does onion-grater#16 describe a proposed fix or one already merged?

6. I would have skimmed these sentences:

   > The Salt test showed a paranoid restore creating a hidden qube with that name on Qubes OS 4.3.2 with the same restore code.

   > Both patches passed their respective live runs and unit tests.

   > Models used: finding and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, reference change and its test runs by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, first patch by Claude Opus 5.5 with Gemini 4 Neon and Gemini 4 Carbon, revised patch and its live run by Claude Opus 5.5, text by Claude Fable 5.2, updated by Claude Opus 5.5.

7. There is no “Testing and verification” section in the supplied text. I'd open the linked Windows and Ansible proofs because the new test results are the main reason to merge these corrections.
