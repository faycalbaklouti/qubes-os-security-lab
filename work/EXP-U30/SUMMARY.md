# EXP-U30: the most-viewed Qubes Forum guides that change dom0, Xen, the stubdomain or qrexec policy

Lane EXP-U30 read the ten most-viewed guides in the Qubes Forum guides category (sorted by views, 13 Dec 2026) and checked every step that crosses a trust boundary. Three steps cause real trouble, and all three were reproduced in a private Qubes OS 4.3.2 lab:

- The Nvidia guide's RPM Fusion route makes dom0 install packages built in an app qube, and that section gives no warning.
- The Salt guide's sys-backup firewall can silently stay off until the next reboot.
- The CUDA guide sends readers to a stubdomain patch that stops every HVM from starting on 4.3.2.

Most risky-looking steps hold up. None of the ten edits qrexec policy or the Xen command line in its current version, and only 9515 still points at a stubdomain change.

All findings are **tracker-only: forum guide, the user decides whether to post**. Agents have no forum account, and guide authors were not contacted.

## Findings, most important first

| # | Finding | Guide | Severity (proposed) | Boundary | Default or opt-in | Evidence tier | Result | Report |
|---|---|---|---|---|---|---|---|---|
| 01 | The RPM Fusion route installs packages built in an app qube into dom0. dom0 installs local RPMs without requiring a signature (one dnf5 warning line), the package scripts run as root, and that section of the guide does not say so. | 18987 Nvidia proprietary driver installation | medium | app qube -> dom0 | opt-in | live nested lab, benign stand-in package | install exit 0, `%post` ran as uid 0 (`finding-01/poc/t7c.log`) | `finding-01/report.md` |
| 02 | Section 3.4 writes sys-backup's `firewall.xml` directly. If sys-backup already ran, qubesd keeps accept-all until qubesd and the qube restart, and `qvm-firewall --reload` does not help. | 20126 Qubes Salt Beginner's Guide | low | sys-backup -> any internet host | opt-in (3.3 then 3.4, until reboot) | live nested lab, guide states via qubesctl | `www.qubes-os.org` returns `200` while the file says drop (`finding-02/poc/t2b.log`); the `qvm.firewall` state works at once (`finding-02/poc/t2.log` scenario C) | `finding-02/report.md` |
| 03 | The stubdomain patch the guide points to (Qubes-Community R4.1 snippet) panics every stubdomain on 4.3.2, so no HVM starts, sys-net and sys-usb included. The RAM limit it worked around has been fixed upstream since January 2024 (qubes-issues#4321). | 9515 NVIDIA GPU passthrough for CUDA | low (reliability, no security impact) | none (availability) | opt-in (the guide's link now returns 404) | live nested lab, patch applied verbatim | two HVMs failed: `Kernel panic ... Attempted to kill init!` (`finding-03/poc/patched-gpu-dm-console.log`, `t4b.log`) | `finding-03/report.md` |

Severities are proposals for the separate priority judge. No finding claims a security break under the Qubes threat model: 01 is a trust path the reader opens without being told, 02 is a protection the guide promises that is silently missing, and 03 is a reliability failure.

## The ten guides

| Rank | Guide (forum topic) | Views | Boundary-relevant steps | What the reader gives up | Guide says so? | Safer way | Confirmed or source-only |
|---|---|---|---|---|---|---|---|
| 1 | Create a Gaming HVM (19000) | 49,733 | GRUB `rd.qubes.hide_pci` (append); `qvm-pci attach` with optional `permissive`/`no-strict-reset`; dom0 automation script (community-testing template, GRUB edit) | GPU config-space filtering and reset (opt-in, documented); community-testing template for the GPU qube (via the automation) | yes for the PCI options; the automation warns "WIP / best effort" | Try the attach without `permissive`/`no-strict-reset` first (the guide already says this). | confirmed in lab: PCI-option libvirt XML (`lab/t4.log` part c), automation device id rejected (`lab/t1-grub-t5-t7.log`); rest source-only |
| 2 | Installing Software in Qubes (all methods) (9991) | 30,272 | none in dom0 (templates, app qubes, standalones) | nothing in dom0; per-template trust in added repositories (documented by the linked Qubes docs) | yes ("advanced users only", "with a suspicious mind") | n/a | source-only (no dom0 step) |
| 3 | Seamless GPU passthrough on Qubes OS with VirtualGL (20265) | 20,927 | GRUB `rd.qubes.hide_pci`; third-party VirtualGL in the GPU template | nothing in dom0; trust in a third-party VirtualGL binary for that template | no | Install VirtualGL from the distribution repository where it is packaged (Arch `virtualgl`, as the 19000 automation does). | source-only (same GRUB mechanism as 19000) |
| 4 | Nvidia proprietary driver installation (18987) | 18,367 | app-qube-built RPMs installed in dom0 (**finding 01**); whole-value `GRUB_CMDLINE_LINUX`; NVIDIA `.run` and `nvidia.ko` built in dom0 | dom0 integrity now depends on the build qube (RPM route) or on NVIDIA's download (manual route) | manual route yes, RPM Fusion route no | No safe way to put the proprietary driver into dom0. Give the GPU to a qube (19000/9515) and keep dom0 on the open driver; append GRUB options instead of replacing the line. | confirmed in lab: unsigned local RPM install (`finding-01/poc/t7c.log`), dnf5 defaults and generated GRUB line (`lab/t1-grub-t5-t7.log`) |
| 5 | Waydroid template (23356) | 17,818 | standard dom0 admin commands, signed `grub2-xen-pvh`; template supply chain; Waydroid qube nft rule (redundant on 4.3.2) | template supply chain (GitHub master, PyPI); nothing today from the firewall unit | no | Build clipnotify from a pinned tag; leave out the inbound `iifgroup 1` rule (replies are accepted by the base chain). | confirmed in lab: guide nft lines on an emulated Waydroid bridge change nothing on 4.3.48 (`lab/t6.log`); template steps source-only |
| 6 | Qubes Salt Beginner's Guide (20126) | 16,687 | Wyng copied into dom0 (warned); secrets in Salt state files; direct `firewall.xml` write (**finding 02**) | sys-backup network restriction (can silently stay off); secrets copied to management disposables | warns about copying Wyng; not about the firewall or the secrets | Use the `qvm.firewall` Salt state (goes through qubesd, applies at once); keep secrets in `/srv/user_pillar` targeted at dom0. | confirmed in lab: firewall scenarios (`finding-02/poc/t2.log`, `t2b.log`); secrets copy source-only (installed `qubessalt/__init__.py:84`) |
| 7 | Really disposable (RAM based) qubes (21532) | 13,435 | dom0 script: `swapoff --all`, tmpfs `file` pool, logs -> `/dev/null` | dom0 swap for the rest of the session; the qube's disk writes use dom0 RAM (capped by the tmpfs size per qube); that qube's logs | partly (says it is not an anti-forensic tool; swap and memory not explained) | Re-enable swap in cleanup; keep `--tempsize` below dom0's free memory (the script's own TODO). | confirmed in lab: script run verbatim (`lab/t3.log`, `lab/ram-qube.out`) |
| 8 | NVIDIA GPU passthrough into Linux HVMs for CUDA applications (9515) | 13,349 | stubdomain rootfs repacked in dom0 via the Qubes-Community guide (**finding 03**); `permissive=True`; GUI session as root in the qube | every HVM start, including sys-net and sys-usb (stubdomain patch); config-space write filtering for the GPU | no | Skip the stubdomain patch on 4.2/4.3 (fixed upstream); forcing the same option per qube with `qemu-extra-args` hung the test HVM. Leave out `permissive` unless needed. | confirmed in lab: patch applied verbatim, stubdomain panic, `rpm -V`, restore, `qemu-extra-args` hang, PCI XML (`finding-03/poc/`, `lab/t4.log`) |
| 9 | Quick Quality-of-Life Improvements (23380) | 12,858 | dom0 hotkey scripts; sys-usb auto-restart unit; dom0 autologin; log vacuum | ability to stop sys-usb; dom0 login prompt; dom0 logs | no | Leave sys-usb restart manual; keep the login prompt. | confirmed in lab: sys-usb restarter (`lab/t6.log` part b), `qubes-vm@` unit (`lab/t0-baseline.log`); scripts source-only |
| 10 | Flatpak integration in Qubes OS templates (20984) | 12,690 | none in dom0 (template only) | nothing in dom0; template trust in Flathub (warned) | yes | n/a | source-only (template only) |

