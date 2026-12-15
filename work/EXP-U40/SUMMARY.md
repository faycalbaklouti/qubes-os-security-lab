# EXP-U40: Debian, minimal and GNOME templates compared with fedora-44-xfce, plus Flatpak and GNOME Software

Lane EXP-U40, 14 Dec 2026. Nothing was posted, pushed or mailed. No security finding; four non-security tracker notes. Nothing is queued for the judge (non-security submissions are stopped, and no reply is owed).

## Result in short

Debian 13 behaves like Fedora 44 wherever an earlier finding depended on the template, and the same fixes work on it. On bare metal (`perf2bm`), with a Debian 13 template carrying the current R4.3 Qubes packages:

- EXP-U12-01 (`qubes.OpenInVM` runs `.desktop` launchers) reproduces on Debian 13 Xfce, and PR #715 blocks it there as on Fedora.
- The EXP-U6 nft rulesets are identical, and EXP-U6-01 (two IPv6 hardening limits never applied) holds.
- EXP-U27-02 (a firewall qube forwards everything when `qubes-firewall` fails) reproduces: 503 forbidden UDP packets and 51 TCP SYNs passed in 60 s. The `Requires=` fix stops it, and the leak returns on revert.
- EXP-U21-01 (a qrexec client never exits) reproduces on Debian and on Fedora.
- Our open core-agent-linux PRs build as Debian packages (11 of 11). #703, #705, #709, #710, #711 and #715 install and behave correctly on Debian 13; every nft file they ship parses with Debian's nft 1.1.3.

What Debian, minimal and GNOME templates do differently:

| # | Tracker note | Kind / priority (proposed) | Evidence |
|---|---|---|---|
| 01 | Copying a file from a Debian 13 qube to a Fedora (or Debian 12) qube fails for 640 Unicode 16 characters. The Debian build regenerates `libqubes-pure`'s allow-list from ICU 76 (`debian/rules` lacks `NO_REBUILD_TABLE=1`), so a Debian 13 sender thinks the names are safe, and a Fedora receiver refuses them ("Forbidden character"). Two-line patch, tested live before and after. | `[bug:low]` | bare metal, nested lab, container builds |
| 02 | The Qubes GNOME Software plugin isn't in any R4.3 repository. Its Debian package is `Architecture: all` with an x86-64 `.so`. With Debian 13's GNOME Software 48.3 its quit-on-close hook never attaches; it works with Fedora's 50.4. QubesOS/qubes-manager#460 relies on that hook. | `[bug:low]` | nested lab (e2e1-lab2), builds, repository metadata |
| 03 | `drop_unsolicited_na=1` ("drop unsolicited IPv6 neighbor advertisements by default", 2017) reaches only Debian templates: `80-qubes.conf` is installed by the Debian-only Makefile target. | `[bug:low]` | bare metal sysctls, source |
| 04 | One `.desktop` file with invalid UTF-8 stops a template's automatic menu updates. dom0's `receive.py` reads the template-initiated sync as text with no decode guard; the dom0-initiated pull skips the bad line. Found while testing the Flatpak menu path; not template-specific. | `[bug:low]` | nested lab (e2e1-lab2), three-arm A/B |

Other results worth knowing (no tracker note):

