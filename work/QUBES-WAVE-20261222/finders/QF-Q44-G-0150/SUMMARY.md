# Audit Summary: Q44-G-0150

- **Chunk:** `Q44-G-0150` (`tree: r44`, `class: G`, `priority: G10 core-agent-linux`, 6 files, 647 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0150 LEDGER.tsv` -> `OK Q44-G-0150 rows=16` (exit 0)

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions | 16 |
| `clean` | 13 |
| `lead` | 3 |
| `unreachable` | 0 |
| `not-built` | 0 |

Functions marked `lead` in `LEDGER.tsv`:
1. `qubes-core-agent-linux/qubes-rpc/gui-fatal.c:produce_message` (16-52)
2. `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:is_mounted` (103-117)
3. `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:main` (119-330)

## Leads by Confidence

### High confidence (3)
- **LEAD Q44-G-0150-01** (`qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:232`): Cross-qube concurrent filecopy detached-mount race (`open`/`openat("..")` before `flock()`) bypasses QSB-014 bind-mount protection on `r44`, leaks outside-chroot `incoming_dir_parent_fd` into the chrooted child, anchors `chroot(".")` beneath the bind mount, and silently drops `MS_NODEV|MS_NOEXEC|MS_NOSUID` on single-call `MS_BIND`. (Concurrent detached-mount race and ignored `MS_BIND` flags are new; leaked parent FDs and `chdir`-before-`mount` were partially patched in tracker `ADV:41-MEDIUM`/`S6-01`, not yet merged upstream.)
- **LEAD Q44-G-0150-02** (`qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:247`): SUID-root (`4755`) `qfile-unpacker` (including SELinux-unconfined `/usr/bin/qfile-unpacker`) on `r44` allows zero-race arbitrary mountpoint `umount2(..., MNT_DETACH)` and TOCTOU two-lookup symlink-swap arbitrary bind mounts via `mount(incoming_dir_abs_path, incoming_dir_abs_path, ..., MS_BIND, ...)` (plus unvalidated `QREXEC_REMOTE_DOMAIN` traversal). Breaks intra-VM root/user separation where passwordless-root is removed. (Partially covered in tracker `ADV:41-MEDIUM`/`S6-01`, not yet merged upstream; two-lookup `mount(abs_path, abs_path)` symlink-swap LPE mechanism is newly documented.)
- **LEAD Q44-G-0150-03** (`qubes-core-agent-linux/qubes-rpc/gui-fatal.c:45`): Untrusted receiver qube's `last_filename` (via `pack.c:wait_for_result` -> `qfile_gui_fatal` when `PROGRESS_TYPE=gui` under `qvm-copy-to-vm.gnome`/`.kde`) injects Pango markup (missing `--no-markup` in `zenity`, line 45) and Qt RichText HTML (`kdialog --sorry`, line 46), including single-quoted `<a href='...'>` hyperlinks that survive `sanitize_remote_filename`. Affects both `r43` and `r44`. (`zenity --no-markup` was patched in tracker `ADV:12-LOW`, not yet upstream; `kdialog --sorry` Qt RichText HTML injection is new and unpatched even in tracker.)

### Medium confidence (0)
- None.

### Low confidence (0)
- None.
