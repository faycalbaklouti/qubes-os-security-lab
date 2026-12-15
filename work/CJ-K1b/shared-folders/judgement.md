# Judgement: Rudd-O/qubes-shared-folders, "ConnectToFolder: refuse paths that go through a symlink"

Live re-check (12 Dec, GitHub API): default branch `master`, HEAD `0a2fd6075a7d` (11 Sep 2026), the same base the patch was built and tested on. One open issue (#14, .deb packages), no open PRs, nothing about symlinks. No CONTRIBUTING, AGENTS.md, PR template or DCO requirement in the repo. Status: READY.

What a maintainer needs first: that a grant for one folder leaks another folder without a prompt, the precondition, and a reproducer they can paste. The kit text already did this well, so the first half is unchanged.

Changes:
- Folds cut from 5 to 3, one per run: before (the grant mount folded into it), after (the package-hash block folded into it), and the remount plus second-client check. The separate "installed server package" and "grant" folds were too small to stand alone.
- Added a short block of verbatim output lines for the decisive row (exit 0 + `secret-outside` + 0 prompts on master, exit 126 + the new error on this PR), so the proof shows without opening a fold.
- Table said "`secret` read" but the logs print `secret-outside`, so it now says "`key.txt` read". That keeps the reproducer (`echo secret`) and the logs from looking inconsistent.
- Said which qube is the server and which is the client (`e2e-k1b-sfsrv`/`e2e-k1b-sfcli`), since those names appear in the folded logs.
- Untested scope added: the race between the check and the start of qfsd wasn't exercised (`qfsd .` closes it by construction), Debian packages weren't built, and the screenshots show other tests' windows.
- Kept the two screenshots as links, not inline. They show the real dom0 prompt was used, but the patch changes no UI. Checked: full-screen 1024x768 PNG, prompt clearly visible.

commit-msg-final.txt: the old message claimed "rename such a symlink over a parent directory between the check and the attach", which is a race that wasn't demonstrated. The live run shows a rename *before* the request. Reworded to what was shown, and the `qfsd .` line now describes the design ("a rename after the check cannot change what is served"). The patch needs regenerating with this message before pushing.

Order: the J1 verdict asks to send this before qubes-pass, because the same maintainer still has ansible-qubes #22/#23 unanswered.
