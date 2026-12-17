1. This updates three advisories to reflect upstream reports, proposed fixes and new test results. The biggest change is that the qubes-ansible advisory now documents a real paranoid restore and a successful live test of the submitted fix.

2. Readers get outdated information about which findings have been reported and which fixes have been tested. The affected users are those running the optional onion-grater profiles, Windows qubes with Xen PV storage, or qubes-ansible from dom0 after restoring an untrusted backup.

3. It links the onion-grater report and PR, distinguishes the tested xenvbd reference change from the unbuilt upstream proposal, and updates the qubes-ansible evidence, priority and submission status.

4. The tested fixes differ from what went upstream. Keeping those distinctions explicit lets readers see which results apply to each version and which claims remain unverified.

5. I’d check the linked reports and proof logs against the new claims. I’d also ask why advisory 87 retains `MEDIUM` in its filename when the PR is `sec:low`, and whether the difference is intentional.

6. I skimmed these sentences:

   > The Salt stack has the same flaw, reported as [qubes-issues#11412][i11412] with the fix [qubes-mgmt-salt#50][pr50].

   > In both runs the planted qube was an `AppVM` based on the test template.

   > Models used: finding and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, reference change and its test runs by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, first patch by Claude Opus 5.5 with Gemini 4 Neon and Gemini 4 Carbon, revised patch and its live run by Claude Opus 5.5, text by Claude Fable 5.2, updated by Claude Opus 5.5.

   > Written with AI assistance.

7. There’s no “Testing and verification” fold in the supplied text. I’d open the linked proof pages because the distinction between tested and proposed fixes is central to these corrections.
