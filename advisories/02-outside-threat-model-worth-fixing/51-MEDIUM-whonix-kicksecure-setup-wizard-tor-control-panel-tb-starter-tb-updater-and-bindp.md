# Whonix 18 and Kicksecure: seven fixes inside one qube for privileged helpers, link confirmation and `bindp`

The unprivileged user account inside a Whonix or Kicksecure qube could tamper with files that helpers running as root trust. The clearest case is a world-writable status directory without the sticky bit, which is the default in `sys-whonix` and `anon-whonix`. A link-confirmation dialog could also hide part of a link, or be skipped. On Whonix, [check the status directory and set its sticky bit](#what-to-do).

None of this is a security vulnerability under the Qubes OS threat model, because all seven items stay inside one Whonix or Kicksecure qube. They are a user or sandbox account reaching root through a privileged helper, a confirmation preview that hides text, or bounds in C helpers. They are still worth fixing in Whonix and Kicksecure, which keep the `user` account away from root by design (`user-sysmaint-split`). These bugs weaken that split.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale |
| Threat model | Outside: everything stays inside one qube |
| Shown by | Debian 13 container harnesses, sanitizer builds and upstream unit tests. The `tor-control-panel` fix was also tested on Whonix-Gateway 18 in Qubes OS 4.3.2. |
| Fix | 7 patches in this repository |
| Upstream | Mailed to the Whonix and Kicksecure lead developer on 10 December 2026. The `tor-control-panel` pull request was closed in favour of an earlier one ([details](#fix-and-upstream)). |
| Workaround | Set the sticky bit on the `setup-wizard-dist` status directory |

## What to do

Run this inside `sys-whonix` or `anon-whonix`. It only reads:

```bash
stat -c '%a %U:%G %n' /var/cache/setup-dist/status-files 2>/dev/null
```

If it prints `777` instead of `1777`, set the sticky bit as root in each affected Whonix template and app qube ([WORKAROUNDS.md, section 19][wa19]):

```bash
chown --no-dereference root:root /var/cache/setup-dist/status-files
chmod 1777 /var/cache/setup-dist/status-files
```

## Who is affected

The packages were audited at their upstream `origin/HEAD` on 9 December 2026 ([manifest of the 204 repositories](../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json)). The lab's Qubes OS 4.3.2 `sys-whonix` and `anon-whonix` had these versions installed:

| Package | Installed in the lab |
|---|---|
| `setup-wizard-dist`, `open-link-confirmation`, `bindp`, `msgcollector` | `3:13.4-1`, `3:8.6-1`, `3:4.8-1`, `3:17.3-1`, in both qubes |
| `tb-starter`, `tb-updater` | `3:18.8-1`, `3:46.9-1`, in `anon-whonix` only |
| `tor-control-panel` | `1:8.3-1` in `sys-whonix`, an older release that wrote `torrc` without validation. The `tcp-write-torrc` validation helper audited here came upstream in `1:8.9-1`. |

The same pass of 14 repositories (`511` files) found nothing in `user-sysmaint-split`, `sysmaint-panel`, `repository-dist`, `setup-dist`, `tb-default-browser`, `gpg-bash-lib` and `sandbox-app-launcher`. `gpg-bash-lib` was checked across 8 GnuPG 2.4 cases of detached, attached and concatenated signatures ([coverage ledger](../../verification/verified-patches/expansion/coverage-ledgers/e1-whonix-priv-browser-coverage.md)).

## The seven fixes

### 1. `setup-wizard-dist`: a world-writable status directory without the sticky bit

This is the default in `sys-whonix` and `anon-whonix`. `setup-wizard-dist.postinst` created `/var/cache/setup-dist/status-files` with mode `0777`, without the sticky bit (`1777`). On Linux, `fs.protected_symlinks=1` only stops root from following symlinks of unprivileged users inside sticky world-writable directories (`S_ISVTX`). So `user` in a `user-sysmaint-split` qube could delete root-owned `.done` files, or plant a `setup-dist.done` symlink that root follows when `leaprun setup-dist-done` runs. In Qubes OS, `setup-dist` also keeps `/var/cache/setup-dist` across reboots through `bind-dirs` (`40_setup-dist.conf`). So updating only the `postinst` of the template leaves existing app qubes at `0777`.

The fix makes `postinst` set `root:root` and `1777`. A new `usr/lib/tmpfiles.d/setup-wizard-dist.conf` (`d /var/cache/setup-dist/status-files 1777 root root -`) also updates the persistent `/rw/bind-dirs` copies at boot ([`setup-wizard-dist.patch`](../../patches/verified/expansion/e1-whonix-priv-browser/setup-wizard-dist.patch)).

### 2. `tb-starter`: a mount helper that follows paths the user controls

`tb-starter` is installed by default in `anon-whonix`, but this needs `/home` mounted `noexec`, which isn't the Qubes-Whonix default. Then `/usr/bin/torbrowser` runs `/usr/libexec/tb-starter/remount-exec` as root through `privleap`. `tb-starter` also ships a `sudoers.d` `NOPASSWD:` rule for systems where `sudo` is enabled. Stock `remount-exec` matched unanchored `mount | grep` output and ran `/usr/bin/mount --bind` on `/home/user/.tb` without `O_NOFOLLOW` traversal.

Even passing `/proc/self/fd/N` to the `util-linux` `mount` doesn't help, because `libmount` reads the descriptor back into a pathname that can change. In a concurrent `renameat2(RENAME_EXCHANGE)` symlink race, that lost 8 to 14 of 20 trials and also cleared `MOUNT_ATTR_RDONLY`. Also, `check_noexec_do()` in `/usr/bin/torbrowser` had an inverted `noexec` check, and it looked at the oldest overmounted filesystem (`head -n1`) instead of the active topmost mount (`tail -n1`).

The fix walks `/home/user/.tb` one component at a time with `O_DIRECTORY | O_NOFOLLOW`, inside `python3 -I -Bu`. Isolated mode stops a `ctypes.py` in the current directory from being imported when the helper runs through `sudo` from a user directory. It then calls `open_tree`, `mount_setattr` and `move_mount` (`AT_EMPTY_PATH`), which gave 0 of 20 unintended mounts under the concurrent race and kept `MOUNT_ATTR_RDONLY`, and it uses `findmnt | tail -n1` ([`tb-starter.patch`](../../patches/verified/expansion/e1-whonix-priv-browser/tb-starter.patch)).

### 3. `tb-updater`: a stash directory that the sandbox account owns

`tb-updater` is installed by default in `anon-whonix`. Its root stage runs when the package is installed or inside a template, not during normal user sessions in `anon-whonix`. `sandbox-update-torbrowser` handed `/var/lib/tb-updater/resume-stash` to the untrusted `tb-updater` sandbox account with `chown`, and then ran `chmod 0700` as root on `resume-stash/tb`. A symlink planted inside `resume-stash` could make that `chmod 0700` hit any target. It also ran `umount` on `wl_sock` inside `/run/user/<tb-updater>/` without `--nofollow` or `UMOUNT_NOFOLLOW`.

The fix keeps `resume-stash` at `0755 root:root` through `tmpfiles.d` and a migration at startup. It unlinks non-directory entries at the leaf before a non-recursive `chown --no-dereference`, and unmounts `wl_sock` through `mountpoint --nofollow` and `umount2(..., UMOUNT_NOFOLLOW)` in `python3 -I -Bu`. 4 of 4 upstream resume scenarios and 6 of 6 `unit_test` cases pass ([`tb-updater.patch`](../../patches/verified/expansion/e1-whonix-priv-browser/tb-updater.patch)).

### 4. `tor-control-panel`: a validation helper that writes rejected settings anyway

Upstream `1:8.9-1` (`1c65cc0f0bb1`) added the root `privleap` helper `tcp-write-torrc`, to validate `50_user.conf` before writing `/etc/tor/torrc.d/50_user.conf`. But it passed an unsupported `--` to `unicode-show`, and it had no `exit 1` when `unicode-show` or `tcp-validate-torrc` failed, so it wrote rejected configurations anyway. The lab's `sys-whonix` had the older `1:8.3-1`.

Its parser `tcpl_parse_torrc()` also had smaller problems:

- it split a bare `<CR>` (`\r`) as a line break, while Tor reads `A\rB` as one line;
- it rejected tabs (`\t`) for no reason;
- it cleared the state of disabled bridges before checking `ClientTransportPlugin` against `tcpl_bridge_transport_dict`;
- it didn't trim trailing spaces on pasted custom bridge lines, which `unicode-show` rejects. Proxy passwords that contain a space are rejected separately by `tcp-validate-torrc`.

No Tor command execution was demonstrated, because the AppArmor profile of Debian restricts the pluggable-transport binaries of Tor. The fix enforces `exit 1` on failed checks and drops `--` on `unicode-show`. It reads with `newline=""`, so a bare `<CR>` is rejected while `\t` is allowed, validates transport lines before clearing bridge state, and trims trailing spaces on custom bridge lines ([`tor-control-panel.patch`](../../patches/verified/expansion/e1-whonix-priv-browser/tor-control-panel.patch)).

### 5. `open-link-confirmation`: a preview that can be empty or cut short

This is installed by default in `sys-whonix` and `anon-whonix`. `workstation()` tested whether the 128-character `sanitize-string` preview was empty, instead of whether non-empty arguments were passed. So 128 or more leading newlines emptied the preview and silently skipped the confirmation dialog on Kicksecure (`skip_open_link_confirmation=1`). Spaces or tabs still showed the dialog, with a blank address. Also, an unclosed `<tag` or `<!--` in an argument made the `HTMLParser` of `sanitize-string` strip everything after it from the confirmation text. All arguments still went to the browser if the user clicked Yes.

The fix checks the raw positional arguments for non-empty input, trims leading whitespace before the preview is cut, and replaces `<` and `>` with `_` in the display preview before it calls `sanitize-string` ([`open-link-confirmation.patch`](../../patches/verified/expansion/e1-whonix-priv-browser/open-link-confirmation.patch)).

### 6. `bindp`: crashes and missing bounds in an `LD_PRELOAD` helper

This is installed by default in `sys-whonix` and `anon-whonix`, and no security impact was demonstrated. `bindp.so`, loaded with `LD_PRELOAD`, cast away `const` and changed the caller's `struct sockaddr_in` in place. That crashed with `SIGSEGV` on read-only `.rodata` structs and raced between threads on a static pointer. It also dereferenced `sk` without `NULL`, alignment or `sl >= sizeof(struct sockaddr_in)` checks, and accepted trailing non-digits in `BIND_PORT`. It clobbered `errno` on `AF_UNIX` sockets, and it skipped parsing the environment if `bind()` or `connect()` ran from a glibc `DT_NEEDED` shared-library constructor before `bindp_init()`.

The fix is a minimal diff in the style of upstream. It copies `AF_INET` addresses onto the stack, enforces the `sl` bounds, and initialises once through `pthread_once`. It keeps `SO_REUSEADDR` and `SO_REUSEPORT` active on `AF_INET6` sockets, while it skips `AF_UNIX` without clobbering `errno`. It builds with 0 warnings under GCC 13.3 and 14.2 and Clang 18.1 and 19.1, with `-Wall -Wextra -Werror -fsanitize=address,undefined` and the `-Werror` of the upstream `Makefile`; Clang `-Wpedantic` also passes ([`bindp.patch`](../../patches/verified/expansion/e1-whonix-priv-browser/bindp.patch)).

### 7. `msgcollector`: paths built from unchecked arguments

This is installed by default in `sys-whonix` and `anon-whonix`, and no security impact was demonstrated. `forget()`, `forgetwaitcli()`, `return_status()` and `collector()` (`--progressbartitlex`) skipped `msgcollector_check` before they built paths under `msgcollector_run_dir`, which allowed `../` components in the `--identifier` and `--progressbaridx` arguments. The fix runs `msgcollector_check` on all five paths ([`msgcollector.patch`](../../patches/verified/expansion/e1-whonix-priv-browser/msgcollector.patch)).

## How it was shown

Offline Debian 13 (Trixie) container harnesses ran the real `privleapd`, `dpkg-buildpackage`, `systemd-tmpfiles` and `strace`, a mount-race harness with 20 trials of `renameat2(RENAME_EXCHANGE)`, and the upstream `tb-updater` resume and unit tests (4 of 4 and 6 of 6). The C fixes were built with GCC 13.3 and 14.2 and Clang 18.1 and 19.1, with `-Wall -Wextra -Werror -fsanitize=address,undefined`. Apart from `tor-control-panel`, this is container, compiler and sanitizer evidence only, and nothing here ran inside a live qube.

The `tor-control-panel` fix, as the pull request [`Kicksecure/tor-control-panel#7`][tcp7], was also tested on 13 December 2026 in a Qubes OS 4.3.2 install running as a KVM guest. It was built as Debian packages and installed in a clone of the `whonix-gateway-18` template. With the base package, four bad inputs exited 0 and overwrote the Tor configuration file. With the fix, all four exited 1 and left the file untouched, and a valid `obfs4` bridge configuration still bootstrapped Tor to 100% ([proof](../../proofs/Kicksecure__tor-control-panel__7/README.md)).

## Fix and upstream

The 7 patches are in [`patches/verified/expansion/e1-whonix-priv-browser/`](../../patches/verified/expansion/e1-whonix-priv-browser/README.md), with `SHA256SUMS.txt`. An OpenPGP-encrypted notice went to the Whonix and Kicksecure lead developer on 10 December 2026, together with the self-check and the mitigation for `setup-wizard-dist` in [WORKAROUNDS.md, section 19][wa19].

The `tor-control-panel` fix went upstream as issue [`Kicksecure/tor-control-panel#6`][tcp6] with pull request [`#7`][tcp7]. On 16 December 2026 this audit closed both: an earlier pull request by another contributor, `org-ai-assisted/tor-control-panel#18`, opened on 28 November, fixes the same three bugs with a more general design. The other six items weren't filed as public issues.

## Corrections

This page previously listed [`Kicksecure/systemcheck#7`](https://github.com/Kicksecure/systemcheck/issues/7) and [`#8`](https://github.com/Kicksecure/systemcheck/pull/8). Those belong to [advisory 65](65-MEDIUM-whonix-installer-kicksecure-remaining-trenchboot-grub-trousers-and-c-qa.md), not to the packages on this page.

## Code execution

A separate check asked whether any of these items gives control of the instruction pointer across a qube boundary. None does, before or after the fixes: all seven stay inside one qube, `bindp.c` has no dynamic indirect calls, and its `.rodata` crash is a data write that faults, not a jump.

<details>
<summary>Details of the code-execution check and how to reproduce it</summary>

All seven items work inside a single Whonix or Kicksecure qube: the `1777` sticky bit of `setup-wizard-dist`, `open_tree` and `move_mount` with `python3 -I` in `tb-starter`, `UMOUNT_NOFOLLOW` in `tb-updater`, `tcp-write-torrc` in `tor-control-panel`, the preview escaping of `open-link-confirmation`, `msgcollector`, and `bindp.so`. Disassembly with `elf_cfg_check.py` and `pc_guard` testing of `bindp.c` found `0` dynamic indirect calls. Before the fix, the `const struct sockaddr_in` `.rodata` mutation caused a deterministic data-write `SIGSEGV` inside `r-xp` `.text`, with `pc_in_rx_text = 1, ind_br_fault = 0, canary_hits = 0, PC_CONTROLLED = 0`. After the fix (stack copy, `sl` bounds and `pthread_once`) it gave `exit = 0, PC_CONTROLLED = 0`. Python AST and `bash -n` boundary tests found `0` command execution across a boundary. Verdict classes B and A2.

The records: [the proof][pc-proof], its [JSON verdict][pc-verdict], the [matrix of all such proofs](../../verification/pc-control-proofs/README.md) (`M1` to `M12`), and the verbatim run in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt). To reproduce from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-18-expansion-51-56/tests/run_test.py
```

</details>

<details>
<summary>Review records</summary>

Round 3 of the two reviews gave 7 of 7 PASS: [`anthropic/claude-fable-5-2`](../../verification/verified-patches/expansion/reviews/fable-5-2-e1-whonix-priv-browser-review.md) (rounds 1 to 3) and [`google/gemini-4-carbon`](../../verification/verified-patches/expansion/reviews/gemini-4-carbon-e1-whonix-priv-browser-review.md) (rounds 1 to 3). The [expansion ledger](../../verification/verified-patches/expansion/README.md) records what each round caught and changed. The first worker, `claude-opus-5-5`, built the container harness and fixed `setup-wizard-dist` before a provider output filter stopped it. `gemini-4-carbon` then finished the 14 repositories.

</details>

[wa19]: ../WORKAROUNDS.md#19-whonix-18--kicksecure-intra-qube-status-files-directory-permissions-setup-wizard-dist
[tcp6]: https://github.com/Kicksecure/tor-control-panel/issues/6
[tcp7]: https://github.com/Kicksecure/tor-control-panel/pull/7
[pc-proof]: ../../verification/pc-control-proofs/proofs/lane-18-expansion-51-56.md
[pc-verdict]: ../../verification/pc-control-proofs/verdicts/lane-18-expansion-51-56.json

Models used: finding and patches by Claude Opus 5.5 and Gemini 4 Carbon, patch review by Claude Fable 5.2 and Gemini 4 Carbon, end-to-end test of the tor-control-panel fix not recorded, text by Claude Opus 5.5.
