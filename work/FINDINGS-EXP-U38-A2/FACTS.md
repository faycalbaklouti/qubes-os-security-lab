# Facts behind the EXP-U38 tracker pages, with their sources

The pages are public pages of our own audit tracker (faycalbaklouti/qubes-os-security-lab), not texts for a Qubes repository. Tracker clone: /srv/lanes/FINDINGS-EXP-U38-A2/tracker (P below = proofs/QubesOS__dom0__fedora41-third-party-fix-gaps, G = proofs/QubesOS__dom0__pango-markup-stack-overflow, F = proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings, the already published proof of the fix).

| Claim | Source |
|---|---|
| Fedora 41 archived updates repository last changed 2025-12-15 01:37:45 UTC; Qubes rebuilds 24 Fedora packages, none Qt, Pango or FreeType | P/inventory/repo-metadata-revisions.json (revision 1765762665), P/inventory/fedora41-eol-and-qubes-rebuilds.md |
| Qubes docs: dom0 may keep an EOL base because domUs reach only Xen, device backends and Qubes tools | https://doc.qubes-os.org/en/latest/user/downloading-installing-upgrading/supported-releases.html#note-on-dom0-and-eol |
| Bare metal 1: Qubes 4.3.2, kernel 6.18.66-2, Xen 4.19.6, ksm_run=0, 1372 rpms; VM: kernel 6.18.66-2, dom0 ksm 0, KSM on at L0, 1369 rpms; 1346 same | P/inventory/facts-*.txt, P/inventory/host-differences.md |
| Bare metal 2: kernel 6.18.64-1, ksm_run=0; whole Template Manager: stock svg/pdf alive, cve6210 crashed_rc=139; draft fix alive; stock again rpm -V 0 lines, crashed_rc=139 | P/evidence/verification/bare-metal-3arm-qvm-template-gui.log |
| VM: label 211x187 -> 260x251 (SVG), 212x187 -> 281x246 (PDF); 16 image format names; Qt test SVG: child exit -11; global updatevm unchanged sys-firewall; test qube removed | P/evidence/live/live-transport.log, P/evidence/live/live-upstream-input.log |
| Container: 10728 and 6210 inputs exit 139; 10729 exit 0 without valgrind, valgrind exit 99, invalid write of size 8 into a freed 800-byte block, 1550 errors from 50 contexts; message box 1984, text view 496; benign 0 | P/evidence/container/run-tests.log, P/evidence/verification/vg-*.log |
| Classes a 61, b 21, c* 34, c 736, qubes 38, covered 3 (893 source packages) | P/classification/classification.md, P/inventory/source-packages.tsv |
| 1799 CVE rows: fixed 1185, not affected 92, n/a 458, unreachable 27, unclear/not shown/no description 16, DoS/opt-in/no effect 4, reachable untested 13, tested 4 | P/cve/cve-table.tsv (verdict column, after the correction) |
| X server 21 unreachable rows; GLib 25 and OpenSSL 82 unfixed rows | P/cve/cve-table.tsv |
| OpenSSL correction: firmware path runs openssl cms -verify; CVE-2026-22796 is in PKCS7_digest_from_attributes(); for CVE-2026-45447 "Applications using the CMS APIs for this processing are not affected" | P/evidence/verification/openssl-cms-check-bare-metal-dom0.log, https://openssl-library.org/news/secadv/20260127.txt, https://openssl-library.org/news/secadv/20260609.txt |
| Pango commits: 8aa2f8e9 changes pango/pango-item.c (CVE-2026-147323), 25f693e3 changes pango/break.c (CVE-2026-147322) | P/evidence/upstream-sources/pango-8aa2f8e9.diff, pango-25f693e3.diff |
| Pango: zenity rc=134 without --no-markup, rc=124 with it (bare metal 2); container: stack smashing detected, exit 134; test 901 returned normally, valgrind 0 errors | G/verification/*.log, G/container/out/*.log |
| Seven places and their results with the official and patched package (magenta pixel counts), fix tested live in a VM, main package not installed live | F/README.md |
| Code lines at qubes-manager v4.3.25-1 (commit 15f8d8e1, head of release4.3); main 55a87fe7 still appends the description unescaped (upstream clone fetched 16 Dec 02:55 UTC) | upstream clone on the lab host |
| qubes-manager#488 opened 15 Dec, closed by the maintainer 16:12:45 UTC the same day, unmerged, with "I am not reading this dissertation, rewrite this in normal, readable, concise manner" | tracker docs/submissions.md (closed, not merged), lab-host REPLY-MARMARTA-488/FACTS.md |
| Verification corrected the first run: OpenSSL note refuted, Pango commits swapped back, scope widened to backup and restore, bare-metal whole-window run, Pango live with zenity | verifier SUMMARY on the lab host, checked against the logs above |

Models: first run Claude Opus 5.5 (transcript: 615 assistant turns; a first attempt 452 Opus 5.5 and 40 Gemini 4 Neon turns); verification Gemini 4 Neon (230) and Gemini 4 Carbon (145); the pages by Claude Opus 5.5 (this lane, after Claude Fable 5.1 declined).

What the pages deliberately leave out: exploit steps, the content of the test inputs, internal lane and host names, the verifier's eight bare-metal screenshots (binary files, not in this patch).
