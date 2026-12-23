# Bug-Class Sweep Checklist: Q44-S-0031

Target chunk: `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:1-11` (`tree: r44`, `class: S`, 1 function `<script-main>`).

## a. C memory & integer safety
- Checked: `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:1-11`.
- Result: Clean (POSIX `/bin/sh` script, no C code, buffers, allocations, or integer math). Line 10 uses a literal format string (`printf '%s\n'`).

## b. Shared memory & double-fetch
- Checked: `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:1-11` and caller `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:1-11`.
- Result: Clean. The script does not access vchan, Xen grant rings, X11 SHM, QubesDB, or XenStore.
- Benign local race noted (non-security): Between `qvm_bookmark.sh:9` (`! test -e "$created" || exit 0`) and `qvm_bookmark.sh:11` (`touch -- "$created"`), concurrent first-time `qubes.Filecopy` executions could append duplicate `file://$HOME/QubesIncoming` lines to `~/.config/gtk-3.0/bookmarks`. Under Qubes OS defaults `qubes.Filecopy` is `ask`, and even under a custom `allow` policy the window closes permanently as soon as the first `touch` creates `$created`.

## c. Path, filename & filesystem safety
- Checked: `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:3-11`, `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:28-55`, and `qubes-core-qrexec/agent/qrexec-agent.c:201-313`.
- Result: Clean.
  - `incoming_dir="$HOME/QubesIncoming"` (line 3) is only formatted as a string on line 10; the script never creates, traverses, reads, or dereferences `~/QubesIncoming`.
  - `dir="$HOME/.config/gtk-3.0"` (line 6) is rooted in the target VM user's own `HOME` directory (`pw->pw_dir` from `qrexec-agent.c:263` or target user session `environ` in `qrexec-fork-server.c:50`).
  - Line 7 (`test -d "$dir" || exit 0`) exits cleanly if `HOME` is unset/empty (`/.config/gtk-3.0` does not exist) or if GTK has not created `~/.config/gtk-3.0`.
  - Peer files copied via `qubes.Filecopy` are unpacked strictly inside `~/QubesIncoming/<source_vm>/` under `chroot` by `qfile-unpacker` after `qvm_bookmark.sh` finishes; an untrusted peer cannot place files or symlinks inside `~/.config/gtk-3.0`.
  - Line 9 (`! test -e "$created" || exit 0`) would treat a broken local symlink as non-existent, but `~/.config/gtk-3.0` is writable only by the same local user inside the target VM (no trust boundary).

## d. Protocol framing & escaping
- Checked: `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:10` and `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:4`.
- Result: Clean. `qubes.Filecopy:4` redirects `stdin`, `stdout`, and `stderr` to `/dev/null`, so no cross-qube protocol bytes enter or leave `qvm_bookmark.sh`. Line 10 uses `printf '%s\n'` with a static format string and double-quoted `"file://$incoming_dir"`, preventing backslash interpretation or option confusion.
- Non-security local note: `file://$incoming_dir` is not RFC 3986 percent-encoded; if a local user's `$HOME` contained spaces or URI metacharacters, the GTK bookmark entry would be malformed. Under Qubes OS defaults `$HOME` is `/home/user` and is never peer-controlled.

## e. Command & option injection (Shell/C/Python)
- Checked: `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:1-11`, `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:1-11`, and `qubes-core-qrexec/libqrexec/exec.c:120-210`.
- Result: Clean.
  - `qubes.Filecopy:4` passes zero arguments (`argv`) to `/usr/lib/qubes/qvm_bookmark.sh`.
  - None of the qrexec-injected environment variables (`QREXEC_REMOTE_DOMAIN`, `QREXEC_SERVICE_FULL_NAME`, `QREXEC_SERVICE_ARGUMENT`, `QREXEC_REQUESTED_TARGET*`) are read by `qvm_bookmark.sh`.
  - All variable expansions in `qvm_bookmark.sh` (`"$HOME/QubesIncoming"`, `"$HOME/.config/gtk-3.0"`, `"$dir"`, `"$dir/$bookmark_created_basename"`, `"$created"`, `"file://$incoming_dir"`, `"$dir"/bookmarks`) are double-quoted; no word splitting, glob expansion, `eval`, or command substitution occurs.
  - POSIX 2-argument `test -d "$dir"` (line 7) and `test -e "$created"` (line 9) treat the second argument unambiguously as a pathname even if it starts with `-`. Line 11 explicitly passes `--` (`touch -- "$created"`).

