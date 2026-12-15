# Lane SG: unman/shaker git-qrexec stdin bug (12 Dec 2026)

Status: READY (kit drafted, nothing posted). Functional bug, not a security issue. No title priority tag suggested: it breaks sys-git for every Fedora client.

Freshness/duplicates: upstream main is still `963a992539822518245dfb40533f909e33cac51e`; no issue or PR in unman/shaker mentions git-qrexec, hangs or this line (37 items checked). Our open PR #36 changes only `git/qubes.Git`.

Live end-to-end (bare-metal Qubes OS 4.3.2, Xen 4.19.6, no page sharing/KSM): sys-git built with `git.install` via qubesctl in a debian-13-xfce qube (create.sls prefs), clients via `git.install_client`.

| Fedora 44 client (bash 5.3.9) | main | patched |
|---|---|---|
| 30 clones of a 9.7 MB repo | 2 ok | 30 ok, fsck clean |
| 5 clones of a one-file repo | 1 ok | 5 ok |
| 5 pushes of 4 MB | 0 ok | 5 ok, refs on server |
| README pull flow | hung | ok |

Debian 13 client (dash): 16/16 on both. Container matrix (Fedora 42/43/44, Debian 12/13; /bin/sh, bash, bash --posix, dash; 20 runs each): every bash variant loses data on main (0-5 of 20 complete), dash 20/20; patched 20/20 everywhere.

Proof (published): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e962be50bee3cad66823695f76baa5c30553251/proofs/unman__shaker__git-qrexec-stdin/README.md (tracker commit 1e962be)

Kit: `kit/issue.md`, `kit/pr.md`, `kit/commit-msg.txt`, `kit/patch/0001-git-keep-git-qrexec-s-logging-line-off-git-s-stdin.patch` (commit c05ec5f on 963a992, unsigned, author faycalbaklouti noreply). Branch: `work/shaker` `fix/git-qrexec-stdin`.
The published proof's copy of the patch has the same diff; only the last sentence of the commit message was reworded afterwards.

Judge notes: the issue and PR overlap; for #36 the PR alone was used. If only the PR goes out, drop `Fixes #ISSUE`. Not tested: `ask` dialog (policy used allow), a qube literally named sys-git via git.create (add-remote hard-codes sys-git, so remotes were written by hand in the same format), Fedora 43/Whonix clients. Two runs were cut by qubesd restarts from other lanes; kept in `logs/supporting/`, not counted.

Cleanup: e2e-sg-git/fc/deb removed, policy file and /srv/salt/git removed on perf2bm, no suspended dm devices. Logs remain under /root/e2e/SG on perf2bm.