## Per-guide notes

### 1. 19000 Create a Gaming HVM (49,733 views)

Current method read: first post (last edit 2026-09-25) plus the author's automation script it links (post 232: "Updated the guide to integrate ... gpu_template"). Author: wiki, original author neowutran.

- dom0: add `rd.qubes.hide_pci=<gpu>` to `GRUB_CMDLINE_LINUX` (the guide keeps the existing options: `"... rd.qubes.hide_pci=0a:00.0 "`) and run `grub2-mkconfig`. Nothing protective is lost: dom0 stops driving that GPU and pciback holds it (the supported mechanism, `qubes-pciback.sh`).
- dom0: `qvm-pci attach ... --persistent`, optionally `-o permissive=True -o no-strict-reset=True`. Gives up pciback's config-space write filtering for the GPU (libvirt `writeFiltering="no"`) and the device reset between users (`nostrictreset="yes"`), confirmed in the rendered libvirt XML. The guide says so: it links the Qubes "PCI security" page and says the options may not be needed.
- dom0, "useful for debugging": lists `/etc/qubes/templates/libvirt/xen/by-name/` and `/usr/lib/xen/boot/` but gives no edit. The author removed the old `xen.xml` patch in Nov 2023 (post 18), and the stubdomain patch is no longer in the post. No libvirt or stubdomain change in the current method.
- dom0, automation `install.sh` (git.sr.ht/~yukikoo/gpu_template, HEAD 89df064c, 2026-09-02): the reader has to copy it into dom0 from a qube (the guide says "read the code"). It installs the `archlinux` template from `qubes-templates-community-testing` (community key, testing repo). With `configure_dom0` it appends a sourced `/etc/default/grub.gpu_passthrough` and regenerates every `grub.cfg` under `/boot`. Its device-id pipeline turns `00:01.0` into `01.0`, which the shipped pciback resolver rejects ("Invalid device format"), so the hide fails closed. That is a functional bug, not a lost protection.
- GPU qube: own kernel or DKMS driver, `sudo xhost + local:`, Xorg as root, deleting `10_nvidia.json`. These stay inside the qube (not a trust boundary).

