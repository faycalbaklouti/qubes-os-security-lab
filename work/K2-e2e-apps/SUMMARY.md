# K2: end-to-end runs for three L1c kits (nothing posted)

All three kits were run end to end on the bare-metal Qubes OS 4.3.2 host (Xen 4.19.6, stock `qubes-core-dom0-4.3.53`), with RPMs built from upstream main and from main plus the patch using each repo's own spec (Fedora 44 container on AWS), installed offline in a throwaway clone of `fedora-44-xfce`. All throwaway qubes, the template clone and the dom0 policy file were removed afterwards; dom0 packages, `fedora-44-xfce`, `default-dvm` and global prefs were not changed.

| Kit | Status | Live before / after | Form |
|---|---|---|---|
| pdf-converter-archive-exdev | READY | `/tmp/doc.pdf`: main 0/1 + `[Errno 18] Invalid cross-device link`, original left in /tmp; fix 1/1, archived. Also mounted ext4 image, `--archive`, multi-file. Regression (home, `--in-place`, same name in archive) unchanged. Unit 96 pass, new test fails on main. | issue + one-line PR, `[low priority]` |
| pdf-converter-pages-metadata | READY | PDF titled `Summary (Pages: 1-4)`: main `invalid literal for int()` 0/1; fix 1/1 (1 page). Plain, 3-page (3 pages out), `--password` unchanged. Fix ran in the disposable (template clone shared by client and disposable template). | issue only, `[low priority]`, title field only, rare-trigger sentence |
| split-ssh-agent-filter | READY (comment on qubes-issues#1962) | Stock: client A adds own key, loads a PKCS#11 module in the vault (token key visible to B), `-D` and `-x` break B's real `ssh` login. Filter: all four refused, B logs in (ed25519, RSA, destination-constrained key), constrained key still refused for another host. Caveat: 20 parallel logins drop a few more connections with the filter (10-14/20 vs 13-20/20). | one comment, no issue, no PR |

Changes made to the kit texts and patches:
- Archive: reproducer is `/tmp`; "USB drive" and the file-manager action removed; live table in the PR; commit message says "/tmp or another mounted drive" and has `Fixes QubesOS/qubes-issues#ISSUE`.
- Pages: PR dropped; title only; live output pasted; one sentence on rarity; one-line fix named in Additional information. Patch kept as reference.
- Split-ssh: issue replaced by a short comment; both previously unproven claims (client adds own keys; PKCS#11 module load) are now demonstrated live; `Co-authored-by` trailers removed from the three patches (code unchanged, author faycalbaklouti noreply). Patch 2's claim (constrained keys need session-bind) demonstrated live (AB1).

Side findings (not judged, not sent; `proof/side-findings/README.md`):
1. split-ssh on Fedora: SELinux denies `start-agent` reading `.ssh-add-option`, so keys configured with `-c`/`-h`/`-t` are loaded without those options at service start (live: `-c` key signed with no confirmation). Looks like a real bug worth a judge pass.
2. pdf-converter `--password` needs `qpdf` in the client but the package doesn't require it (live on main: `No such file or directory: 'qpdf'`).

Not tested: file-manager action, real USB drive, Debian and minimal templates, split-ssh's dom0 integration tests, LibreOffice path.

Paths (AWS): `/srv/qubes-lab/runs/completion-20261212/K2-e2e-apps/`
- `proof/<kit>/` README.md, texts, patch/, logs/, scripts/
- `proof/side-findings/`
- `status.json`, `SUMMARY.md`; raw dom0 copies in `perf2bm-raw/`; RPMs in `rpms/`; dom0 logs also in perf2bm `/root/e2e/K2/`.
