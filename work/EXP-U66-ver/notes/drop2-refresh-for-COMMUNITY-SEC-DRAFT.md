# Drop 2 refresh for the qubes-bsd-guests base-errata report (internal note for the writer and the judge)

The report in `COMMUNITY-SEC-DRAFT/work/qubes-bsd-guests/` (`advisory.md`, `contact-request.md`, `POSTING.md`) was
written for `openbsd-drop1` (`2394eb61`, package 8.0.1-1). The project published `openbsd-drop2` (`7824c4da`, package
`qubes-template-openbsd-8-8.0.2-1.noarch.rpm`, sha256 `c72c80da...fde8`) on 15 Dec 2026 at 01:46 UTC. The finding holds
unchanged for drop 2. Nothing was posted for either drop: the repository has 0 issues, 0 PRs, 0 advisories, and private
vulnerability reporting still answers `{"enabled": false}` (checked 15 Dec 2026 about 05:20 UTC, `logs/G1-github-forum-state.log`).

No new queue item was made for this: it is the same finding, and the existing texts must be refreshed, not duplicated.

## What is the same in drop 2 (verified here)

| Fact in the drop 1 text | Drop 2 | Evidence |
|---|---|---|
| `/var/syspatch` empty, `syspatch -l` lists nothing | same | `logs/S1-static-drop2.log` (image), `logs/raw/L2-template-checks.log` (running template) |
| libc `unpack_dname` compares with `0x402`; OpenBSD's signed syspatch 015 has `0x100` | same file: libc sha256 `71b42e89...` is byte-identical to drop 1 | `logs/S1-static-drop2.log` (own download of syspatch 015, signify-verified with the image's `openbsd-80-syspatch.pub`) |
| libz `2e31a936...`, libXpm `3a790418...` as built (unpatched) | byte-identical | `logs/S1-static-drop2.log` |
| `qubes-img-rgba` `ec53fe3e...`, `qgui-xwin` `464e2b03...` | byte-identical | `logs/S1-static-drop2.log`, this note |
| `qubes-set-monitor-layout` carries the `0x402` resolver bound | rebuilt (`644381f7...`, was `ff659b9c...`) but still `0x402` | `logs/S1-static-drop2.log` |
| README row "8.0, errata up to 035" | still there, `README.md:23` at `7824c4da` | `logs/S1-static-drop2.log` |
| update check gated on `/qubes-service/qubes-update-check = 1` | same code (comment-only change), `qubes_update_check:12-14` at `7824c4da` | `logs/S1-static-drop2.log`, live `logs/raw/L2-template-checks.log` |
| OpenBSD 8.0 errata: 35, 015 is "SECURITY FIX ... buffer overflow in the libc stub DNS resolver" | unchanged since drop 1 (latest 035, 10 Dec) | `logs/S1-static-drop2.log` (errata page and signed SHA256.sig fetched 15 Dec) |

## What changed and must change in the texts

- Title and "Affected:" line: name both releases, `openbsd-drop1` (8.0.1-1) and `openbsd-drop2` (8.0.2-1, commit `7824c4d`),
  and refresh the permalinks to `7824c4da4eaa4ec72137f46003bce1b0fcde88e0`. Drop 2 lines: `README.md#L3` and `#L23`
  (unchanged numbers), `docs/TESTER-GUIDE.md#L63` (errata through `syspatch`), `#L58` (test step 9 now runs `pkg_add -u`
  from a login shell, still not `syspatch`), `#L85` (the "X ... only updated with a new template package" line),
  `openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14`.
- Drop 2 adds the updates proxy to login shells in the template (`/etc/profile`), so `su -l` then `syspatch` works by hand
  as well as through the template's updater. The live check here ran `syspatch -c` that way (`logs/raw/L2-template-checks.log`).
- The drop 1 text says `syspatch` "offers all 35 patches, the kernel ones too". In drop 2, `syspatch -c` offers 17: all nine
  userland errata (002, 005, 006, 007, 010, 011, 013, 015, 020) plus 001, 003 and 030-035. `syspatch` skips a patch when
  none of its files exist (`/usr/sbin/syspatch` `ls_missing`, lines 185-199 in the image), and the drop 2 image has no
  `/bsd` or `/bsd.mp`. The table row "Patches that `syspatch -c` still offers: 35" must become 17 for drop 2.
- The updater run (35 patches installed) was done on drop 1 only. The base files and the updater's code (comment-only
  changes in `qubes.InstallUpdatesGUI`, `qubes-update-run`, `qubes-update-env`, `upgrades-status-notify`) are the same in
  drop 2, but the count it installs on drop 2 would be the 17 above, not 35. Not run here.
- `contact-request.md` names "qubes-template-openbsd-8 8.0.1-1 (release openbsd-drop1)": the current release is 8.0.2-1.
- Drop 2's `docs/TESTER-GUIDE.md` now has a "Security review findings" section (two kernel and net-qube items the project
  fixed); neither is this finding, and the errata gap is not in its Known issues.

## Kind and priority

`sec:mid` as proposed by the cross-family review of drop 1 stays right for drop 2: the attacker is whoever answers the
qube's DNS queries (its net qube or the network behind it), the boundary is net qube to OpenBSD qube, the precondition is
the default template as shipped (every qube made from it until `syspatch` runs, with no update notice from dom0), and what
is shown is the presence of OpenBSD's own published security fixes' unpatched code, not an exploit. The tester-only status
(README line 3) argues for `sec:low` if the judge weighs it more; the README's "errata up to 035" row, which tells testers
the opposite, argues for keeping `mid`.