### 2. 9991 Installing Software in Qubes (all methods) (30,272 views)

Current method read: first post (last edit 2026-04-24). Author: deeplow (wiki).

- Templates (dnf/apt, extra repositories as the Qubes docs describe), app qubes (snap, flatpak, AppImage), standalones (.deb/.rpm). Advanced: updates proxy and bind-dirs for non-package-manager tools in templates.

### 3. 20265 Seamless GPU passthrough on Qubes OS with VirtualGL (20,927 views)

Current method read: first post (last edit 2024-12-09). Author: bamboodabpen (wiki, no longer maintained per the post).

- dom0: `rd.qubes.hide_pci` in `/etc/default/grub` plus `grub2-mkconfig` (same mechanism as 19000).
- GPU template: VirtualGL downloaded from SourceForge and installed, `vglserver_config` for EGL (answer "no" to restricting framebuffer access), `VGL_DISPLAY` in `/etc/profile`. HVM with the Qubes kernel, GPU attached with no options.

### 4. 18987 Nvidia proprietary driver installation (18,367 views)

Current method read: first post (last edit 2023-08-15). Author: migrated Qubes-Community doc (rapenne-s / solene), applies to 4.0 and 4.1 per its footer.

- dom0: `sudo qubes-dom0-update kernel-latest` (signed Qubes package; fine).
- dom0, RPM Fusion route: build the kmod RPMs on "any Fedora 18 system" ("You can use Qubes AppVM for it"), then "Transfer them to dom0 (e.g. using a USB stick) and install" with `yum install /path/to/file`. dom0 then runs code built in an app qube: dnf5 in 4.3.2 dom0 has `localpkg_gpgcheck = 0`, and a benign unsigned package pulled from an app qube installed and ran its `%post` as uid 0. **Finding 01.**
- dom0: `GRUB_CMDLINE_LINUX="quiet rhgb nouveau.modeset=0 rd.driver.blacklist=nouveau video=vesa:off"` shown as a whole value. Taken literally, the generated command line loses `rd.luks.uuid`, `rd.lvm.lv=qubes_dom0/root`, `rd.lvm.lv=qubes_dom0/swap` and `plymouth.ignore-serial-consoles`. `rd.qubes.hide_all_usb` survives because the installer adds it on its own appended line. Boot with that line was not tested.
- dom0, manual route: copy the NVIDIA `.run` file into dom0, build `nvidia.ko` with gcc there and copy it into `/lib/modules`. The guide warns about untrusted files in dom0 here.

