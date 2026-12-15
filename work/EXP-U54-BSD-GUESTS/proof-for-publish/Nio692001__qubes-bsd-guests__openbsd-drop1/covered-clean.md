# What held up: OpenBSD 8.0 template for Qubes OS 4.3, tester drop 1

Release: https://github.com/Nio692001/qubes-bsd-guests/releases/tag/openbsd-drop1 (source commit 2394eb61, package
`qubes-template-openbsd-8-8.0.1-1.noarch.rpm`, sha256 `5feb8e4c...90e2`). Checked 14 Dec 2026.

Each row says what was checked, on what evidence, and why it holds. "Image" means the files read out of the
shipped root image with a userspace file-system reader (no mount, no boot). "Live" means the nested Qubes OS 4.3.2
lab (KSM on at L0). "Source" means the published patches applied to the pinned upstream commits.

## Release artifacts and dom0

| Surface | Evidence | Result |
|---|---|---|
| Release key | `gpg --show-keys` on the key from the release, the project site and the source tree (all three byte-identical, sha256 `af9eabcc...ee6f`) | Primary key `68A2907FEDF3499F11AC01172B878FCC2AE93423` (certify only), signing subkey `983BF3F363E1F669CF4A3BB3194A4118655619FB`. Same fingerprint in forum post 44607/10. |
| `SHA256SUMS`, `SHA256SUMS.asc` | `gpg --verify` | Good signature by the signing subkey; the clear-signed text equals `SHA256SUMS`. |
| Repository metadata | `gpg --verify repomd.xml.asc repomd.xml`; sha256 of `repomd.xml` equals the line in `SHA256SUMS`; the three metadata files match the checksums in `repomd.xml` | Good signature. The package entry points at the GitHub release asset through `xml:base`. |
| Package site | file list of the repository's `gh-pages` branch (one commit), hashes against what the site served over HTTPS | Eleven files: the repository file, the key, an index page, `SHA256SUMS` with its signature, and the repository metadata with its signature. Nothing else is served, and the four files checked by hash are the ones verified above. |
| Package signature | `rpmkeys --checksig` against an empty RPM database holding only the release key; again with no key | `Header V4 EdDSA/SHA512 Signature, key ID 655619fb: OK`, payload digest OK; without the key `NOKEY`, rc 1. |
| Package content | `rpm -qp --scripts/--triggers`, tag dump, `rpm2cpio \| cpio -itv` | No scriptlet, no trigger, no dependency beyond rpmlib. Seven entries: the directory `/var/lib/qubes/vm-templates/openbsd-8` and six plain files in it, `root:root 0644`, no link, no capability. |
| `template.conf` | file read | `virt-mode=hvm`, `kernel=`, `qrexec=1`, `gui=1`: all four are on dom0's allow-list (`qvm_template_postprocess.py`, `import_template_config`). |
| Root image container | `tar tvSf` | One member, `root.img`, 6 GiB sparse. |
| What dom0 does with the package | dom0's own code (`qubes-core-admin-client-4.3.36`: `verify_rpm`, `extract_rpm`, `import_root_img`, `import_template_config`) and the live install | Signature checked in dom0 with the repository's key before anything is unpacked; `tar` takes only `./var/lib/qubes/vm-templates/openbsd-8/`; the image is streamed into the root volume; RPM scriptlets are never run because the package is never installed with rpm. |
| dom0 after the live install | file list newer than a marker, RPM database and key ring before and after | New in dom0: the qube's libvirt XML and the user's menu entries for the new qube. `rpm -q qubes-template-openbsd-8`: not installed. dom0's RPM key ring, `/etc/yum.repos.d` and `/etc/pki/rpm-gpg` unchanged. |
| dom0 package updates | `grep -r repo-templates` over dom0's update tools and dnf configuration | dom0's dnf reads `/etc/yum.repos.d`. `/etc/qubes/repo-templates/` is read by `qvm-template` and by the repository on/off services (`qubes.repos.List/Enable/Disable`) only. A file placed there cannot supply dom0 packages. |
| Repository file | file read, compared with dom0's stock `qubes-templates.repo` | `gpgcheck=1`. `repo_gpgcheck=0` is what the stock Qubes template repositories use too (they set no `repo_gpgcheck`). See the note on `enabled=1` for what the key may sign. |

## Image against the published source

| Surface | Evidence | Result |
|---|---|---|
| Agent package scripts | `cmp` of the 40 files under `openbsd/agent/qubes-vm-agent/files` with the image | All 40 byte-identical. |
| Service files from `svc/` and `time-service/`, audio rc script, `QVHCI_MAJOR` | `cmp` | Identical. |
| Pinned upstream files | sha256 of `vmexec.py` and `firewall.py` in the image | Equal to the hashes in the source tree (qubes-core-agent-linux v4.3.48). |
| Pins | `git rev-parse` in our clones of the Qubes repositories | v4.3.48 = e1cf5585, qubes-linux-utils v4.3.19 = 2c79ddbf, qrexec 662cbf08, gui-agent 2ff799ab, as the tree says. |
| Patch series | `patch -p1` of every series on the pinned commits | qrexec 0001-0008, user-qrexec 0001/0002 (both pairs) and gui-agent 0001-0003 apply with no reject. |
| Kernel package | sha256 of `/bsd.xen` and of the copy in `/usr/local/share/qubes/kernel` | Equal, and equal to the hash in the package's `BUILD.txt`. |
| Lab leftovers | file listing, `grep` for the lab service names, `master.passwd`, `authorized_keys`, `/etc/signify` | No lab exec service (only a deleted directory entry with no content), no key that is not OpenBSD's in `/etc/signify`, no SSH host key, empty `authorized_keys`, every password field `*`. |

