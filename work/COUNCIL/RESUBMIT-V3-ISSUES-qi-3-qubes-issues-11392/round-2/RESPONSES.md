# Responses: RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392, round 2 (plan)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra. Result: clean, 0 blocking, 6 non-blocking.

1. Title misstates what is installed and names the file first. | Accepted in part. "installs unsigned commits" becomes "installs code from an unsigned commit". Rejected in part: the critic's `qvm-create-windows-qube installs code ...` names the program being installed as the installer, which is wrong (the program installs nothing; `install.sh` does). D3.3 puts the command the user runs first, and that command is `install.sh`. New title: `install.sh of qvm-create-windows-qube installs code from an unsigned commit into dom0 after "Good signature" [sec:mid]`. It goes into the round-3 prose round with the body.
2. Keep installing apart from running. | Accepted, no change needed: the body claims only that the code gets into dom0 and that `install.sh` copies the changed script to `/usr/bin` (what the proof shows); it makes no claim that the program ran.
3. Expected and the limitation leave the source of trust unclear. | Accepted. Expected now reads "The installer checks the signature of `HEAD`, the commit it installs from, and copies nothing to dom0 when that commit is unsigned." Additional information now says that `install.sh` reads `maintainers.asc` from the same clone, so an attacker who controls the repository can add their own key and sign `HEAD`, and that the user still has to check the printed key out of band, as the installer asks (PR QubesOS/qvm-create-windows-qube#102, paragraph 4).
4. Evidence: use the bare-metal run in one fold, not the old mocked traces. | Accepted, already so: the single fold quotes the dom0 run and the full log is on the proof page. The local mirror is on the proof page ("Not covered there" in FACTS.md); the steps already show the clone being served from a local copy.
5. Scope: leave interrupted-install cleanup out. | Accepted, already so: no heading mentions it.
6. In-place edit, no edit history, one-sentence disclosure, model list on the proof page. | Accepted, already so. No comment on the issue quotes the body.

Choice: option 1 (restore the caveat, then one prose round on the exact title and body), as the critic also chose.
