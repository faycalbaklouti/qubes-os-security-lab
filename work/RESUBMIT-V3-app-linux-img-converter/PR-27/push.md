# push: QubesOS/qubes-app-linux-img-converter#27

- Fork branch: faycalbaklouti/qubes-app-linux-img-converter `fix/mv-no-target-dir` (the PR head), base `main` a2a93245a43cbee90ba76a6fe933cb1c7beb18ca.
- PR head read: 12fb79770c20ae341b56a889ef18de27b357ea0f (one commit, 2 files, 3+/3-). No reviews or comments, so this is not a reply to anyone.
- New branch: one commit 7e3cb0bd82c2027346f1b98a8b2562e452bb0839, tree 8ac32095176b412a1c5896d2249a8c20e44957f5 (shape round 3: ship), 1 file, 1+/1-. The bundle `PR-27.bundle` needs `main` a2a93245 as a prerequisite.
- Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailers. The judge signs with the usual key, checks that `git rev-parse HEAD^{tree}` is still 8ac32095..., and then force-pushes.
- Scope change from the old head: the `--` before file names (in `qvm-convert-img` and in the `.gnome` script) was dropped, because it is a second, unrelated problem (plan council round 1). It now lives in the tracker note TRACKER-NOTE-dash.md. The old body's claim about `-dash.png` goes away with it.
- Title changes to title.txt (new commit subject plus `[bug:low]`). The body is body.md, with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-app-linux-img-converter__mv-no-target-dir-v3/README.md pointing to the proof-for-publish folder.
