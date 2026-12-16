# Round 1 (plan) responses, author Claude Opus 5.5

## BLOCKING

1. Testing summary and traces in one fold. Accepted; PLAN.md now spells it out: the visible text is what and why
   only; then the bold `<details><summary><strong>Testing and verification</strong></summary>` fold (where it ran,
   results before and after, regression check, what was not covered, proof link); then plain folds that quote only
   the command and the decisive output lines per run (user's 15 Dec choice "Decisive lines only"); the full logs stay
   on the proof page.
2. How correctness of the copied data is established. Accepted; this is what the scripts already do, now named in
   PLAN.md: for each case the dom0 clipboard file is compared with `cmp` against the same text pattern generated in
   the qube, with its size and sha256 and the count of NUL bytes, and `pgrep` shows whether the compositor survived.
   Each of the two shim cases runs on base, fix and the fix reverted; the two normal-writer sizes run on all three too.
3. Package builds and screenshots.
   - Screenshots: accepted. The scripts take full-screen captures of dom0's display before and after each copy;
     the 32,756-byte case shows the qube's window gone on base and revert and present with the fix.
   - RPM and DEB builds: rejected as not possible in the shipped form, with evidence. Qubes publishes no
     `qubes-gui-agent-wayland` package for R4.3 (the `r4.3/current` and `current-testing` VM repositories for fc41
     to fc44 list none; the same listing shows `qubes-gui-agent-4.3.21-1.fc44`), and the spec needs
     `pkgconfig(wlroots) >= 0.16.0, < 0.17.0`, which Fedora 44 does not ship. The binary is built from the same
     meson project the spec's `%meson` steps run, with the repository's own bundled wlroots 0.16 subproject
     (`wlroots-subproject`), in a Fedora 44 container with the Qubes VM repository's `qubes-db-devel` and
     `qubes-gui-common-devel`, and run in a Fedora 44 qube in place of the X11 agent. The proof README says so.
   - Build note recorded: the base already fails the project's `werror=true` with GCC 16 (`-Wcalloc-transposed-args`
     in `qubes_allocator.c` and `qubes_backend.c`), so the arms build with `-Dwerror=false` and the check is zero
     compiler warnings from `cbits/qubes_clipboard.c` in each arm.

## NON-BLOCKING

1. Place the assignment right after the pointer assertion. Accepted; that is where it is (final.diff).
2. Comment wording. Kept mine (`wl_array_add() counts the new space as data; only read() fills it`): it names the
   libwayland behaviour that makes the line look like an undo, which is the reason the comment exists; it fits the
   80 columns at tab width 3.
3. Reject B and C. Agreed; includes left out (the base builds with `errno` and `memcpy` in this file); the two side
   fixes go to a tracker note.
4. Preference claim without a link. Accepted: PLAN.md now cites the commits by hash (f1d8c10, a7eac6b) and marks
   option A as the lane's recommendation from the repository's history under C1.3; tabs follow the file.
5. One fix commit, revert kept out of the history. Agreed; the revert arm is a local branch only.
6. Commit subject and trailer. Agreed; the body already gives the reason ("wl_array_add() grows the array and also
   adds the new space to its size. If read() then fails with EAGAIN ..."), and `Fixes QubesOS/qubes-issues#11388`
   is the last line.
7. Opening sentence. Accepted for FACTS.md: the symptom comes first ("Copying from a Wayland app with
   Ctrl+Shift+C can add bytes the app never wrote to the Qubes clipboard, or close the qube's windows").
8. "compositor memory". Accepted: the text says "bytes the app never wrote" (uninitialized buffer space of the
   compositor), and the old-head date line stays out of the description; the new proof names the tested revisions.
9. "No boundary is crossed". Accepted wording for the kind record: "The copy sends data from the source qube to
   dom0 as the user asked; no other recipient and no isolation break was shown." `[bug:low]` kept.
10. Drafting constraints. The 3-5 sentence fold comes from the 15 Dec rule set for this rework, so it stays as a
    limit; issue line below the folds and the disclosure last: agreed.

## Choice

Code A, text T1 as revised (recorded at the end of PLAN.md).
