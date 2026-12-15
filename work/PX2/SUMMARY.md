# PX2: bare-metal RPM runs for core-admin#1007, core-admin-client#540, desktop-linux-common#83

All three PRs were built as RPMs (package's own spec, `rpmbuild -bb -D "dist .fc41"` in a Fedora 41 container on AWS,
`nice -n 19`, from `git archive` of the exact commit) at the PR head and at its base on `main`, installed in turn on
**perf2bm** (bare-metal Qubes OS 4.3.2, Xeon E-2386G, Xen 4.19.6, dom0 kernel 6.18.64; boot_id 2b9452b8-...).
perf3bm had no ssh alias when the lane started. **KSM off in dom0 in every run** (run=0, pages_shared=0, full_scans=0,
logged at start and end). Package swaps ran under `/root/e2e/LOCK` and are in `/root/e2e/SWAP.log`; the signed stock
packages were restored after each run, `rpm -V` clean (only the old `/var/run/qubes` mode note). The throwaway qubes
and dom0 scratch files were removed afterwards.

Published: faycalbaklouti/qubes-os-performance-review commit `dce1c012e117024ea9bd25d86a6ec8f158536aeb` (signed,
pushed onto `bd0c02d`, no rebase needed, 49 new text files, secret/IP scan clean).

| PR | RPMs (before / after) | result vs body | evidence |
|---|---|---|---|
| core-admin#1007 | qubes-core-dom0-4.4.1-1.px2base1007 (main e27c86b6) / -px2pr1007 (5ba01b24) | holds, better than claimed: root volume scan CPU 7.97 -> 4.48 s, empty 20 GiB 7.45 -> 2.30 s, random 0.86 / 0.89 s, worst case 0.516 / 0.526 s (7/21 interleaved runs); tar stream identical (`5fb7a542...`), qvm-backup and --verify-only rc 0 with both | [README](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/dce1c012e117024ea9bd25d86a6ec8f158536aeb/impl/maintenance/evidence/bare-metal-rpm-tarwriter/README.md) |
| core-admin-client#540 | python3-qubesadmin + qubes-core-admin-client 4.4.3-1.px2base540 (9bd168a0) / -px2pr540 (acd747bd), with qubes-core-dom0 main 4.4.1 in both arms (declared Conflicts), `--nodeps` only for qrexec >= 4.4.2 | extract_rpm holds (135.4 -> 10.8 s CPU); **import_root_img claim of 38.5-45.3 s does not hold in dom0**: 217.9 -> 94.5 s (saving ~123 s, about the same in seconds, but 2.3x not 4x; inner `tar xSOf -` costs ~75 s, much of it sys time). Real install: 246.3 -> 112.7 s wall, rpm2archive+tar CPU 322 -> 98 s; template started (PostInstall + qvm-run) with both; root volume identical (`eca46ee9...`) with --skip-start | [README](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/dce1c012e117024ea9bd25d86a6ec8f158536aeb/impl/maintenance/evidence/bare-metal-rpm-qvm-template/README.md) |
| desktop-linux-common#83 | qubes-desktop-linux-common + qubes-menus 4.4.0-1.px2base83 (992d022c) / -px2pr83 (9428ee94) | holds: unnamed disposable 2 updates + 1 removal -> 1 removal (8/8 runs); named disposable 2+1 both. Body claims no timing; new number: qvm-run --dispvm cycle 9.41 -> 9.16 s median (about 0.25 s, dom0 as GUI qube) | [README](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/dce1c012e117024ea9bd25d86a6ec8f158536aeb/impl/vm-startup/evidence/bare-metal-rpm-appmenus/README.md) |

Planned bodies (not posted): `planned-body/qubes-core-admin-1007.md`, `planned-body/qubes-core-admin-client-540.md`,
`planned-body/qubes-desktop-linux-common-83.md`. They replace the nested-lab "tested on" paragraphs from PX1's planned
bodies with the bare-metal RPM run, show old and new numbers side by side, and state the #540 import claim plainly.
They need the clarity judge; PR titles were not touched (new `[perf:...]` suffix rule is for the judge/orchestrator).

Caveats:
- #1007: the root-volume image is the machine's updated fedora-44-xfce template (6.08 GB data), not the pristine 5.0 GB
  image of the body. A full `qvm-backup-restore` was attempted but the script passed `-y` (not an option, rc 2), so no
  full restore ran; `--verify-only` (the check the body states) passed in both arms.
- #540: one real install per arm per mode (timing single-run); the 5-run spread is from the harness (real functions from
  the RPM payloads, fake volume hashing the stream). Installs ran as root, so `qvm-appmenus --set-default-whitelist`
  failed with PermissionError in both arms (test artefact). The core-dom0 used was main's, not 4.3.53.
- #83: on main, the named disposable's two concurrent updates once hit `FileExistsError` in qvm-appmenus (pre-existing
  race, not caused by the PR, seen once). Not measured with a separate GUI qube.
- Other lanes' qubes ran on perf2bm during the runs (load 1.3-4.2); benchmarks were interleaved to spread that out.
- L1-e2e-dom0 independently ran similar functional checks for #1007/#540 (release4.3 backport)/#83 on the same host.