### 5. 23356 Waydroid template (17,818 views)

Current method read: first post (last edit 2026-08-18). Author: apparatus (wiki).

- dom0: `qvm-features ... default-menu-items`, `qvm-run -u root ... xterm`, `sudo qubes-dom0-update grub2-xen-pvh` (signed Qubes package), `qvm-prefs d13m-waydroid kernel pvgrub2-pvh` (supported in-VM kernel), `qvm-sync-appmenus` (standard path). No dom0 trust change.
- Template: trixie-backports (Debian-signed), clipnotify built as root from GitHub `master` over the updates proxy, `pyclip` from PyPI with no pin, Waydroid images from Waydroid's OTA. Every qube based on the template trusts those sources.
- Waydroid qube: `waydroid-firewall.service` adds `oifname "waydroid0" iifgroup 1 accept` to `custom-forward`. On shipped 4.3.2 templates (`qubes-core-agent-networking 4.3.48`) the base `forward` chain has policy accept and no uplink drop, so this rule changes nothing today. In the lab, a netvm-to-container connection timed out in the same way with and without it (T6a), and the container's own Internet access worked in every state. The rule matters only once the uplink drop proposed for qubes-issues#11320 (PR qubes-core-agent-linux#705, open) ships: it runs before that drop and would re-open the path for the Waydroid bridge. Observation, not a finding.

### 6. 20126 Qubes Salt Beginner's Guide (16,687 views)

Current method read: first post (last edit 2026-04-25). Author: leo (wiki).

