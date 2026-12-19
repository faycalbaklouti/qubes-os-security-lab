1. This updates the security tracker after two upstream fixes on 19 December. The Arch Linux template builder no longer includes the pacman master secret key, and the official firewall documentation now restricts its single-port examples to one port.

2. Users of the published Arch Linux templates still have a key that anyone can copy to sign packages their template trusts. Users who copied the old firewall recipe still allow connections to every listening TCP port in the target qube.

3. It updates the advisories, workarounds, proof pages and upstream counts. It tells Arch users to rotate their keys even on new installs and tells firewall users to replace `*` with the intended port.

4. Merging the builder fix doesn't protect users until a fixed template is published. Likewise, correcting the documentation doesn't change policy rules people already copied.

5. I'd check that no fixed Arch template has since been published, that both versions of the firewall documentation contain the corrected rules, and that the status table's definition of “Fixed upstream” accounts for documentation fixes that need no release.

6. I would have skipped these sentences:
   - “On 16 December DemiMarie asked on `#712` whether it should also import a revocation for the published keys, and the audit answered the same day.”
   - “All three were open on 17 December 2026.”
   - “GitHub was checked again at 20:30 UTC and on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC.”
   - “Its first commit had the tree `6b9b9420` tested here.”
   - “A revision on 15 December replaced that commit, and the head is now `d7a88f06`.”
   - “Both pull requests were opened on 14 December and revised on 15 December.”
   - “The first versions of the two pull requests linked `QubesOS__qubes-doc__connecttcp-single-port` and `QubesOS__qubes-doc__emergency-restore-verify-first`.”

7. No “Testing and verification” section is visible. I'd follow the linked proof for the Arch template and check the published firewall examples directly.