- **PR #715 and `.theme` files:** the PR refuses files whose `xdg-mime` type is exactly `application/x-desktop`. A `.theme` file is `application/x-theme`, a subtype, so it still reaches `xfce4-panel --add=launcher` on both Debian and Fedora. No code runs (same as stock). EXP-U12's own fix sketch listed `.theme`, so this is a question for the PR's owner, not a Debian difference.
- **qfile-unpacker confinement:** SELinux confines `qfile-unpacker` (`qubes_qfile_unpacker_t`) only on full Fedora templates. It runs unconfined on Debian (no AppArmor profile) and on both minimal templates. `fedora-44-minimal` ships the Qubes SELinux packages, but its template has no `selinux` feature, so SELinux is off at boot.
- **GNOME template handlers:** `debian-13` hands `.deb`/`.rpm` to GNOME Software's PackageKit installer, disk images to `gnome-disk-image-mounter`, and PDFs to LibreOffice Draw. `.desktop` files open in a text editor, not executed. `fedora-44-minimal` sends every file type to `qvm-open-in-dvm`.
- **Flatpak in templates:** Flatpak reaches remotes only when the proxy is set by hand (QubesOS/qubes-issues#6393, open). OSTree signatures are enforced in the template, and dom0's allow-lists drop hostile Flatpak menu entries. A Flatpak install doesn't trigger a menu sync. Flatpak icons reach dom0 through both sync paths, but if the icon fetch fails when an entry is first created, dom0 keeps the generic icon until the entry changes. That happened twice: right after Flatpak's first install in a template session, and right after a template boot.

## Reruns on Debian, next to the Fedora originals

| Earlier result | Fedora original | Debian 13 rerun (this lane) | Same? |
|---|---|---|---|
| EXP-U12-01: `qvm-open-in-vm --view-only report.desktop` runs its `Exec` | ran (bare metal, `fedora-44-xfce`) | ran (marker `uid=1000(user)`); `.DESKTOP`, `.kdelnk`, `.theme` go to `xfce4-panel --add=launcher` without running | yes |
| EXP-U12-01 fix (PR #715 `qubes-open`) | refuses (zenity "Unable to handle mimetype") | refuses `.desktop`, `.DESKTOP`, `.kdelnk`; not `.theme` (same on Fedora, see above) | yes |
| EXP-U6 ruleset walk | baseline ruleset | identical `nft list ruleset`; sysctls differ only as explained in `covered-clean.md` section 3 | yes |
| EXP-U6-01: `harden-network-interfaces` misses `max_hbh_length`, `max_dst_opts_length` | both stay 2147483647 | both stay 2147483647 | yes |
| EXP-U27-02: `qubes-firewall` fails at boot, stock unit | activating / active / 1, client table absent, 410 forbidden UDP + 82 SYN before the repair (about 41 s) | activating / active / 1, client table absent, 503 forbidden UDP + 51 SYN in 60 s | yes |
| EXP-U27-02 fix (`Requires=qubes-firewall.service`) | activating / inactive / 0, 0 forbidden; normal boot allows traffic | activating / inactive / 0, 0 forbidden; normal boot 252 allowed, 0 forbidden; revert leaks again (501 + 50) | yes |
| EXP-U27-01: expiring rule survives suspend | dom0-side timer | not rerun: decided in dom0, the firewall qube's code has no expiry logic | n/a |
| EXP-U21-01: `qrexec-client-vm` hangs after the remote qube dies | hangs (4.3.15) | hangs (4.3.15), and Fedora on the same host too | yes |

Fedora originals (on aws, `/srv/qubes-lab/runs/completion-20261212/`): `EXP-U12/finding-01/report.md`, `EXP-U6/finding-01/report.md`, `EXP-U27/finding-02/report.md`, `EXP-U21/finding-01/report.md`. Debian logs: `reruns/net/` (walk, captures, `net-counts.md`), `reruns/openinvm/`, `reruns/misc/`. Packet counts are from `tcpdump` in the uplink qube. In the first two network passes tcpdump wasn't installed (first: missing in the template; second: `rpm -i` aborted on an already-installed libpcap), so only the third pass (`net4`, from 13:43:34) has counts. The walk and unit-state observations are from all passes.

## Difference tables

`difference-tables.md` (generated by `difftables.py` from `inventory/`) has the headline properties, default handlers for 39 file types and URL schemes, Qubes packages, and the allow-list per template. Key rows:

| Property | fedora-44-xfce | debian-13-xfce | debian-13 (GNOME) | fedora-44-minimal | debian-13-minimal |
|---|---|---|---|---|---|
| Mandatory access control | SELinux enforcing | AppArmor, 16 enforcing profiles (none for Qubes) | AppArmor, 21 enforcing profiles | none (SELinux packages installed, not enabled) | none |
| nftables / iptables | 1.1.6 / yes | 1.1.3 / no | 1.1.3 / no | not installed | 1.1.3 / no (but no `qubes-core-agent-networking`) |
| Passwordless root package | yes | yes | yes | no | no |
| GNOME Software / Flatpak | no / no | no / no | 48.3 / no | no / no | no / no |
| `libqubes-pure` allow-list | 115,608 (`28cd05d6…`) | 116,248 (`eeec4407…`) | 116,248 | 115,608 | 116,248 |
| Qubes security-testing repo | off | on (lab image, not the package) | off | off | off |
| Listening sockets (all loopback) | 5: updates-proxy forwarder, 4 systemd-resolved stubs | 1: updates-proxy forwarder | 1 | 0 | 1: updates-proxy forwarder |

Template versions: `fedora-44-xfce` and `debian-13-xfce` are the base templates of the lab image (debian-13-xfce already updated with security-testing, qubes-core-agent 4.3.48; fedora-44-xfce updated in this lane with `dnf upgrade --enablerepo=qubes-vm-r4.3-security-testing`). `debian-13` (build 2026-07-18), `debian-13-minimal` (2026-07-18) and `fedora-44-minimal` (2026-07-14) were installed fresh from `templates-itl` and inventoried without updates, so their Qubes packages are older (qubes-core-agent 4.3.46). `debian-13` started an update at 13:46 that was still running when the lab was stopped.

## Flatpak and GNOME Software (Summit talk "Installing software - the easy way")

Run on the standing lab `e2e1-lab2`, in clones of `debian-13-xfce` and `fedora-44-xfce` with GNOME Software and Flatpak installed through the updates proxy. That's the same GNOME Software as the `debian-13` template ships (48.3-2) and the `fedora-44-gnome` template gets (50.4-2). Lab u40 couldn't install `fedora-44-gnome` in time (its 1.9 GB download ran for over an hour).

| Question from the brief | Result |
|---|---|
| OSTree GPG verification on the template side | enforced. Flathub is added with `gpg-verify=true` and `gpg-verify-summary=true`; a wrongly signed local repository fails ("public key not found"), an unsigned one too ("no summary signatures found"); same on both. |
| Can a template-installed Flatpak app get past the updates proxy? | No direct route: without proxy settings there's no DNS and no route (also after adding a default route). Through the proxy any host is reachable, as documented. Flatpak needs the proxy set by hand (QubesOS/qubes-issues#6393, open). |
| Do Flatpak `.desktop` entries and icons crossing to dom0 stay inside `receive.py`'s allow-lists? | Yes. The benign entry is rebuilt by dom0 with its own `Exec=qvm-run ... qubes.StartApp+...`; the hostile one (shell characters, non-ASCII, `%VMNAME%`, reserved categories, absolute icon path, `../../` window class) is dropped completely. Icons come through `qubes.GetImageRGBA`, whose service environment includes the Flatpak export directories; dom0 then stores its own PNG. |
| When do Flatpak apps reach the menu? | Only with the next package-manager transaction (dpkg trigger or dnf hook) or a manual refresh. Nothing watches `/var/lib/flatpak/exports` (related: QubesOS/qubes-issues#5076, open). |
| Qubes GNOME Software plugin | finding-02. |
| `Architecture: all` note (ledger e4) | confirmed and checked with lintian (finding-02). |
| GSoC 2026 UI branches | Open: QubesOS/qubes-manager#460 ("Add `Install applications` button"), QubesOS/qubes-builder-rpm#152 ("Add Gnome Software and PackageKit by default") and QubesOS/qubes-builder-debian#97 ("Add Gnome Software by default"). Nothing in qubes-desktop-linux-menu (8 open PRs, none about installing software). With the two builder PRs, GNOME Software would be in every Debian template, where finding-02's hook doesn't work. |

## Minimal templates

`minimal-templates.md` maps each protection to the package that ships it and to what `doc.qubes-os.org` tells users to add. In short:

- The qube's own input firewall, anti-spoofing and `eth0` setup come from `qubes-core-agent-networking`, which minimal templates don't have; the documentation names it for networking and firewall qubes.
- File copy checks and the updates-proxy client are in `qubes-core-agent`, so minimal templates have them.
- Passwordless root is absent by design.
- Mandatory access control is absent on both minimal templates (see above), and the documentation doesn't mention it.

Live in lab u40, a firewall qube built from each minimal template with exactly the documented packages (`qubes-core-agent-networking`, plus `iproute` on Fedora) booted with `qubes-firewall`, `qubes-iptables` and `qubes-network` active. `ip_forward` was 1 and the client-rule tables were loaded, on both distributions. The traffic check is inconclusive: the uplink saw no packet from the client in either run, allowed ones included, so it can't tell "enforcing" from "not forwarding". It wasn't resolved before the lab was stopped (`minimal-templates.md`).

## Environment and versions

| Host | Tier | Identity | KSM | dom0 |
|---|---|---|---|---|
| `perf2bm` | bare-metal Qubes OS 4.3.2 | boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da` | off | qubes-core-dom0 4.3.53, qubes-core-qrexec-dom0 4.3.15, qubes-core-admin-client 4.3.36, xen 4.19.6-7; `rpm -V` before and after: only two recompiled `.pyc` files and timestamps |
| `e2e1-lab2` | standing nested lab | boot_id `c9003412-a75d-4e74-b4a9-3f31cef0422d` | on at L0 | qubes-core-dom0 4.3.53, qubes-desktop-linux-common 4.3.1 |
| `u40` on aws3 | private nested lab (aws4 was at capacity), destroyed at the end (qemu stopped, `/srv/e2e/u40` removed) | boot_id `886f147c-9531-40e7-b432-b67147a3ed14` | on at L0 | qubes-core-dom0 4.3.53 |

Debian qubes on `perf2bm` were a clone of `debian-13-xfce` (image 2026-09-14). Its 13 Qubes packages were brought to the current R4.3 versions from `deb.qubes-os.org` (SHA256 checked against the index): qubes-core-agent 4.3.48, qrexec 4.3.15. Three unrelated packages couldn't be configured offline and stayed unpacked (qubes-pdf-converter 2.2.1, salt 3007.15). Throwaway qubes only (`e2e-exp-u40-*`), logged in each host's `/root/e2e/SWAP.log`; no dom0 package was changed anywhere.

## Not covered

- `debian-12-xfce` and `fedora-44-gnome` weren't inventoried live (lab u40 was starved for CPU, with aws3 load around 53 on 32 vCPUs). Debian 12 is covered at repository level (`debian-12-repo-comparison.md`, and its `libqubes-pure0` in finding-01). For `fedora-44-gnome`, the Flatpak and GNOME Software work used a `fedora-44-xfce` clone with the same GNOME Software version.
- Updated inventories exist only for `fedora-44-xfce`, and its updated inventory was cut off when the template stopped answering qrexec.
- Open-in-qube spot checks on the GNOME and minimal templates weren't completed. The `debian-13` run was dropped when its update was stopped to free the lab; `fedora-44-gnome` never finished installing; on `debian-13-minimal`, `qubes.VMShell+WaitForSession` timed out because the minimal template has no desktop session. Their default handlers come from the inventories (`difference-tables.md`).
- The traffic part of the minimal-template firewall check (above) is inconclusive.
- EXP-U27-01 (suspend) wasn't rerun; it's template-independent (`covered-clean.md` section 2).
- Whonix and Kicksecure (Debian-based) templates weren't inspected; none was installed in the labs used, and the brief's scope list doesn't include them.
- Hostile file names over `qubes.OpenInVM` weren't rerun live; `vm-file-editor` reduces every name to `[0-9A-Za-z._-+@]` before `qubes-open` sees it, and that C file is built from the same source on both distributions (`covered-clean.md` section 2).
- PRs #704, #707, #712 and #714 were built only; their changed files are the same Python and config files on both distributions.
- Flatpak apps were installed with `--no-deps`, so launching one stopped at the missing runtime (the menu path up to `flatpak run` was shown).

## Files

| Path | What |
|---|---|
| `finding-01/` | report, `poc/` (live copy log, enumerations, three-arm build outputs, `uni.py`), `patch/0001-debian-build-with-the-checked-in-unicode-allowlist.patch` |
| `finding-02/` | report, `poc/` (lintian, repository package lists, GNOME Software logs) |
| `finding-03/` | report, `poc/` (the two firewall qubes' walk outputs and their diff) |
| `finding-04/` | report, `poc/` (A/B and follow-up logs) |
| `covered-clean.md` | what was checked and why it opens nothing |
| `difference-tables.md`, `debian-12-repo-comparison.md`, `minimal-templates.md`, `net-counts.md` | tables |
| `inventory/fresh/` | per-template inventories (`inv.sh` output, MIME tables, allow-list JSON) |
| `reruns/` | perf2bm logs: `net/`, `openinvm/`, `misc/`, `runner.log`, Debian clone package lists before and after the update |
| `flatpak/` | e2e1-lab2 logs |
| `lab/` | lab u40 logs (pipelines, runner, lab notes, minimal-template firewall check) |
| `poc/pr-debs/` | the 11 Debian PR builds: `BUILT.txt`, logs, package hashes and file differences |
| `proof-for-publish/` | the four tracker notes as self-contained folders for the judge (`exp-u40-01-debian13-file-name-allowlist`, `exp-u40-02-gnome-software-plugin`, `exp-u40-03-drop-unsolicited-na-debian-only`, `exp-u40-04-appmenus-invalid-utf8`); non-security, tracker only, no upstream submission |
| `scripts/` | the scripts used (`inv.sh`, `mime.sh`, `uni.py`, `difftables.py`, `net_u40.py`, `openinvm_u40.py`, `misc_u40.py`, `flatpak_u40.py`, `closewin.py`, runners) |
