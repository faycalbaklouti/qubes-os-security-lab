# Lane N4: qubes-builder-github and quBSD PR #14 recheck

AWS lane dir: `/srv/qubes-lab/runs/completion-20261212/N4-builder-github-qubsd/` (blobless clones, about 10 MB).

## 1. QubesOS/qubes-builder-github: retired for R4.3, no audit needed

This is the plugin for the old builder (qubes-builder v1, `Makefile.builder` / `builder.conf`). R4.2 and R4.3 are built with builderv2, and the GitHub integration for builderv2 is `QubesOS/qubes-builderv2-github`, which the audit already covers (`/srv/qubes-lab/repos/qubes-builderv2-github`, `4d5630ed`, 2026-11-06).

Evidence:

| Check | Result |
|---|---|
| `qubes-builder-github` `main` = `master` | `a48840cb18aa` (2023-09-14), last push 2023-09-14, 114 commits, no activity since |
| v1 command format (`lib/github-command-upload`) | `Upload <component> <sha> <release> current <dists> repo` |
| builderv2-github command format (`github-command.py:91-93`) | `Upload-component`, `Build-template`, `Upload-template` |
| Newest `QubesOS/updates-status` issue with v1 format | #4948 `gui-agent-linux v4.1.34 (r4.1)`, 2024-07-30 (R4.1 is EOL) |
| R4.2 / R4.3 updates-status issues | v2 format only, since #3049 (2022-10-06); e.g. #7100 `linux-kernel-612 v6.12.120-2 (r4.3)` 2026-12-10, #6754 (r4.2) 2026-06-26 |
| qubes-builder v1 `example-configs` | stops at `qubes-os-r4.2.conf`, no R4.3 config; last commit 2024-11-16 |
| builderv2-github ships its own `webhooks/` and `rpc-services/` | yes; it reuses the old install paths (`/usr/local/lib/qubes-builder-github`, `~/.config/qubes-builder-github/`), so the names overlap but the code is the v2 fork |

The deployed signed-command handler for R4.3 must parse `Upload-component`, which the v1 RPC service cannot do. So v1 is not what processes R4.3 commands. I stopped here as the lane instructed. Tier: public GitHub metadata plus source reading.

## 2. BawdyAnarchist/quBSD PR #14 after the qb-cmd rewrite

Upstream `main` is still `f433e66c89b8` (2026-12-11). PR head is `a89d5cc1a3b4` (fork branch `fix/host-eval-and-xephyr-clipboard`), with merge-base `f433e66`.

**Applies cleanly.** `git merge-tree --write-tree f433e66 a89d5cc` exits 0 (tree `0cd90dfa`). GitHub also reports `mergeable: true, mergeable_state: clean`.

**Covers the issue #13 paths in the rewritten code.** All six items from #13 are handled on top of the rewrite:

- The jail-controlled `_SHELL` from `query_cell_shell` is validated twice: in `query.sh`, and again in `_resolve_runtime_variables` before `_is_x11_app` and any `append _CMDS`.
- Every `append _CMDS` line in the new `compose_jail_commands` uses `_shquote`d `$_CMD`, quoted `$CELL`, `$_USER`, `$_COMPAT` and `$_SHELL`, a digits-only `$_socket` and an allow-listed `$_REDIRECT`. That includes the new `TRY` wrappers and the `daemon -t` title.
- The `exec.poststart` /compat loop, the `exec.created` resolvconf write, the `ops.sh` nosuid/noexec mount and the xephyr-xclip fix are unchanged by the rewrite and still apply.

**The rewrite adds no new eval path with jail-controlled data.** I reviewed the full range `7e92efc..f433e66` (common.sh, exception.sh, lifecycle.sh, query.sh, exec.prepare, qb-cmd).

- `TRY`, `query_jail_id` (from `jls`) and the `_socket` from jid+counter are host-derived.
- `life_await_xephyr_launch` uses `jexec`, so it runs inside the jail.
- The VNC port is a digits-only sed on a host runtime file.
- `CELL` from `query_xwin_cellname` comes from the host's own socat command line.
- `compose_vm_commands` uses only host-derived values.

**Two residual gaps remain, in the same class (jail-controlled data or code reaching host root).** Neither was introduced by the rewrite. Both predate it and neither is covered by #13 or #14.

1. **`.Xresources` check-then-use race (harness-verified).** The PR checks for a symlink when the command list is composed. `xrdb` opens the path later, after `life_await_xephyr_launch`. That function polls the jail's own `bspc` (`/usr/local/bin`, which `SCHG=sys` does not protect), so the jail controls the delay. A jail that swaps `~/.Xresources` for a symlink in that window makes host-root `xrdb` read a host file into the Xephyr `RESOURCE_MANAGER` property, and the jail can read that back with `xrdb -query`. Only `name: value`-style lines leak (e.g. `master.passwd` hashes). `-nocpp` stops `#include` but not this.
   - Harness: the real `compose_xresources_modifications` and `_shquote` from `a89d5cc` (sha256 of the extracted qb-cmd `205c38ba…`), run under dash with Xvfb on Linux. Output: `root:	$6$HOSTHASH_SHOULD_NOT_LEAK:...` read back by an X client. Control: a symlink that is already present at compose time is rejected, and nothing is composed.
   - Files: `xres-harness/run.sh`, `run.log`, `control-symlink-at-compose.sh`, `control.log`. Not run on FreeBSD.
   - Suggested fix: read the file inside the jail, e.g. `jexec -U "$_USER" "$CELL" cat ~/.Xresources | xrdb -nocpp -merge`.
2. **`_is_x11_app` runs jail binaries as unjailed host root through `chroot` (source reading only).** The code runs `chroot "$R_MNT" /bin/sh -s` (then `which`, `xargs`, `pkg`, `grep`), and in compat mode `chroot "$R_MNT/$_COMPAT" "$_SHELL" -s`. Since the rewrite, `main` always starts the cell first. So this runs on the live, jail-writable root of a running jail every time `qb-cmd <jail> <cmd>` is used without `-y/-w/-W/-H`.
   - With `SCHG=none` (the shipped example config sets this for `disp3`, `0gui`, `0net` and `0serv`), jail root can simply replace `/bin/sh`.
   - With the default `SCHG=sys` + `SECLVL=1`, `/var` is not flagged. FreeBSD rtld (`libexec/rtld-elf/rtld.c` at `ed059dbf`, `gethints()` / `find_library` around lines 2052-2061) reads `/var/run/ld-elf.so.hints` with no ownership check and searches the hint dirs before `/lib:/usr/lib`. So jail root can plant a hints file that makes the host-root `/bin/sh` load a jail-supplied `libc.so.7`.
   - Unjailed root in a chroot can then escape, e.g. by mounting or loading kernel modules.
   - Same class as #13 item 1. Present at `7e92efc` too (old `qb-cmd:91,98`).
   - Not verified on FreeBSD. It needs a live FreeBSD/quBSD test before it is reported.
   - Suggested fix: since the cell is now always running, probe with `jexec -l -U root "$CELL" /bin/sh -s` instead of `chroot`, and keep `chroot` only for the trusted ROOTENV fallback.

## Outputs
- `SUMMARY.md`, `results.json` (this lane dir)
- `qb-cmd.pr14` (PR head file used by the harness), `xres-harness/`
- Clones: `qubes-builder-github/`, `qubsd/` (with local ref `pr14`)

Nothing posted; read-only toward GitHub.
