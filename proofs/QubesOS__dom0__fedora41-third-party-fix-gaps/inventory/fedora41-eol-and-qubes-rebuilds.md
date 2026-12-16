# Fedora 41 status and the Qubes rebuilds

Fedora 41 reached end of life on 2025-12-15. Fedora's announcement (announce@lists.fedoraproject.org, 15 Dec 2025, "Fedora Linux 41 Has Reached End of Life") says no updates of any kind, including security updates, are made after that date.

The archived Fedora 41 updates repository agrees: its repomd revision is 1765762665 (2025-12-15 01:37:45 UTC), and the newest of its 4473 update notices was issued 2025-12-14 05:05 UTC (`repo-metadata-revisions.json`, parsed updateinfo.xml).

Qubes' position (doc.qubes-os.org, "Supported releases", section "Note on dom0 and EOL"): qubes reach only Xen, device backends and Qubes tools, Qubes updates those, so dom0 can keep an EOL base. This audit checks that statement against the third-party code in dom0 that does see qube data.

## Who signs the installed packages (bare-metal-dom0, 1367 packages without gpg-pubkey)

| Signer | Packages |
|---|---|
| Fedora 41 | 1239 |
| Qubes 4.3 | 115 |
| unsigned | 13 |

107 installed binaries were built after the last Fedora 41 push: 94 are signed by the Qubes 4.3 key, and 13 are the unsigned libvirt test build that another test had installed on bare-metal-dom0.

## Fedora packages that Qubes rebuilds in its r4.3 dom0 repositories

Newest build per repository on 14 Dec 2026, against the newest Fedora 41 build (release plus updates).

| Source package | r4.3 current | r4.3 security-testing | r4.3 current-testing | Newest Fedora 41 | Installed on bare-metal-dom0 |
|---|---|---|---|---|---|
| anaconda | 41.35-3.fc41 | - | 41.35-3.fc41 | 41.35-2.fc41 | 41.35-3.fc41 |
| awesome | 4.3-15.fc41 | - | 4.3-15.fc41 | 4.3-17.fc41 | not installed |
| flashrom | 1.3.0-1.fc41 | - | 1.3.0-1.fc41 | 1.4.0-1.fc41 | not installed |
| grub2 | 2.06-8.fc41 | - | 2.06-8.fc41 | 2.12-25.fc41 | 2.06-8.fc41 |
| i3 | 4.25.1-1.fc41 | - | 4.25.1-1.fc41 | 4.24-3.fc41 | not installed |
| initial-setup | 0.3.101-9.fc41 | - | 0.3.101-9.fc41 | 0.3.101-1.fc41 | 0.3.101-9.fc41 |
| kernel | 6.18.64-1.qubes.fc41 | 6.18.66-2.qubes.fc41 | 6.18.66-2.qubes.fc41 | 6.17.10-100.fc41 | 6.18.51-1.qubes.fc41 |
| libvirt | 10.5.0-3.fc41 | - | 10.5.0-3.fc41 | 10.6.0-7.fc41 | 10.5.0-3.test.fc41 |
| libvirt-python | 10.5.0-3.fc41 | - | 10.5.0-3.fc41 | 10.6.0-1.fc41 | 10.5.0-3.test.fc41 |
| libwnck3 | - | - | 43.0-10.fc41 | 43.3-1.fc41 | 43.3-1.fc41 |
| linux-firmware | 20261124-1.fc41 | - | 20261124-1.fc41 | 20251021-1.fc41 | 20261124-1.fc41 |
| microcode_ctl | 2.1.20261110-58.qubes1.fc41 | 2.1.20260512-58.qubes1.fc41 | 2.1.20261110-58.qubes1.fc41 | 2.1-67.2.fc41 | 2.1.20261110-58.qubes1.fc41 |
| pykickstart | 3.72-1.fc41 | - | 3.72-1.fc41 | 3.58-3.fc41 | 3.72-1.fc41 |
| python-blivet | 3.10.1-1.fc41 | - | 3.10.1-1.fc41 | 3.11.0-4.fc41 | 3.10.1-1.fc41 |
| python-gbulb | 0.6.6-3.fc41 | - | 0.6.6-3.fc41 | 0.6.5-2.fc41 | 0.6.6-3.fc41 |
| salt | 3007.15-2.fc41 | - | 3007.15-2.fc41 | 3007.5-2.fc41 | 3007.15-2.fc41 |
| seabios | 1.16.2-1.fc41 | - | 1.16.2-1.fc41 | 1.17.0-4.fc41 | 1.16.2-1.fc41 |
| xen | 4.19.6-5.fc41 | 4.19.6-7.fc41 | 4.19.6-7.fc41 | 4.19.3-7.fc41 | 4.19.6-7.fc41 |
| xfce4-screensaver | 4.18.4-5.fc41 | 4.18.4-5.fc41 | 4.18.4-5.fc41 | 4.18.3-2.fc41 | 4.18.4-5.fc41 |
| xfdesktop | 4.18.1-7.fc41 | - | 4.18.1-7.fc41 | 4.18.1-5.fc41 | 4.18.1-7.fc41 |
| xfwm4 | 4.18.0-4.fc41 | - | 4.18.0-4.fc41 | 4.18.0-5.fc41 | 4.18.0-4.fc41 |
| xorg-x11-drv-libinput | 1.5.0-2.fc41 | - | 1.5.0-2.fc41 | 1.4.0-3.fc41 | 1.5.0-2.fc41 |
| xorg-x11-server | 21.1.23-3.fc41 | - | 21.1.23-3.fc41 | 21.1.21-1.fc41 | 21.1.23-3.fc41 |
| xscreensaver | 6.12-1.fc41 | - | 6.12-1.fc41 | 6.10.1-1.fc41 | not installed |

Every other Fedora package in dom0 stays at its last Fedora 41 build. The Qubes rebuild of xorg-x11-server is 21.1.23; X.Org has since released 21.1.24, 21.1.25 and 21.1.26 with security fixes (see the CVE table).
