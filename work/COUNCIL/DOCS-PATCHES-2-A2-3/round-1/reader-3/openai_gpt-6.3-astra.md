1. This is an index of 19 diffs from the December 2026 Qubes OS audit and related research. It tells me what each diff addresses, which repository it targets, where it was submitted and where to find the test results.

2. Several problems affect Qubes users. A Split GPG client can bypass the signing prompt, cloned qubes can run with conflicting IP addresses, and a Mirage firewall crash can disconnect every qube behind it. The table doesn't explain the user-visible problem for several other diffs, particularly 14–19.

3. The README collects the proposed fixes, maps them to upstream issues and pull requests, and links the supporting evidence. It also records which fixes weren't submitted and, in some cases, why.

4. The `.diff` extension preserves historical patch counts and existing SHA-256 checks. The rationale for individual fixes is mostly not stated.

5. I'd ask what qualifies all 19 diffs as verified. The proof table stops at 15, and the live test for 17 couldn't reproduce the crash. I'd also ask why the introduction calls everything after 06 a reference diff when the submission table records upstream patches and pull requests for several of them. Were those submissions different versions of the archived diffs?

6. I skimmed these sentences:
   - “These 19 verified `.diff` files come from the 15-track line-by-line and compositional audit of the whole trusted computing base (`238/238` repositories, `82/82` cross-boundary components) and the live dom0 proofs of Traces 51–56.”
   - “CI passed (`success`) at publication.”
   - “CI passed (`success`) when this folder was published.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. I'd follow the links in “Proofs” to establish which fixes were tested live and which were only built or checked against source. I'd particularly want the missing evidence for 16–19.