## Input from other qubes

| Surface | Evidence | Result |
|---|---|---|
| `qubes.Filecopy` receiver (`qfile-unpacker`) | patched source; strings and imports of the shipped binary; live test | The port keeps upstream's design: the incoming directory is entered with the user's rights, the child calls `chroot(".")` and then `setuid()` to the user before it reads the stream. It refuses to run unless the directory is on a `nosuid`, `nodev` file system (`/rw` is mounted that way). Name checks (`..`, `O_NOFOLLOW` per component, `O_EXCL`) are upstream's `unpack.c`, unchanged. Live, during a paused transfer: the receiving process runs as `user` with saved uid 1000 and `fstat` shows its root directory as the incoming directory (same inode as `~/QubesIncoming/<sender>`); the waiting parent keeps root. A parent-directory name and an absolute name are refused with status 84, a write through a received link with 67, and nothing appears outside the incoming directory. A received setuid bit is kept on the file but `/rw` is `nosuid`. A second copy of the same name is refused. |
| `qubes.OpenInVM`, `qubes.OpenURL` | `/etc/qubes-rpc` in the image; live call with an allow rule | Not present in the template: the caller gets exit code 127 (service not found). |
| `qubes.StartApp` | `qubes-desktop-run`; `sanitize_name()` in `qrexec-daemon.c` | The argument is matched against the IDs of the qube's own `.desktop` files. The absolute-path branch cannot be reached from another qube: dom0's qrexec daemon replaces every character of a service name and argument other than letters, digits, `_`, `-`, `.` and `+`, so no `/` arrives. |
| `qubes.GetImageRGBA` | `qubes-img-rgba.c` | Same contract as upstream (the caller names a file or sends an image). Size checks on width, height and row bytes before allocation; palette index checked. See the note on its static linking. |
| qrexec agent | series 0001-0008 | Portability only, plus the switch to the target user with `setusercontext(LOGIN_SETALL)` before a service runs; an unknown user ends the call. |
| GUI agent | series 0001-0003 | `vmside.c` changes are include and path changes; clipboard and message handling are upstream's. X starts with `-nolisten tcp`. |
| USB attach (`qvhci(4)`, `qvhci-import`) | full read of both files | Lengths from the USB qube are capped at 64 KiB in the bridge and again in the driver, and a reply is copied with `min(actual, xfer->length)`. One source-only lead is in the notes (a completion racing its own timeout). |
| Network frontend close handshake (patch 0029) | patch read against `xen_grant_table_remove` in OpenBSD's current `sys/dev/pv/xen.c` | Removing a grant the backend still maps makes OpenBSD panic (ten retries, then `panic`). The patch frees the rings only after the backend was seen Closed and keeps them otherwise. No path that returns a still-shared page to the kernel was found in `xnf(4)`; what remains for a hostile net qube is a guest crash, which is not a security break under the Qubes threat model. |

## Inside the qube

| Surface | Evidence | Result |
|---|---|---|
| Accounts | `master.passwd` | `root` and `user` have `*` as password: no password login, on the console or over SSH. |
| Root for the user | `doas.conf` absent by default; `qubes-user-calls-setup` | The user gets no root. With the `qubes-user-doas` service on, only four fixed wrappers and one fixed `qubes.GetDate` call are allowed, and the wrappers take no path from the user. |
| Xen device nodes | file listing | `/dev/xen/*` are `root 0600`. |
| Updates proxy | `inetd.conf.qubes-updates`, live `netstat` | Bound to `127.0.0.1:8082`, started only in a TemplateVM. |
| Time and `ntpd` | `qubes-sync-time`, `qubes.SetDateTime`, `qubes-clock-setup`; live | The date from dom0 is length- and format-checked before use, and the qube's clock matched dom0's to the second. The shipped `/etc/rc.conf.local` leaves OpenBSD's `ntpd` enabled; the agent stops and disables it at every boot outside the clock qube, and in the template that sticks after the first complete boot. Checked on an app qube booted from the shipped file content (same sha256): `ntpd` ran for 23 s with no network ("DNS root probe failed"), was stopped 8 s before the interface got its address, and no packet from the qube was counted then or in the next minute. Nothing enforces that order, so it is a margin and not a guarantee; `ntpd_flags=NO` in the image would remove the question. |
| Traffic an app qube sends by itself | packet counters in a network qube of our own, placed between the OpenBSD qube and the rest; three boots | Nothing in the first 150 s after start, and over 11 minutes only what the test commands caused. No NTP, no update check (see the note on the update check). With the update check switched on by hand it contacts the OpenBSD mirror (`cdn.openbsd.org`) and nothing else, as a Linux qube contacts its distribution. |
| Package and patch signatures | `/etc/signify`, `/etc/installurl`, update scripts | `syspatch` and `pkg_add` check OpenBSD's signify signatures as on any OpenBSD system; the update runner treats a failed signature as an error. The template's own Qubes package repository is off (`url=` empty). |

## Not covered

- Clipboard, audio and USB attach were not exercised live. Clipboard code is upstream's. USB attach was read as source. The audio agent was not reviewed; its peer is dom0 unless the user sets up an audio qube.
- The kernel series was read in part: qvhci, the xnf and xbf close handshakes and the grant release paths. xnb (the netback), xendev, xencons, xenballoon and the PVH boot patches were not reviewed line by line.
- Binaries were not rebuilt from source. The check that the image matches the source covers scripts and pinned files, plus strings and imports of `qfile-unpacker`.
- The net qube role is outside this drop. It got one short live test (one Linux client, IPv4, one allow rule, agent killed, uplink re-attached), in which it enforced the rule and failed closed; see the note on the net qube code. Nothing beyond that was tested.
