1. The Arch Linux template on Qubes R4.3 can no longer install updates because Arch upgraded Xorg beyond the ABI versions supported by qubes-vm-gui. The report proposes backporting an existing PR and rebuilding the package, with a temporary workaround for users.

2. Anyone updating the affected Arch Linux template gets a dependency error from both pacman and the Qubes updater. The entire upgrade stops, including unrelated updates. Existing applications still work, but forcing the new Xorg version leaves the qube without a GUI.

3. The proposed backport of qubes-gui-agent-linux#282 generates exact ABI dependencies from the Xorg development package at build time. Rebuilding qubes-vm-gui against Xorg 26.1 produces compatible modules and matching package dependencies.

4. Relaxing the dependency limits alone would leave users with incompatible modules. The existing PR derives the requirements from the server used to build them, applies cleanly to `release4.3`, and passed the reported upgrade and GUI tests.

5. I’d check whether publishing the rebuilt package allows a clean upgrade from both a freshly installed template and a previously updated one. I’d also ask what will trigger future rebuilds when Arch changes the ABI again. The proof link still says `PROOF_URL`.

6. I would have skimmed these sentences:

   - “On `release4.3`, qubes-vm-gui accepts only video driver ABI up to 25.2, input ABI up to 24.4 and extension ABI 10.0 ([archlinux/PKGBUILD.in](https://github.com/QubesOS/qubes-gui-agent-linux/blob/a7528d157abea4fef71dacf64bb1981e24ef1a1d/archlinux/PKGBUILD.in#L66-L68)).”
   - “Both server packages stay at 21.1.26-1 and xf86-input-libinput at 1.5.0-1.”
   - “Arch corrected the xorg-server provides mentioned in the PR in 26.1.0-2, so the generated versions match what pacman sees.”
   - “Built against xorg-server-devel 26.1.0-4, the package requires exactly ABI 28.0, 26.0 and 11.0.”
   - “I updated the template to Arch's 17 Dec repositories (xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1), then ran `sudo pacman -Syu` against Arch's 18 Dec and the current R4.3 repositories.”
   - “Related: #7048 is the same break with xorg-server 21.1.1 in 2021.”
   - “#6333 is about rebuilding Arch packages when key dependencies are updated.”
   - “Written with AI assistance: I hit the error on my own Arch Linux template, and Claude Opus 5.5 reproduced it on Qubes OS 4.3.2, built and tested the PR and the workaround, and wrote this report, which GPT 6.3 Astra reviewed.”

7. There’s no collapsed “Testing and verification” section. The verification summary is already visible. I’d open “Decisive log lines” before approving the backport to check that Xorg actually loaded both rebuilt modules after the upgrade.
