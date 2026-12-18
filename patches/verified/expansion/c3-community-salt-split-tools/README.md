# Community Salt, Ansible and split qrexec tools: verified patches (C3)

This folder has 12 patches from an audit of 14 third-party Qubes community projects. All 12 fall below the Qubes security bulletin threshold, as described in [`56-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md) in `02-outside-threat-model-worth-fixing`, with 0 QSBs. Two more projects, `henn/qubes-app-split-ssh` (43 stars) and `rustybird/qubes-split-dm-crypt` (32 stars), were audited and found `CLEAN` ([`c3-community-salt-split-tools-coverage.md`](../../../../verification/verified-patches/expansion/coverage-ledgers/c3-community-salt-split-tools-coverage.md)).

All 12 apply cleanly with `git am --whitespace=error` onto their upstream `HEAD` commits of 9 December 2026 in [`community-repos-2026-12-09-34repos.json`](../../../../verification/maintainer-triage/community-repos-2026-12-09-34repos.json), with `0` file-mode flips across 58 touched files. They support the dotted qube names of Qubes OS 4.3 (`debian-12.1`) and the targets `@default` and `@dispvm`. Deterministic tests: `58` failed and `6` passed before the fixes, `64/64` passed after.

Tests also used the real binaries: kernel `9p` in KVM, `ansible-core` 2.18, Salt 3007, `pass` with `gpg`, `git`, `rpmkeys`, `rsync --daemon`, `gawk`, `mawk` and `busybox awk`, and `Xvfb` with `xprop`, `mogrify` and `qvm-copy-to-vm`.

<details>
<summary>Review records</summary>

Both reviewers passed every patch in round 3: [`anthropic/claude-fable-5-2`](../../../../verification/verified-patches/expansion/reviews/fable-5-2-c3-community-salt-split-tools-review.md) and [`google/gemini-4-carbon`](../../../../verification/verified-patches/expansion/reviews/gemini-4-carbon-c3-community-salt-split-tools-review.md).

</details>

## The patches

### Rudd-O/qubes-shared-folders

Patch [`Rudd-O__qubes-shared-folders.patch`](Rudd-O__qubes-shared-folders.patch) for `Rudd-O/qubes-shared-folders` (34 stars) @ `0a2fd6075a`.

Enters authorized share directory via `cd -P`, verifies `/proc/self/cwd`, and runs `exec /usr/bin/qfsd 0 1 .`, closing single-grant subfolder symlink escapes and 400-reconnect symlink-swap races (`41/400 -> 0/400` escapes; verified with real Linux kernel `9p` mount in a throwaway VM; two-overlapping-grants rename limitation documented).

Opened by this audit: [Rudd-O/qubes-shared-folders#29](https://github.com/Rudd-O/qubes-shared-folders/pull/29) (pull request, merged).

### unman/shaker

Patch [`unman__shaker.patch`](unman__shaker.patch) for `unman/shaker` (33 stars) @ `963a992539`.

Enforces `QREXEC_SERVICE_ARGUMENT` per-repository authorization in `git/qubes.Git` (allowing `.git` suffixes while blocking `..`), guards `mullvad`/`pihole`/`dnscrypt` `nft -f` loads when `dnat-dns` is absent, updates `gh.asc` to GitHub CLI's active RPM signing key (`7F38BBB5...`, `rpmkeys --checksig` `OK`), binds `socat` to `127.0.0.1`, and escapes `setup_mutt.sh` (`0600` `.muttrc`).

Opened by this audit: [unman/shaker#36](https://github.com/unman/shaker/pull/36) (pull request, open), [unman/shaker#37](https://github.com/unman/shaker/pull/37) (pull request, open), [unman/shaker#38](https://github.com/unman/shaker/pull/38) (pull request, open).

### ben-grande/qusal

Patch [`ben-grande__qusal.patch`](ben-grande__qusal.patch) for `ben-grande/qusal` (51 stars) @ `ec65bd82b6`.

Deduplicates `sys-bitcoin` `gpg` fingerprints & ownertrust (`1`-key 4-signer quorum bypass fixed), passes archive filename to `electrum` `gpg --verify`, fixes `@tag:bitcoin-clinet` deny-rule typo, guards `50-sys-pihole`/`60-sys-wireguard-nat` `nft -f` loads, and validates IPv4 & RFC-4291 IPv6 endpoints/DNS identically across `gawk`, `mawk`, and `busybox awk` (`55/55`).

Opened by this audit: [ben-grande/qusal#148](https://github.com/ben-grande/qusal/pull/148) (pull request, open), [ben-grande/qusal#147](https://github.com/ben-grande/qusal/issues/147) (issue, open).

### Rudd-O/ansible-qubes

Patch [`Rudd-O__ansible-qubes.patch`](Rudd-O__ansible-qubes.patch) for `Rudd-O/ansible-qubes` (63 stars) @ `0134e170a5`.

Fixes `stderr_len` copy-paste bound check in `connection_plugins/qubes.py` (hostile `stderr_len` controller RSS `336 MiB -> 36 MiB`), removes `~/ansible-qubes.log` debug logger, fixes Python 3 `OSError` round-trip without hanging the controller, and supports `debian-12.1` & `@dispvm`.

Opened by this audit: [Rudd-O/ansible-qubes#23](https://github.com/Rudd-O/ansible-qubes/pull/23) (pull request, merged), [Rudd-O/ansible-qubes#22](https://github.com/Rudd-O/ansible-qubes/issues/22) (issue, closed as completed).

### Rudd-O/git-remote-qubes

Patch [`Rudd-O__git-remote-qubes.patch`](Rudd-O__git-remote-qubes.patch) for `Rudd-O/git-remote-qubes` (17 stars) @ `57a877f462`.

Replaces `assert`-only `git-upload-pack`/`git-receive-pack` command allowlist in `server.py` (stripped under `python -O`) with explicit checks while preserving character-count UTF-8 framing (`café/répo.git`) across mixed pre/post peers and supporting `debian-12.1`/`@default`/`@dispvm`.

### 3hhh/qcrypt

Patch [`3hhh__qcrypt.patch`](3hhh__qcrypt.patch) for `3hhh/qcrypt` (24 stars) @ `149df8b327`.

Sets `0600` instead of `chmod 666` on unencrypted `dom0` LUKS keyfile backups, fixes `cleanClose` `umount` on mountpoints with spaces, and allows `_`/`+` prefixes in `keyId` (`shellcheck` `0` warnings).

### kushaldas/qubes_ansible

Patch [`kushaldas__qubes_ansible.patch`](kushaldas__qubes_ansible.patch) for `kushaldas/qubes_ansible` (14 stars) @ `9fdbedde7b`.

Prevents non-interactive `bash` over `qubes.VMRootShell` from executing uploaded file contents from `stdin` as `root` when `put_file` redirection fails, quotes remote paths, and supports `debian-12.1`.

### raffaeleflorio/qubes-url-redirector

Patch [`raffaeleflorio__qubes-url-redirector.patch`](raffaeleflorio__qubes-url-redirector.patch) for `raffaeleflorio/qubes-url-redirector` (37 stars) @ `f2d9536213`.

Fixes `anti_rdr` whitelist bypass on `google.<tld>/url?q=...` and `url=data:...`, preserves `debian-12.1` & `@dispvm:NAME` saved settings, and passes `--` to `qvm-open-in-vm`.

### nil0x42/qubes-screenshooter

Patch [`nil0x42__qubes-screenshooter.patch`](nil0x42__qubes-screenshooter.patch) for `nil0x42/qubes-screenshooter` (18 stars) @ `8ac06ad8e0`.

Fails closed before transferring uncropped/unstripped screenshots when `mogrify` fails, quotes filenames safely, supports 1-/2-cardinal `_NET_ACTIVE_WINDOW` & `debian-12.1`, and calls real `qvm-move-to-vm` and `xclip` without unsupported `--`.

Opened by this audit: [nil0x42/qubes-screenshooter#4](https://github.com/nil0x42/qubes-screenshooter/pull/4) (pull request, open).

### Rudd-O/qubes-pass

Patch [`Rudd-O__qubes-pass.patch`](Rudd-O__qubes-pass.patch) for `Rudd-O/qubes-pass` (51 stars) @ `528bff5e61`.

Propagates `pass` failure exit codes instead of the `0` of `cat`, disables globbing (`set -f`) while preserving existing `[work]`/`*`/`?`/trailing-`/` entries (`Gmail [work]`) and spaces/non-ASCII GPG UIDs (`José`, `山田太郎` under `LC_ALL=C`), defines `die()` before `CLIP_TIME`, and rejects `..`/hidden/`-p`.

Opened by this audit: [Rudd-O/qubes-pass#16](https://github.com/Rudd-O/qubes-pass/pull/16) (pull request, merged).

### codewhitesec/qubes-keepass

Patch [`codewhitesec__qubes-keepass.patch`](codewhitesec__qubes-keepass.patch) for `codewhitesec/qubes-keepass` (18 stars) @ `cd22a38509`.

Adds Xfce (`xfwm4`) 2-cardinal `_NET_ACTIVE_WINDOW` support alongside `i3`, prevents `*` window-title globbing in `dom0`, supports `debian-12.1`, and fixes vault CLI `trust_level=0` negative-index wrap.

Opened by this audit: [codewhitesec/qubes-keepass#14](https://github.com/codewhitesec/qubes-keepass/pull/14) (pull request, open).

### unman/qubes-sync

Patch [`unman__qubes-sync.patch`](unman__qubes-sync.patch) for `unman/qubes-sync` (16 stars) @ `2a439e0c2c`.

Binds `rsyncd` to `127.0.0.1` with `hosts allow = 127.0.0.1` / `hosts deny = *` and `use chroot = yes` (`uid/gid = user`, without `munge symlinks` so relative symlinks inside the chroot keep working).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
