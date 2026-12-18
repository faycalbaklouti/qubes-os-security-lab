1. This rewrites 20 advisories and the index for findings outside the tracker's main Qubes security category. It explains which problems affect ordinary Qubes installations, which require optional software, and what users can do about them.

2. Some bugs disrupt normal Qubes use, such as preloaded disposables keeping old firewall rules. Others break security guarantees for users of particular software: Arch Linux templates ship a private signing key, Wyng can silently lose backup encryption, and split-gpg2 can allow RSA signatures without signing confirmation. The text doesn't state what was wrong with the previous documentation.

3. Each report now leads with the impact, affected configurations and recommended action. It distinguishes live tests from harness results, records upstream fixes and corrections, and links to supporting evidence. The index ranks default and optional installations separately.

4. A reader needs to know whether a finding affects their installation before deciding what to do. The distinction between the tracker's inclusion criteria and Qubes' own security policy also explains why this folder contains genuine security bugs alongside reliability fixes.

5. I'd check three things before merging:
   - Advisory 58 says the main folder covers only default installations. The index says default **or very common** setups. Which criterion applies?
   - The index's 30-minute disk-fill estimate for advisory 60 should retain the assumption of 12 GiB free and make clear that it was calculated, not measured live.
   - Advisory 58's opening workaround should include checking which key the decryption prompt names. The report itself explains why requiring confirmation alone is insufficient.

6. I would have skipped these sentences:
   - “It is still worth fixing.”
   - “They are still worth fixing, because each is a kernel bug on a path that another qube feeds.”
   - “The other fixes concern robustness and builds.”
   - “They are still worth fixing, because people install these packages to prevent exactly this kind of leak.”
   - “They are still worth fixing: each is code that trusts input it shouldn't, in tools people use around Qubes.”
   - “The ranking is the same as above.”

7. There is no section labelled “Testing and verification” in the supplied text. I'd open the Arch Linux before-and-after evidence and the Wyng test details because those findings warrant immediate decisions about trusted packages and backups. I'd leave the review records collapsed unless I needed to resolve a disputed claim.
