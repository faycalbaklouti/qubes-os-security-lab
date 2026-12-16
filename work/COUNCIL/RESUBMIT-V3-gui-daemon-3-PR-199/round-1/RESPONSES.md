# Responses, RESUBMIT-V3-gui-daemon-3-PR-199 round 1 (plan), author Claude Opus 5.5

Critic: GPT 6.3 Astra (choice B, agreed).

## BLOCKING

1. Separate trace folds below the testing spoiler. Partly accepted. The standard of 15 Dec for this rework (lane brief; the user's "Decisive lines only") puts everything in one `Testing and verification` fold: three to five sentences and at most the decisive verbatim lines, with the full logs on the proof page. So there are no extra plain folds. The fold carries the command shape and the decisive lines for `main` and for the change (the shmoverride line and whether `qubes-guid` stayed up). The revert arm, the controls and the build results stay as one sentence each, or on the proof page.
2. Screenshots in the PR itself. Accepted. The fold embeds the full-screen pair, `main` (the nested X server stays black) and the change (the qube's xterm shown). I checked both by eye. Links: `https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__199-revision/screens/...` (the publisher fills in TRACKER_SHA).
3. The old harness can't show a pass for B. Accepted. I ran it again in this lane against each exact tree (build/stubtest.log). On `main`: privcmd PASS, no-privcmd FAIL (`shm_args != NULL`), locked FAIL. On this commit: privcmd PASS, no-privcmd PASS, locked FAIL (`xc_close_calls == 1`). The locked case tests the cleanup-path flip that this revision leaves out. The proof README reports this as it is, and the body doesn't mention the harness.
4. Hardware-run provenance. Accepted, and established. The run of 15 Dec 13:50Z (logs/t199w.log) installed `qubes-gui-daemon-4.4.0-1.w2b199`, with `shmoverride.so` sha256 `a50d3d842b890c83` mapped by the X server (same inode as the installed file). That RPM is still on the host. It was built at 13:29:51Z, after commit `681f5f3a` (tree `6b6f4e38`, 13:27:34Z), the last build in BUILT.txt. Its `shmoverride.so` has `.text` `8e9f181c7f74c0df`, `.rodata` `9b23f581d12f5e42`, `.data` `12a3ae445661ce5d`. An RPM of this commit, built here from the spec (rpmbuild, gcc 14.3.1-4.fc41), gives exactly the same three sections; `main`'s RPM gives `adc0cdd1fd8961bc` and `8630f3dc3104b9a1`. So the hardware run executed this commit's code. The README says so in those terms ("the tested build and this commit's build have identical code sections"), so it isn't presented as a run of this commit's RPM file.
5. Root-only privcmd isn't an established configuration. Accepted for the wording. The text describes the change as a prerequisite for the restriction proposed in QubesOS/qubes-issues#9717 and says a default install isn't affected (privcmd is `root:qubes 0660` today). It doesn't claim the restriction has shipped. I keep the PR rather than holding it back. It is already submitted, it answers an open issue a user filed, and the user decided on 16 Dec to bring submitted PRs to the standard.

## NON-BLOCKING

- Keep the guard in `mmap_mfns()`, the braces and `perror()`: kept as they are.
- The code comment's two clauses (S6): accepted. The comment becomes `/* Grant mappings use gntdev and do not need privcmd. */`. The shape round reviews the tree with that line.
- The cleanup correction stays separate: yes, TRACKER-NOTES.md note 1.
- The microphone tests don't exercise the change: true. They are listed as the repository's own suite, run on both trees, and the proof leads with the live checks. The privcmd-accessible control showed the window. It did not map an MFN, because the agent sends grant references; the README says so.
- "Interface qube", symptom-first opening: accepted for the text plan.
- Title and `[bug:low]`, `Related to`: kept.
- No internal shorthand ("three-arm", "privcmd-accessible check") in the text: accepted.
