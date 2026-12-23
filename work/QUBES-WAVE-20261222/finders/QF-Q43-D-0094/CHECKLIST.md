# Bug-Class Sweep Checklist — Chunk Q43-D-0094

- **Chunk:** `Q43-D-0094` (`tree: r43`, `class: R43D`, 6 lines, 1 function)
- **File:** `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_nautilus_bookmark.sh:1-6` (`<script-main>` lines `2-6`)
- **Sole caller:** `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:2-5`

## a. C memory & integer safety
- **Checked:** `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_nautilus_bookmark.sh:1-6`
- **Result:** Clean (not applicable). The chunk consists solely of a 6-line POSIX `/bin/sh` script with no C, native binaries, memory allocations, buffer handling, or integer arithmetic.

## b. Shared memory & double-fetch (TOCTOU)
- **Checked:** `qvm_nautilus_bookmark.sh:2-5` (`if [ ! -e ~/.config/gtk-3.0/qubes-incoming-bookmark-created ]` followed by `>> ~/.config/gtk-3.0/bookmarks` and `touch ~/.config/gtk-3.0/qubes-incoming-bookmark-created`).
- **Result:** Clean for security. No vchan/Xen grant rings, X11 SHM, QubesDB, or XenStore reads exist in this script. There is a minor non-atomic check-then-create window between line 2 and line 5: if a non-default `allow` policy permitted concurrent `qubes.Filecopy` calls before the sentinel file was created, overlapping runs could append a few duplicate 32-byte `file:///home/user/QubesIncoming` lines to `~/.config/gtk-3.0/bookmarks` until the first `touch` completes. Once created, the sentinel suppresses all further writes, so this does not allow persistent DoS or disk exhaustion.

