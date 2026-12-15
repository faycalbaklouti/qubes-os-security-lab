import json
L = "/srv/qubes-lab/runs/completion-20261212/EXP-U12-ver"
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items"
P1 = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd09e801f9a4bca6ba639a3c441d1afec12084c0/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md"
P2 = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f1e5ad2076bcc2d272ac70b395d67f5c577fb55/proofs/QubesOS__qubes-app-linux-pdf-converter__output-symlink/README.md"
items = [
    {"id": "EXP-U12-ver-qubes-open-desktop", "lane": "EXP-U12-ver", "kind": "new-pr",
     "target": "QubesOS/qubes-core-agent-linux (base main 573c5c057134)",
     "planned": [L + "/pr01-body.md", L + "/pr01-meta.md", L + "/fix01-main.patch", L + "/SUMMARY.md"],
     "proof": P1, "not_before": "",
     "notes": "Title: qubes-open: refuse to open desktop entries [bug:mid] (priority judge: sec:mid is defensible, see pr01-meta.md). "
              "One commit from fix01-main.patch, sign with C639016166787AC6. Live-tested in the nested lab with real cross-qube "
              "qvm-open-in-vm on fedora-44-xfce (built RPM) and debian-13-xfce (script overlaid); untested scope is in the body. "
              "Replaces the Python denylist patch from EXP-U12. No open PR touches qubes-rpc/qubes-open (#684 adds qubes-open-files). "
              "After posting, process EXP-U12-ver-11364-correction."},
    {"id": "EXP-U12-ver-11364-correction", "lane": "EXP-U12-ver", "kind": "issue-edit",
     "target": "QubesOS/qubes-issues#11364",
     "planned": [L + "/issue11364-edit.md"], "proof": P1, "not_before": "",
     "notes": "Only after EXP-U12-ver-qubes-open-desktop is posted (needs its PR number). One-sentence correction appended "
              "in the issue body; re-check that nobody quoted that sentence since 12 Dec."},
    {"id": "EXP-U12-ver-pdf-output-symlink", "lane": "EXP-U12-ver", "kind": "new-pr",
     "target": "QubesOS/qubes-app-linux-pdf-converter (base main 7ea66b6b668d)",
     "planned": [L + "/pr02-body.md", L + "/pr02-meta.md", L + "/fix02-main.patch"],
     "proof": P2, "not_before": "",
     "notes": "Title: client: don't write the output through a symlink [bug:low]. One commit (fix + unit test) from "
              "fix02-main.patch, sign. Our PR #67 in the same repo is still unreviewed; it applies cleanly on top of this one. "
              "Consider holding until #67 gets a maintainer reaction (fewer PRs at once); judge decides."},
]
for it in items:
    p = f"{Q}/{it['id']}.json"
    with open(p, "w") as f:
        json.dump(it, f, indent=1)
    print(p)