## f. Policy, authorization & state machine
- Checked: `qubes-core-admin/qubes-rpc-policy/90-default.policy:31`, `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:1-11`, `qubes-core-agent-linux/qubes-rpc/Makefile:46-112`, `qubes-core-agent-linux/qubes-rpc/bookmark/Makefile:1-7`, `qubes-core-agent-linux/rpm_spec/core-agent.spec.in:272-320,527,1128-1129`, `qubes-core-agent-linux/archlinux/PKGBUILD.in:243-249`, and `qubes-core-agent-linux/debian/{control,rules,qubes-core-agent-bookmarks.install}`.
- Result: Clean.
  - Default policy is `qubes.Filecopy * @anyvm @anyvm ask` (`@anyvm` excludes `dom0`).
  - `qubes.Filecopy` has no `.config` with `force-user='root'`, and `/usr/lib/qubes/qvm_bookmark.sh` is installed mode `0755` (non-SUID) in guest VMs only (never in dom0).
  - Although `qubes.Filecopy:2-5` invokes `qvm_bookmark.sh` before validating `$1` (lines 6-10), `qvm_bookmark.sh` performs at most a single idempotent local bookmark append with no peer data.
  - Out-of-chunk packaging observation (non-security): RPM (`core-agent.spec.in:527,1129`) and Arch (`PKGBUILD.in:249`) build and install `/usr/lib/qubes/qvm_bookmark.sh`, whereas `debian/rules` omits `make -C qubes-rpc/bookmark install` and `debian/qubes-core-agent-bookmarks.install` differs in name from `Package: qubes-core-agent-bookmark` (`debian/control:94`).

## g. Network & firewall
- Checked: `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:1-11`.
- Result: Clean (not applicable; no network sockets, interfaces, DNS, or firewall rules).

## h. Error paths & resource exhaustion
- Checked: `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:7-11` and `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:2-5`.
- Result: Clean.
  - No loops, recursion, network/vchan reads, or unbounded disk/memory/FD usage.
  - `qubes.Filecopy` does not run with `set -e` and ignores the exit code of `qvm_bookmark.sh`, so a failure in `qvm_bookmark.sh` cannot break `qfile-unpacker`.
  - Non-security local note: Line 10 (`printf ... >> "$dir"/bookmarks`) does not check exit status before line 11 (`touch -- "$created"`), so a failed write (e.g., ENOSPC or read-only `bookmarks`) could still create the marker file if `$dir` is writable.

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, `r43` comparison tree, and `qubesidx.py` (`callers`, `callees`, `similar`, `query`).
- Result: Clean.
  - `history.tsv` has no QSB, advisory, or audit finding targeting `qvm_bookmark.sh` or `qvm_nautilus_bookmark.sh` (`QSB-014` covers `qfile-unpacker.c` / `unpack.c` races; `AUDIT:exp-u53-2026-12-14` covers Split Browser bookmarks, unrelated).
  - `ref/tracker/verification/adversarial-review/third-pass/h04-rpc-filecopy-result.json:77` only lists `bookmark/qvm_bookmark.sh` in its reviewed file inventory with no finding.
  - `r43` comparison: `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh` is absent in `r43`; `r43` ships its predecessor `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_nautilus_bookmark.sh:1-6`, which hardcoded `/home/user/QubesIncoming`, used `echo` and `~`, lacked `test -d "$dir" || exit 0`, and lacked `--` on `touch`. `r44`'s `qvm_bookmark.sh` addresses all four.
  - Cross-repo `qubesidx.py` checks (`similar r44:qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:<script-main>` and `query`) surfaced no sibling GTK bookmark helper scripts elsewhere in `r44`.
