# Bug-Class Sweep Checklist: Q44-S-0026

Chunk `Q44-S-0026` (`r44`, class `S`, 4 lines, 2 functions):
- `qubes-core-agent-linux/config-overrides/profile.d_qt_x11_no_mitshm.sh:1-2` (`export QT_X11_NO_MITSHM=1`)
- `qubes-core-agent-linux/config-overrides/profile.d_qubes_disable_lesspipe.sh:1-2` (`unset LESSOPEN LESSCLOSE`)

## a. C memory & integer safety
- **Checked:** `qubes-core-agent-linux/config-overrides/profile.d_qt_x11_no_mitshm.sh:1-2`, `qubes-core-agent-linux/config-overrides/profile.d_qubes_disable_lesspipe.sh:1-2`.
- **Result:** Clean. Both files are 2-line POSIX shell scripts sourced from `/etc/profile.d/`; there is no C code, memory allocation, buffer indexing, integer arithmetic, format string, or vchan/socket I/O in this chunk.

## b. Shared memory & double-fetch
- **Checked:** `qubes-core-agent-linux/config-overrides/profile.d_qt_x11_no_mitshm.sh:1-2`, paired `qubes-core-agent-linux/config-overrides/sudoers.d_qt_x11_no_mitshm:1-2`, and `qubes-core-agent-linux/config-overrides/profile.d_qubes_disable_lesspipe.sh:1-2`.
- **Result:** Clean. `QT_X11_NO_MITSHM=1` only tells Qt GUI clients inside the guest VM not to use the local X11 MIT-SHM extension to prevent rendering errors against the guest Xorg server. It does not mediate Xen grant rings or GuiVM shared memory (`qubes-gui-daemon/shmoverride/shmoverride.c`), and a compromised guest already controls its own environment. Neither script reads shared memory, QubesDB, or XenStore, so no double-fetch or TOCTOU is possible.

## c. Path, filename & filesystem safety
- **Checked:** `qubes-core-agent-linux/config-overrides/profile.d_qt_x11_no_mitshm.sh:1-2`, `qubes-core-agent-linux/config-overrides/profile.d_qubes_disable_lesspipe.sh:1-2`, `qubes-core-agent-linux/config-overrides/Makefile:9-10`, `qubes-core-agent-linux/rpm_spec/core-agent.spec.in:514,992-993`, `qubes-core-agent-linux/debian/rules:21`, and `qubes-core-agent-linux/debian/qubes-core-agent.install:11-12`.
- **Result:** Clean. Neither script touches paths, filenames, temporary files, symlinks, or permissions at runtime. Both are installed root-owned with mode `0644` under `/etc/profile.d/` (`qt_x11_no_mitshm.sh` and `zqubes_disable_lesspipe.sh`), preventing non-root modification.

## d. Protocol framing & escaping
- **Checked:** `qubes-core-agent-linux/config-overrides/profile.d_qt_x11_no_mitshm.sh:1-2`, `qubes-core-agent-linux/config-overrides/profile.d_qubes_disable_lesspipe.sh:1-2`.
- **Result:** Clean. Neither script parses, escapes, frames, or forwards protocol data, filenames, X11 properties, desktop files, regexes, or globs.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Exact bytes of `profile.d_qt_x11_no_mitshm.sh:1-2` (88 bytes, ASCII, LF-terminated) and `profile.d_qubes_disable_lesspipe.sh:1-2` (83 bytes, ASCII, LF-terminated), plus profile-sourcing callers (`qubes-core-qrexec/libqrexec/exec.c:178-213`, `qubes-core-qrexec/agent/qrexec-agent.c:309-316`, `qubes-core-agent-linux/qubes-rpc/qubes.GetAppmenus:9-13`) and template inventories in `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__templates__debian-minimal-gnome-comparison/inventory/`.
- **Result:** Clean. Both scripts execute a single POSIX shell builtin (`export QT_X11_NO_MITSHM=1` and `unset LESSOPEN LESSCLOSE`) with literal tokens only: no variable expansion, word splitting, globbing, command substitution, external commands, option injection, or environment variable smuggling. For `profile.d_qubes_disable_lesspipe.sh`, installation as `/etc/profile.d/zqubes_disable_lesspipe.sh` sorts lexicographically after Fedora's `/etc/profile.d/less.sh` in both `/etc/profile` and `/etc/bashrc`, and default Qubes Fedora/Debian templates ship `bash`/`dash` (no `csh`/`tcsh`); Debian does not ship `/etc/profile.d/less.sh` or enable `lesspipe` by default. (Note outside Qubes defaults and outside this chunk: `qubes-core-agent-linux/archlinux/PKGBUILD.in:111-117` does not invoke `make -C config-overrides install`, affecting only the community Arch template where Arch `less` does not enable `lesspipe` by default.)

## f. Policy, authorization & state machine
- **Checked:** `qubes-core-agent-linux/config-overrides/profile.d_qt_x11_no_mitshm.sh:1-2`, `qubes-core-agent-linux/config-overrides/profile.d_qubes_disable_lesspipe.sh:1-2`, and paired `config-overrides/sudoers.d_qt_x11_no_mitshm:1-2`.
- **Result:** Clean. Neither script participates in qrexec policy evaluation, `qubesd` authorization, DispVM/GuiVM state transitions, or cross-domain privilege checks. Preserving `QT_X11_NO_MITSHM` across intra-VM `sudo` (in `sudoers.d_qt_x11_no_mitshm`, outside this chunk) only passes a boolean Qt rendering flag within the same VM.

## g. Network & firewall
- **Checked:** `qubes-core-agent-linux/config-overrides/profile.d_qt_x11_no_mitshm.sh:1-2`, `qubes-core-agent-linux/config-overrides/profile.d_qubes_disable_lesspipe.sh:1-2`.
- **Result:** Clean. Neither script touches interfaces, nftables, conntrack, routing, DNS, or proxies.

## h. Error paths & resource exhaustion
- **Checked:** `qubes-core-agent-linux/config-overrides/profile.d_qt_x11_no_mitshm.sh:2`, `qubes-core-agent-linux/config-overrides/profile.d_qubes_disable_lesspipe.sh:2`, and `qubes-core-qrexec/libqrexec/exec.c:188-192`.
- **Result:** Clean. Both builtins execute in O(1) time with constant memory and allocate no file descriptors, locks, or grants. Even if an intra-VM process previously marked one of the variables `readonly`, `/etc/profile` sourcing in `libqrexec/exec.c:188-192` intentionally runs without `set -e` during startup-file loading, and modifying shell variables inside a VM is intra-VM only.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/r43-delta.tsv:273-274`, `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/config-overrides/profile.d_{qt_x11_no_mitshm,qubes_disable_lesspipe}.sh`, `/srv/lanes/qubeswave/ref/tracker/`, and `qubesidx.py` (`callers`, `callees`, `similar`, `query`).
- **Result:** Clean. No historical QSB or tracker advisory reports a defect in either file; `profile.d_qubes_disable_lesspipe.sh` is itself a hardening mitigation introduced in `qubes-core-agent` 4.1.27 (`debian/changelog:1472`) alongside dom0's `disable-lesspipe.sh` (`/etc/profile.d/zz-disable-lesspipe.sh` in `qubes-core-admin-linux`). Both files are byte-for-byte identical between `r44` and `r43`. Cross-repo `qubesidx.py` similarity and semantic searches found no vulnerable sibling variants.
