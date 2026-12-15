# EXP-U13-ver-img-converter-mv-T-pr: done (JQ21-U13)

Posted: https://github.com/QubesOS/qubes-app-linux-img-converter/pull/27 `qvm-convert-img: don't move the image into a <file>-untrusted directory [bug:low]`
Signed commit 12fb79770c20ae341b56a889ef18de27b357ea0f (code-signing: success). Fork created: faycalbaklouti/qubes-app-linux-img-converter, branch fix/mv-no-target-dir on main a2a93245. We had no other open PR in this repo (#23, #26 are others', no file overlap).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c7ffea2780269c8c2610f77c2153eda5911882da/proofs/QubesOS__qubes-app-linux-img-converter__mv-no-target-dir/README.md

Priority call: [bug:low], not sec. Needs the user to extract an archive with a <file>-untrusted dir symlink and then run the convert action; result is one unsanitized file placed (overwriting a same-named file) in another dir of the same qube. No cross-qube boundary.
Maintainer-view changes: dropped the qvm-convert-img-gnome hunk (file isn't installed by Makefile/packaging and already uses [[ ]] under /bin/sh; touching it adds untested dead-file churn). Final diff 3+/3- in qvm-convert-img and qvm-convert-img.gnome; sha256 of both match the files the live run installed (gnome 63db8801..., cli fc15f683...). mv -T semantics checked: symlink -> replaced, regular file -> replaced, real directory -> "cannot overwrite directory ... with non-directory", exit 1, set -e stops, image untouched.
One fold (live trace).
