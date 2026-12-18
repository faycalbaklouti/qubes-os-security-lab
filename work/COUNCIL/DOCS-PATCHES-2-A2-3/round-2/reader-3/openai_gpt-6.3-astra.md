1. This is an index of 19 diffs from the December 10 Qubes audit and related research. It describes what each diff addresses, where it was submitted, and what evidence is available.

2. Several problems affect different users. A client qube can bypass the split-gpg2 signing prompt in an opt-in configuration. Cloned qubes can share a manually set IP, and Mirage firewall failures can bypass filtering or disconnect every qube behind the firewall. The user impact of several other diffs is not stated.

3. The README groups the diffs by problem, identifies their target repositories and branches, records upstream status as of December 18, and links to supporting traces for diffs 01–15.

4. Using `.diff` preserves historical `.patch` counts and the SHA-256 checks in `pc-control-proofs`. The rationale for the individual fixes is mostly not stated.

5. What does “verified” mean for each diff? Diff 17's live test couldn't reproduce the crash, and the proofs table stops at 15. I'd check the evidence for 16–19 and whether the upstream PRs contain the archived diffs or revised versions.

6. “These 19 verified `.diff` files come from the 15-track line-by-line and compositional audit of the whole trusted computing base (`238/238` repositories, `82/82` cross-boundary components) and the live dom0 proofs of [Traces 51–56](../../../traces/README.md).”

   “CI passed (`success`) at publication.” (Both occurrences.)

   “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There is no “Testing and verification” section to open. I'd follow the links in “Proofs” to distinguish live before-and-after results from build checks, particularly given the result for diff 17.
