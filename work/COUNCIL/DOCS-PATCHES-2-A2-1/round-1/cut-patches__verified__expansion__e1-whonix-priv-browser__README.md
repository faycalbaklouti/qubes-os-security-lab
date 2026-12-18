# Whonix 18 and Kicksecure: seven fixes inside one qube for privileged helpers, Tor Browser tools and `bindp`

 Three root helpers act on paths the user controls.  Two small tools crash or accept unchecked arguments. Every package here is installed by default in `sys-whonix`, `anon-whonix` or both.

None of the seven crosses a qube boundary, so they sit outside the Qubes security bulletin bar, in [advisory 51](../../../../advisories/02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md) (`0` QSBs). They were tested in containers and with sanitizers only, not in a live Qubes qube.

## The patches

| Patch | What it fixes |
|---|---|
| [setup-wizard-dist.patch](setup-wizard-dist.patch) | Root writes to a world-writable status directory without the sticky bit |
| [tb-starter.patch](tb-starter.patch) | A root mount helper follows paths the user can swap and reverses the `noexec` test |
| [tb-updater.patch](tb-updater.patch) | The updater hands a root-created stash directory to its sandbox account and unmounts a path that can be a symlink |
| [tor-control-panel.patch](tor-control-panel.patch) | The `tcp-write-torrc` helper writes a torrc that failed validation, and the torrc parser mishandles some characters |
| [open-link-confirmation.patch](open-link-confirmation.patch) | The link preview can be empty, so confirmation is skipped or shows a blank URL |
| [bindp.patch](bindp.patch) | The `LD_PRELOAD` library writes into a read-only address, lacks bounds checks and can skip its setup |
| [msgcollector.patch](msgcollector.patch) | Five functions build paths from unchecked arguments, allowing `../` traversal |

## Where they were sent

