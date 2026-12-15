# Facts for QubesOS/qubes-issues#11392 (placement: V visible, F fold, P proof or PR only, X drop)

Title kept: `install.sh of qvm-create-windows-qube checks the signature of the 2019 root commit instead of HEAD [sec:mid]` (retitled from `[bug:mid]` by SEC-KIND-XFAM on 14 Dec 21:05 UTC, verdict confirmed `[sec:mid]`; the fix PR QubesOS/qvm-create-windows-qube#102 has the same tag).
Labels: C: windows-vm, P: default, needs diagnosis, pr submitted, affects-4.3. No comments. Linked: our open PR #102.

Security grounds (posted 14 Dec as the first paragraph, written by Claude Opus 5.5 in SEC-KIND-XFAM; this rewrite keeps the same four slots):
1. V Attacker and control: whoever controls the GitHub repository the installer clones (or spoofs it) controls the commits on top of the signed history.
2. V Boundary: code goes into dom0 (`/usr/bin/qvm-create-windows-qube`) without any maintainer signing key.
3. V Precondition: only users who install the tool with `install.sh`.
4. V Shown: bare-metal Qubes OS 4.3.2 dom0, stock `install.sh` (main 3da35c5) printed "Good signature" for the 2019 root commit and installed a `qvm-create-windows-qube` with an added line from an unsigned commit; exit 0 (proof 88e9672, `install-base-tampered.log`; PR #102 fold "install.sh, tampered tip: main").
5. V Why the printed check doesn't help: the signature shown is Elliot Killick's on the 2019 root commit, whatever HEAD is. `install.sh` itself tells the user to check for that "Good signature" ("Please check for a \"Good signature\" from GPG (Verify it out-of-band if necessary)").
6. V Mechanism, one clause in words: `install.sh` verifies only the root commit (`git verify-commit $(git rev-list --max-parents=0 HEAD)`) and then copies the script from HEAD into dom0 (audited clone c8a9cb0 lines 119 and 131; the live run on main 3da35c5 shows the same behaviour; no line numbers go into the text).
7. V Steps: as run in the proof: a clone with one unsigned commit on top of the signed history, served to the resources qube by a `git config --system url.<copy>.insteadOf https://github.com/ElliotKillick/qvm-create-windows-qube` redirect in its template (stands in for a compromised or spoofed repository); `install.sh` run as root in dom0; first lines of the installed file.
8. V Actual: decisive lines from the log (the 2019 "Good signature", "Installation complete!", exit code 0, the added line in the dom0 file).
9. F The whole stock run, as in PR #102's fold, with the lab qube names and the marker tag replaced by neutral names (said in the fold).
10. P The fix's behaviour, the genuine-tip regression run, the NetVM and policy clean-up on failure or Ctrl-C, the `maintainers.asc`-from-the-clone caveat: all in PR #102 and its proof.
11. X The old mocked-`qvm-*` logs at d99ad3f and the "Tested against ... mocked qvm-* commands" sentence (superseded by the live dom0 run), the expected-behaviour caveat about web-UI merges (belongs to the PR), the second problem (clean-up) as its own Steps/Expected/Actual (one problem per issue, D3.8).

Model line: attribution.json says finding unknown, verification Claude Opus 5.5, review unknown, text Claude Opus 5.5 and Gemini 4 Neon (original body by Gemini 4 Neon). Every Gemini-written sentence is replaced in this rewrite (AGENTS.md: submitted text a Gemini model wrote gets an Opus or Fable rewrite). New body and the kept title: Claude Opus 5.5.
