# DECISION: QubesOS/qubes-app-linux-img-converter#27

Decision: rewrite. The PR becomes one commit with one changed line (`mv -f` -> `mv -fT` in `qvm-convert-img.gnome`), a new title, a new body and a new end-to-end proof.

- PR read at head 12fb79770c20ae341b56a889ef18de27b357ea0f (snapshot 2026-12-16T05:11:57Z): open, no reviews, no comments, base main a2a93245a43c, which is still upstream main. No other open PR touches these files (#23, #26, #28 are others').
- Why rewrite: RESUBMIT-ATTRIB/attribution.json attributes the patch of the earlier lane EXP-U13-ver to Claude Opus 5.5 (0.514) and Gemini 4 Neon (0.486). So the changed line was written again here by Claude Opus 5.5, in a fresh branch from main. No code from another lane is reused.
- Why narrower: the old commit fixed two unrelated problems ("Pass "--" ... too"). Plan council round 1 blocked on that, and code skill C1.6 asks for one problem per PR. The `--` change (a file name starting with `-` is read as an option) is now the tracker note TRACKER-NOTE-dash.md and is not submitted (non-security submissions are stopped). An intermediate two-commit version (option B, commits 1c6386e and e88539b) was dropped before any review of code.
- Owner: the `mv` line in `qvm-convert-img.gnome` owns the rename. Both callers (the Nautilus extension and `qvm-actions.sh` for Thunar) go through it. Duplication: `mv` of the image: 1 place on base, 1 on head.
- Size: `git diff --shortstat main`: before (old head) 2 files, 3+/3-; after 1 file, 1+/1-.
- Tests: the repository has no tests (guide: they live in qubes-linux-utils and don't cover these scripts), so there is no test commit. The commit passes `sh -n`, shellcheck has the same single note as main, `make install-vm` works, and the RPM builds (commit-checks.txt).
- Proof: a new three-arm live run on perf3bm (bare-metal Qubes OS 4.3.2, KSM off). The stock 1.2.19 package, an RPM built from this branch and an RPM built from main each ran the file-manager action with a directory symlink, a real directory and normal use. The proof is in proof-for-publish/QubesOS__qubes-app-linux-img-converter__mv-no-target-dir-v3. The 12 Dec proof installed a hand-copied script holding both changes, so it no longer matches this tree.
- Kind stays bug:low: the attack stays inside one qube, and it needs the user to unpack a crafted archive and then run the action.
- Not done: no change to `qvm-convert-img-gnome` (without the dot), which is not installed by the Makefile or the packaging.