## c. Path, filename & filesystem safety
- **Checked:** `qvm_nautilus_bookmark.sh:2,4,5`; caller `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:2-11`; `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:199-227`; `qubes-core-agent-linux/qubes-rpc/nautilus/Makefile:10`.
- **Result:** Clean for security.
  - All accessed paths (`~/.config/gtk-3.0/qubes-incoming-bookmark-created` and `~/.config/gtk-3.0/bookmarks`) live inside the victim VM user's own home directory, where `HOME` comes from the local PAM/login session (`qubes-core-qrexec/agent/qrexec-agent.c:263`, `qubes-core-qrexec/agent/qrexec-fork-server.c:41`) and is not attacker-controlled.
  - Installed mode is `0755` (non-setuid, `qubes-rpc/nautilus/Makefile:10`); runs as the target VM's unprivileged `user`.
  - Files transferred via `qubes.Filecopy` are unpacked inside a bind-mounted `chroot` at `~/QubesIncoming/<QREXEC_REMOTE_DOMAIN>` (`qfile-unpacker.c:199-227`), so a peer qube cannot plant symlinks, hardlinks, or files in `~/.config/gtk-3.0/`. Any symlink manipulation inside `~/.config/gtk-3.0/` requires local code execution as the victim user (intra-VM, outside Qubes threat model).
  - Minor non-security functional defects (both already addressed in `r44`'s `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:3,7,10`): line 4 hardcodes `file:///home/user/QubesIncoming` instead of `file://$HOME/QubesIncoming`, and lines 4-5 do not check `test -d ~/.config/gtk-3.0` before attempting the append and `touch`.

## d. Protocol framing & escaping
- **Checked:** `qvm_nautilus_bookmark.sh:4` (`echo "file:///home/user/QubesIncoming" >> ~/.config/gtk-3.0/bookmarks`).
- **Result:** Clean. The output is a static ASCII literal with no variable interpolation, backslashes, leading `-`, CR/LF/NUL injection, or protocol-controlled data.

## e. Command & option injection (Shell/C/Python)
- **Checked:** `qvm_nautilus_bookmark.sh:1-6`; `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:2-5`; `qubes-core-qrexec/libqrexec/exec.c:140-217`.
- **Result:** Clean.
  - `qubes.Filecopy:4` invokes `/usr/lib/qubes/qvm_nautilus_bookmark.sh >/dev/null 2>&1 </dev/null` with zero arguments and null stdio.
  - Although `exec_qubes_rpc2` (`libqrexec/exec.c:140-217`) exports `QREXEC_SERVICE_FULL_NAME`, `QREXEC_REMOTE_DOMAIN`, `QREXEC_REQUESTED_TARGET_TYPE`, `QREXEC_REQUESTED_TARGET`/`QREXEC_REQUESTED_TARGET_KEYWORD`, and `QREXEC_SERVICE_ARGUMENT`, `qvm_nautilus_bookmark.sh` never references any positional parameter or `QREXEC_*` variable.
  - POSIX tilde expansion (`~`) is immune to field splitting and pathname (glob) expansion. `touch` at line 5 lacks a `--` terminator (added in `r44` at `qvm_bookmark.sh:11`), but `HOME` is set locally from `pw->pw_dir` (always starting with `/`, never attacker-controlled).
  - Non-interactive `#!/bin/sh` does not execute `ENV` or `BASH_ENV`, and remote peers cannot inject arbitrary environment variables through qrexec.

## f. Policy, authorization & state machine
- **Checked:** `qubes-core-admin/qubes-rpc-policy/90-default.policy:31`; `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:1-11`; `qubes-core-agent-linux/rpm_spec/core-agent.spec.in:1111`; `qubes-core-agent-linux/debian/qubes-core-agent-nautilus.install:2`; `qubes-core-agent-linux/archlinux/PKGBUILD.in:257-270`.
- **Result:** Clean.
  - VM-only package (`qubes-core-agent-nautilus` / `qubes-vm-nautilus`); never installed or invoked in `dom0`.
  - Default qrexec policy (`90-default.policy:31`) sets `qubes.Filecopy * @anyvm @anyvm ask`, requiring interactive user confirmation per call.
  - Note: in caller `qubes.Filecopy:2-10` (outside this chunk), `qvm_nautilus_bookmark.sh` runs before `case $1 in` validates the service argument (`''` or `allow-all-names`). Even if an `allow` policy permitted an unexpected argument, `qvm_nautilus_bookmark.sh` ignores `$1` and performs only its fixed one-time bookmark check/write.

## g. Network & firewall
- **Checked:** `qvm_nautilus_bookmark.sh:1-6`.
- **Result:** Clean (not applicable). No network, routing, nftables/iptables, DNS, or proxy logic exists in this chunk.

## h. Error paths & resource exhaustion
- **Checked:** `qvm_nautilus_bookmark.sh:2-6`; `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:2-5`.
- **Result:** Clean.
  - If `~/.config/gtk-3.0` does not exist, line 4 (`>>`) and line 5 (`touch`) fail with `ENOENT`, stderr is discarded by `qubes.Filecopy:4` (`>/dev/null 2>&1`), no files are created, and `qubes.Filecopy` (no `set -e`) proceeds to `qfile-unpacker`.
  - Once `~/.config/gtk-3.0/qubes-incoming-bookmark-created` exists, every subsequent invocation performs a single `stat` check (`[ ! -e ... ]`) and exits immediately. No locks, persistent file descriptors, or unbounded memory/CPU/disk growth can be triggered across a trust boundary.

## i. Historical QSB, duplicate & cross-repo variant check
- **Checked:**
  - `/srv/lanes/qubeswave/history.tsv`: No historical QSB, advisory, or audit entry targets `qvm_nautilus_bookmark.sh` or GTK bookmark creation (related `qubes.Filecopy` bulletins `QSB-014`, `QSB-118`, `QSB-119` cover `qfile-unpacker`/`pack.c`/`gui-fatal.c`/`qvm-open-in-vm`; `AUDIT:exp-u53-2026-12-14` covers Split Browser bookmarks).
  - `/srv/lanes/qubeswave/ref/tracker/`: No mention of `qvm_nautilus_bookmark.sh` (only `qubes-app-linux-img-converter` Nautilus scripts in `audit/tcb/historical-qsb-gap-components.md`).
  - `r44` comparison (`/srv/lanes/qubeswave/r43-delta.tsv:316` and `/srv/lanes/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:1-11`): `qvm_nautilus_bookmark.sh` was removed in `r44` and replaced by `qubes-rpc/bookmark/qvm_bookmark.sh`, which uses `$HOME/QubesIncoming`, checks `test -d "$dir" || exit 0`, uses `printf '%s\n'`, and adds `--` to `touch`.
  - `qubesidx.py similar r43:qubes-core-agent-linux/qubes-rpc/nautilus/qvm_nautilus_bookmark.sh:<script-main>` and `qubesidx.py query "shell script append config bookmark touch sentinel file home directory"`: top cross-tree match is `r44:qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:<script-main>` (score `0.7594`); no unpatched security variant identified in this chunk.