- dom0: `qubesctl state.sls qubes.user-dirs` and states that create qubes and templates (normal admin). The "nonfree" template takes the Skype repository key over HTTPS; the guide isolates proprietary software in its own template on purpose.
- dom0: Wyng is downloaded in a disposable, the reader is asked to verify it ("Make sure to understand the risks of copying files to dom0"), then it is copied in with `qvm-run --pass-io` and installed to `/usr/local/bin` by Salt. It runs as root in dom0 and reads archive data from sys-backup (Wyng's own format, not audited here).
- dom0: `/var/lib/qubes` moved into a BTRFS subvolume (data-loss risk only).
- dom0: the backup passphrase and cloud password live in a Salt state file (`map.jinja`). `qubesctl` copies all of `/srv` into each management disposable (`shutil.copytree('/srv', ...)`) and filters only pillar data per target, so the secrets leave dom0. The management disposable already has root over its targets, so this is a hygiene note, not an escalation.
- dom0, section 3.4: `file.managed` writes `/var/lib/qubes/appvms/sys-backup/firewall.xml` directly. If sys-backup already ran (section 3.3 first), qubesd keeps its cached accept-all rules until it restarts and the qube restarts. `qvm-firewall --reload` does not re-read the file. **Finding 02.**

### 7. 21532 Really disposable (RAM based) qubes (13,435 views)

Current method read: first post (edit list ends 2026-07-22). Author: qubist.

- dom0 script (sudo): `swapoff --all` with no matching `swapon`, a tmpfs mounted under `~/tmp/<qube>` and added as a `file` pool, the qube's log files replaced by `/dev/null` symlinks, a clone of the disposable template run as an app qube (root volume read-only, no netvm by default), cleanup afterwards.

### 8. 9515 NVIDIA GPU passthrough into Linux HVMs for CUDA applications (13,349 views)

Current method read: first post (2022, no later post by the author). Author: crat0z.

- dom0, via the Qubes-Community `windows-gaming-hvm` guide steps 1-3 (the link now returns 404; the text is in the repository history): GRUB `rd.qubes.hide_pci`, then "patch the stubdom-linux-rootfs.gz file". The R4.1 version unpacks `/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs`, inserts a `xenstore-read` of the qube name into `init`, repacks it and moves it over the packaged file with no backup. On 4.3.2 every stubdomain then panics (`Attempted to kill init!`), because a stubdomain may not read that key and `init` runs with `set -e`, so no HVM starts (sys-net and sys-usb are HVMs on default installs). The RAM limit it worked around was fixed upstream (qubes-issues#4321, closed 2024-01-09). **Finding 03.**
- dom0: `qvm-pci attach --persistent ... -o permissive=True -o no_strict_reset=True`. `permissive` turns off config-space write filtering. The underscore spelling of `no_strict_reset` is ignored by the libvirt template (lab XML). No link to the Qubes PCI security page.
- CUDA qube: `DEFAULT_USER="root"` in `/usr/bin/qubes-run-xorg`, so the whole GUI session runs as root inside that standalone qube (stays inside the qube).

### 9. 23380 Quick Quality-of-Life Improvements (12,858 views)

Current method read: first post (last edit 2026-07-02). Author: wiki (fiftyfourthparallel and contributors).

- dom0 hotkey scripts in `/bin`: they read the focused window's `_QUBES_VMNAME` (set by dom0's GUI daemon, so a qube cannot fake it) and run `qvm-run`, `qvm-shutdown`, `qubes-vm-settings`, `qvm-prefs netvm` (asks before granting network) or `qvm-copy-to-vm` for a user-selected screenshot area. `widget-click.sh` uses `xdotool search --name "qui-$1"`, which also matches a qube window whose title contains that text (misplaced click only).
- dom0: `always-on-qube.path` restarts sys-usb whenever it stops, so the user can no longer stop sys-usb the normal way (lab).
- dom0: lightdm `autologin-user` skips the login prompt after the disk passphrase (the screen locker still asks). `journalctl --vacuum-time=1d` deletes dom0 logs. `qubes-vm@.service` `Type=simple` has no effect on login in 4.3, because the unit no longer orders before login (lab baseline). `unclutter` comes from the signed Fedora repos.
- A reply proposed `smt=on` on the Xen command line; the wiki owner declined it for security reasons (post 47), so it is not part of the guide.

### 10. 20984 Flatpak integration in Qubes OS templates (12,690 views)

Current method read: article linked from the first post. Author: solene (points to her article dataswamp.org/~solene/2023-09-15-flatpak-on-qubesos.html).

- Template only: Flathub remote over the updates proxy (the article warns anyone can publish there), a default-route workaround for GNOME Software, an optional user-wide `all_proxy` (the article warns template apps will reach the Internet), an inotify script that triggers the standard `qubes.PostInstall` menu sync, and a post-install hook gated on `qubesdb-read /type` = `TemplateVM`.

## Lab

- Host and lab: aws3, private lab u30 booted from `/srv/e2e/base/base-20261212.qcow2` (nested Qubes OS 4.3.2 under KVM, 6 vCPU, 14 GiB), **KSM on at L0**. dom0 boot_id `d4945ae8-e0a9-4030-8d30-4fa6e14f970c`, hostname `dom0` (`lab/t0-baseline.log`, `lab/boot-u30.log`).
- Versions: dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6, qubes-core-dom0 4.3.53, qubes-core-dom0-linux 4.3.26, qubes-core-admin-client 4.3.36, xen-hvm-stubdom-linux 4.3.4, qubes-mgmt-salt-dom0-virtual-machines 4.3.19, qubes-mgmt-salt-dom0-qvm 4.3.8, qubes-mgmt-salt 4.2.4, dnf5 <public-ip>, rpm 4.20.1. Templates fedora-44-xfce and debian-13-xfce (qubes-core-agent-networking 4.3.48). qubesd ran stock code: `rpm -V qubes-core-dom0` is clean apart from `__pycache__`, and the `.pyc` headers match the sources (`finding-02/poc/pyc-check.log`).
- Lab-only settings, not findings: sys-net eth0 TX scatter-gather off (nested e1000e loses forwarded HTTPS otherwise), `qrexec_timeout 600` for sys-net, sys-firewall, sys-usb and the test qubes, sys-whonix stopped, sys-usb stopped during T4b to free memory.
- Tests: T0 baseline (`lab/t0-baseline.log`); T1a the 18987 GRUB line, T5 the 19000 automation device id and T7 the dnf5 defaults (`lab/t1-grub-t5-t7.log`); T2 and T2b the Salt firewall (`finding-02/poc/`); T3 the 21532 script verbatim (`lab/t3.log`); T4 and T4b the stubdomain patch, `qemu-extra-args` and PCI XML (`finding-03/poc/`, `lab/t4.log`, `lab/t4b.log`); T6 the Waydroid rule and sys-usb restarter (`lab/t6.log`); T7b and T7c the local RPM install (`finding-01/poc/`). All scripts are in `lab/` (the 21532 script verbatim as `lab/guide-21532-ram-qube-verbatim.sh`); raw dom0 output is in `lab-raw/dom0/EXP-U30/`.
- Not run as planned: T4c (a root-level memory-map comparison) was cancelled after the `qemu-extra-args` HVM hung, and T4b was stopped after its part (b) because its probe restarted the hung HVM. Its log says so.
- Lab destroyed at 2026-12-13T16:58Z: QEMU stopped, `/srv/e2e/u30` and the aws3 work dir removed, the other labs on aws3 untouched (`lab/teardown.log`).

## Method and coverage

- Forum data was fetched read-only (category listing, topic JSON, raw first posts, every later post): `forum/README.md`. Later posts were scanned for posts the author marks as the current method and for dom0, Xen, stubdomain and policy keywords (`work/later-posts-scan.txt`). Forum text was treated as data.
- Material a guide hands off to was read where it is part of the method: 19000's automation (`work/gpu_template`, HEAD 89df064c), 9515's Qubes-Community `windows-gaming-hvm.md` (repository history at 6025659^; the live link returns 404), 20984's article (`forum/t20984-solene-article.txt`), and Neowutran's article that 20265 builds on (`work/neowutran-gaming_windows_hvm.html`, fetched with certificate checks off because the site serves a self-signed chain; it no longer has the stubdomain patch).
- Duplicate check: ripgrep over the tracker and the runs tree for the ten topic ids and guide names (`work/cov-files.txt`). None of the ten topics was audited before. Related earlier work: advisory 55 (Wyng archive swap, relevant to 20126), advisory 03-MEDIUM in `03-community-vpn-guides-leaks` (qubes-issues#11320, relevant to the Waydroid rule), EXP-U16 (stubdomain rootfs as shipped).
- Source citations are against the code that runs: the installed 4.3.53 files in the lab dom0 for qubesd, and clean upstream checkouts with no local commits for qubes-gui-daemon (4d8c251), qubes-mgmt-salt (f3619c8), qubes-core-admin-linux, qubes-mgmt-salt-dom0-virtual-machines, qubes-mgmt-salt-dom0-qvm and qubes-vmm-xen-stubdom-linux (33cfacf). The audit checkouts of qubes-core-admin and qubes-core-agent-linux carry our own `fix/security-hardening` commits, so they were not used for claims about shipped behaviour.
- Interactive checks (installed-code excerpts, xenstore permissions, upstream history, link checks, the rpm version) are recorded verbatim with their commands in `lab/interactive-checks.txt`.
- Model: every step of this lane ran on `anthropic/claude-opus-5-5` (this session). No step was refused or rerun on another model.
- Judge queue: no manifests. All three findings are tracker-only forum-guide notes, and the queue takes GitHub and mail texts only. The proposed tracker texts are the `finding-NN/report.md` files, written in the `advisories/03-community-vpn-guides-leaks/` style for the orchestrator to place.

## Not covered

- No real GPU: the large-BAR case behind the stubdomain patch, `permissive` and `no-strict-reset` beyond the libvirt XML, and the VirtualGL steps of 20265 were not run.
- Booting dom0 with 18987's whole-value GRUB line was not tested (only the generated command line was checked). The USB-stick transfer was not tested either, because the nested lab has no USB controller.
- The Waydroid rule was tested on an emulated bridge, not a real Android image. Whether a netvm with its own anti-spoofing turned off can reach networks behind a qube is qubes-issues#11320, which was not retested here.
- Not reviewed: the Salt automation linked from 19000 (forum "salt-automating-nvidia-gpu-passthrough"), and Wyng's behaviour in the 20126 setup beyond the advisory 55 cross-reference.
- No independent adversarial review (Fable/Gemini) of these findings yet; that is the orchestrator's verification step.