All seven went to the Whonix and Kicksecure lead developer in an OpenPGP-encrypted mail on 10 December 2026, with the self-check and mitigation for `setup-wizard-dist` in [WORKAROUNDS.md, section 19](../../../../advisories/WORKAROUNDS.md#19-whonix-18--kicksecure-intra-qube-status-files-directory-permissions-setup-wizard-dist).

Only the `tor-control-panel` fix went to GitHub, as issue [Kicksecure/tor-control-panel#6](https://github.com/Kicksecure/tor-control-panel/issues/6) with pull request [#7](https://github.com/Kicksecure/tor-control-panel/pull/7). This audit closed both on 16 December 2026, because an earlier pull request by another contributor, `org-ai-assisted/tor-control-panel#18` (opened on 28 November), fixes the same three bugs with a more general design. A later fix for the same helper is patch `14` in [`final-completion-20261212`](../../final-completion-20261212/README.md). The other six items weren't filed as public issues. Advisory 51 keeps the current state.

## How they were tested

Each file applies with `git am --whitespace=error` onto the upstream `origin/HEAD` of 9 December 2026, as recorded in the [manifest of upstream heads](../../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json). Each regression test failed before the patch and passed after. The tests ran in an offline Debian 13 (Trixie) container with `privleapd`, `dpkg-buildpackage`, GCC and Clang, built with `-Wall -Wextra -Werror -fsanitize=address,undefined`.

Two reviews from different model families passed all seven in round 3 (`7/7 PASS`).

<details>
<summary>Review records</summary>

[`anthropic/claude-fable-5-2`](../../../../verification/verified-patches/expansion/reviews/fable-5-2-e1-whonix-priv-browser-review.md) and [`google/gemini-4-carbon`](../../../../verification/verified-patches/expansion/reviews/gemini-4-carbon-e1-whonix-priv-browser-review.md).

</details>

<details>
<summary>Base commit, installed version and changes by patch</summary>

Installed versions come from the lab's Qubes 4.3.2 qubes.

### `setup-wizard-dist.patch`

`Kicksecure/setup-wizard-dist` at `4aaa572d68a2`. Default in `sys-whonix` and `anon-whonix` (`3:13.4-1`).

`/var/cache/setup-dist/status-files` was created `0777` without the sticky bit `+t`, which bypasses `fs.protected_symlinks=1` when root writes `setup-dist.done` through `privleap`. The patch sets `root:root` `1777` in `postinst` and adds `usr/lib/tmpfiles.d/setup-wizard-dist.conf` (`1777`), so existing Qubes AppVMs with `/rw/bind-dirs/var/cache/setup-dist` also migrate on boot.

### `tb-starter.patch`

`Kicksecure/tb-starter` at `407b1334d558`. Default in `anon-whonix` (`3:18.8-1`).

`/usr/libexec/tb-starter/remount-exec` is a root `privleap` / `sudo` helper for when `/home` is mounted `noexec`, which is not the default. It passed a pathname or `/proc/self/fd/N` to `/usr/bin/mount`, and `libmount` canonicalized it back to `/home/user/.tb`, so it lost `14/20` symlink races. `check_noexec_do()` also had inverted `noexec` detection and a `head -n1` lookup of stacked mounts. The patch uses `python3 -I -Bu` isolated mode with `O_DIRECTORY|O_NOFOLLOW` and `ctypes` `open_tree` / `mount_setattr` / `move_mount` (`AT_EMPTY_PATH`, `0/20` in the `renameat2` race, `MOUNT_ATTR_RDONLY` preserved), and `findmnt | tail -n1`.

### `tb-updater.patch`

`Kicksecure/tb-updater` at `8616b1fbbd6e`. Default in `anon-whonix` (`3:46.9-1`). The root stage runs at package install, inside the TemplateVM.

`sandbox-update-torbrowser` ran `chown` on `/var/lib/tb-updater/resume-stash` to `tb-updater` (a `chmod 0700` symlink race) and ran `umount` on `wl_sock`, which can be a symlink. The patch enforces `0755 root:root` through `tmpfiles.d` and a startup `ensure_stash_dir`, uses a non-recursive leaf `chown --no-dereference`, and calls `umount2(..., UMOUNT_NOFOLLOW)` from `python3 -I -Bu`. Tests passed: `4/4` upstream resume and `6/6` `unit_test`.

### `tor-control-panel.patch`

`Kicksecure/tor-control-panel` at `1c65cc0f0bb1` (`1:8.9-1`). Default in `sys-whonix` (`1:8.3-1` installed; `tcp-write-torrc` was added in `1:8.9-1`).

The root `privleap` helper `tcp-write-torrc` passed an unsupported `--` to `unicode-show` and omitted `exit 1` when the `unicode-show` or `tcp-validate-torrc` check failed. `tcpl_parse_torrc()` split on a bare `<CR>` (`\r`), rejected `\t`, and cleared the bridge state before validating the transport. The patch enforces `exit 1`, rejects `<CR>` with `newline=""`, validates against `tcpl_bridge_transport_dict`, and trims trailing spaces on custom bridges. No Tor command-execution impact was demonstrated.

### `open-link-confirmation.patch`

`Kicksecure/open-link-confirmation` at `064fb33cfbbf`. Default in `sys-whonix` and `anon-whonix` (`3:8.6-1`).

Leading newlines (`>=128` bytes) emptied the 128-character sanitized preview. On Kicksecure that skipped confirmation (`skip_open_link_confirmation=1`), and on Whonix-Workstation it showed a blank URL. `<` or `<!--` made `sanitize-string`'s `HTMLParser` strip trailing URLs from the preview. The patch checks for a non-empty raw argument, trims leading whitespace and replaces `<` and `>` with `_` in the preview.

### `bindp.patch`

`Kicksecure/bindp` at `138e5d848a08`. Default in `sys-whonix` and `anon-whonix` (`3:4.8-1`).

The C `LD_PRELOAD` library `bindp.so` changed a `const struct sockaddr_in *` in place (`SIGSEGV` on `.rodata`, and a thread race on a static buffer), had no `NULL`, alignment or `sl < sizeof(struct sockaddr_in)` bounds checks, skipped `pthread_once` when called from a glibc `DT_NEEDED` constructor, and clobbered `errno` on `AF_UNIX` sockets. The minimal fix keeps the upstream formatting and `AF_INET6` `REUSE_ADDR` / `REUSE_PORT`, and builds with GCC and Clang `-Wall -Wextra -Werror -fsanitize=address,undefined` (`0` warnings; Clang `-Wpedantic` is clean too). No security impact demonstrated.

### `msgcollector.patch`

`Kicksecure/msgcollector` at `1bce9db1eaca`. Default in `sys-whonix` and `anon-whonix` (`3:17.3-1`).

`forget()`, `forgetwaitcli()`, `return_status()` and `collector()` (`--progressbartitlex`) skipped the `msgcollector_check` validation of `--identifier` and `--progressbaridx`, which allowed `../` path traversal outside `msgcollector_run_dir`. The patch enforces `msgcollector_check` on all 5 paths. No security impact demonstrated.

</details>

## Checksums

Check the files with `sha256sum -c SHA256SUMS.txt`.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
