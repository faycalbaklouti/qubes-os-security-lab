# Where things are (round 9)

docs.patch adds 135 new files to the tracker at `5f068104` and changes no existing file. The seven Markdown pages come first, then the raw logs and scripts. pages.patch is lines 1-688 of docs.patch, byte for byte: the seven pages alone. CHANGES-SINCE-ROUND-8.diff shows what changed in the pages and in media-embeds.patch since round 8.

| Lines | File |
|---|---|
| 1-116 | docs/audits/exp-u34-2026-12-14.md |
| 117-190 | proofs/QubesOS__qubes-anaconda-addon__initial-setup-stops-at-first-failure/README.md |
| 191-262 | proofs/QubesOS__qubes-core-agent-linux__devel-templates-keep-r4.3-repos/README.md |
| 263-322 | proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/devel-install-2026-12-14/README.md |
| 323-380 | proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/installed-system-2026-12-14/README.md |
| 381-493 | proofs/QubesOS__r4.4-devel__install-from-weekly-iso/README.md |
| 494-688 | proofs/QubesOS__r4.4-devel__open-pr-regression-set/README.md |

The raw logs and scripts (128 files) start at line 689 of docs.patch. The same files are in the checkout `/srv/lanes/FINDINGS-EXP-U34/tracker` with docs.patch applied, at the paths the pages link (relative to each page's folder). They are command output with the substitutions each page names, so the line numbers in a link (`#L37-L42`) are the line numbers of the file.

media-embeds.patch is a second, later step: it adds the four screen captures (delivered as files, because a patch cannot carry Git LFS objects) and the lines that embed them.
