1. This is an index of 133 patch files from an audit of 124 Qubes OS, Whonix and Kicksecure repositories. It groups the fixes by component, links to the findings and records which fixes upstream has accepted, declined or hasn't received.

2. Qubes R4.3 users can get stuck shutting down qubes when Xen runs out of domain IDs. Users who enable YubiKey login can log in without the key if its secret file is empty or malformed. Other examples include PCI options taking effect despite being disabled and qube popups appearing above the lock screen.

3. The README documents the fixes, their upstream status, the order in which to apply them and exceptions for specific repository versions. It doesn't introduce a new code change.

4. Grouping patches by component lets me find the relevant files and advisory without reading the whole audit. The patch order matters because the patches were tested on top of earlier fixes. Why none qualifies for a Qubes security bulletin is not stated here.

5. I'd check whether the claim that every file was compiled with `-Werror` applies to the Python and shell patches too. I'd also ask how the 233 patches recorded on 4 December relate to the 102 earlier patches and 133 files here. Can the QubesDB exception and other instructions that affect patch order move out of the refresh history and into the patch-order section?

6. I would have skipped these sentences:

   - “It applies there in two commits.”
   - “In `s2-qemu-stubdom/` the descriptions in `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` and `02-qubes-vmm-xen-stubdom-linux-s2.patch` were corrected (commit messages, and in `02` also one comment in `rootfs/init`; no code change).”
   - “In `s4-dom0-wm-gui/` the author line of `qubes-desktop-linux-manager-main.patch` was corrected.”
   - “On **7 December 2026**, three files in `s5-admin-salt-ansible-aem/` were replaced.”
   - “In `qubes-core-admin-s5b-main.patch`, commit 3/7 only wrapped one 82-character line for upstream's `black -l80` job in the lint-cleaned `qubes-core-admin` `main` stack on `da440b65e2`.”
   - “`SHA256SUMS.txt` is updated.”
   - “Both `main` files and their `release4.3` twins (`qubes-manager-r43.patch` here and in `../frontiers/`) were re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, with the trees `c60c200445db` and `5e43de682497` unchanged.”
   - “`SHA256SUMS.txt` is updated in all three folders.”

7. There is no “Testing and verification” section in the rendered page. I'd open “Review records” to see which checks ran on each patch and whether the results support the opening claim.
