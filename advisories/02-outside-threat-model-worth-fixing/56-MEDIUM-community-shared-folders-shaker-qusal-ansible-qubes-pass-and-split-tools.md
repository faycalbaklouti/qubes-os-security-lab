# Community Salt, Ansible and split-qrexec tools: a shared folder that follows symlinks out of the share, a Git service that ignores its policy argument, and 10 more fixes (12 patches across 14 repositories)

Three community tools for Qubes OS don't enforce a rule they promise. `qubes-shared-folders` exported a folder reached through a symlink in the share without a prompt. `unman/shaker` sys-git served any repository to a qube allowed only one. `ben-grande/qusal` counted one trusted GPG key signing four times as four signers. If you use `qubes-shared-folders`, update to v0.5.2, which has the fix. The other fixes are robustness and hardening.

Two of these are security bugs for users of these opt-in community tools. A client qube with an "always allow" grant for a shared folder could read and write files outside it, through a symlink that already exists in the share. A compromised client qube that dom0 policy allows one repository in sys-git could read and force-push another repository there, because it controls the repository name on stdin. Both were shown on Qubes OS 4.3.2, the shared folder on bare metal. They are in this folder because these are third-party projects that Qubes OS doesn't ship. The rest are hardening or reliability fixes, marked "no security impact demonstrated" where that applies.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale for the first four repositories below, LOW for the rest |
| Threat model | Outside: third-party community repositories that Qubes OS doesn't ship |
| Shown by | Real tools and binaries with stand-ins for the qrexec hop. Nine upstream pull requests for seven of the repositories were later tested on Qubes OS 4.3.2. |
| Fix | 12 patches in this repository; three pull requests are merged upstream |
| Upstream | `qubes-shared-folders#29`, `ansible-qubes#23` and `qubes-pass#16` merged. Six more pull requests open ([details](#fix-and-upstream)). |
| Workaround | Update `qubes-shared-folders` to v0.5.2 |

## The 12 repositories

| Repository and rating | What the patch fixes |
|---|---|
| [`qubes-shared-folders`](#rudd-oqubes-shared-folders) (Rudd-O), MEDIUM | Folders reached through a symlink in the share were exported without a prompt |
| [`shaker`](#unmanshaker) (unman), MEDIUM | sys-git ignored the repository named in the policy, plus firewall, key and script fixes |
| [`qusal`](#ben-grandequsal) (ben-grande), MEDIUM | GPG quorum and signature checks, Pi-hole and WireGuard rules, and `qvm-wireguard` endpoints |
| [`ansible-qubes`](#rudd-oansible-qubes) (Rudd-O), MEDIUM | A target qube could make the Ansible controller read without bound |
| [`git-remote-qubes`](#rudd-ogit-remote-qubes) (Rudd-O), LOW | Command checks done with `assert` vanish under `python -O` |
| [`qcrypt`](#3hhhqcrypt) (3hhh), LOW | Key backups made world-readable in dom0, and unmounting paths with spaces |
| [`qubes_ansible`](#kushaldasqubes_ansible) (kushaldas), LOW | A failed upload ran the uploaded bytes as root in the target |
| [`qubes-url-redirector`](#raffaeleflorioqubes-url-redirector) (raffaeleflorio), LOW | Two redirects that skipped the whitelist check |
| [`qubes-screenshooter`](#nil0x42qubes-screenshooter) (nil0x42), LOW | Screenshots sent unstripped when a tool is missing in dom0 |
| [`qubes-pass`](#rudd-oqubes-pass) (Rudd-O), LOW | A failed decryption reported success |
| [`qubes-keepass`](#codewhitesecqubes-keepass) (codewhitesec), LOW | The dom0 script did nothing on Xfce |
| [`qubes-sync`](#unmanqubes-sync) (unman), LOW | `rsyncd` listened on all interfaces |

Every patched tool accepts the dotted qube names of Qubes OS 4.3 (`debian-12.1`). Tools that take a qrexec target (`ansible-qubes`, `git-remote-qubes`, `qubes-pass`, the `git-qrexec` of `shaker`) accept the valid target spellings `@default`, `$default`, `@dispvm`, `@dispvm:debian-12.1-dvm` and `uuid:...`. `qubes-url-redirector` accepts qube names and the keywords `@default`, `$default`, `@dispvm`, `$dispvm` and `@dispvm:NAME`, but not `uuid:`. Tools that take a plain qube name (`qubes-screenshooter`, `qubes-keepass`, `qubes_ansible`, `qubes-shared-folders`, the helpers of `qusal`) accept qube names only.

### `Rudd-O/qubes-shared-folders`

Upstream (`0a2fd6075a7d`) didn't check that a requested subfolder stays inside the share on `ALLOW_ALWAYS` requests. If a symlink pointing outside `/home/user/shared` already existed inside the share, a client could request a path through it, for example `shared/link/private`. `ruddo.ConnectToFolder` then started `qfsd` exporting the outside directory without a prompt. `qfsd` rejects creating symlinks over 9P with `EACCES`, and requesting the symlink itself exports nothing under `p9 0.3.3`. A client could also swap a parent directory for an existing symlink between the start of `qfsd` and its own `attach`, which bypassed the stop of `qfsd` at `..` of the root inode. The patch enters the directory with `cd -P`, verifies `/proc/self/cwd`, and runs `qfsd 0 1 .`. That closes single-grant escapes and fingerprint probing between qubes through `ALLOW_ONETIME`.

One limit was open in this patch. If the same client holds two overlapping grants, for example permanent grants on both `/home/user/shared` and `/home/user/shared/proj`, and an outside-pointing symlink already exists in the outer share, renaming that symlink over `proj` through the outer mount still lets `realpath` on the inner grant follow it. The smaller patch sent as [`Rudd-O/qubes-shared-folders#29`][sf29] refuses any share path that goes through a symlink, and it closes this case too. In a container harness with the real `qfsd` and dom0 code, two overlapping grants exported the outside folder before and were refused after. The [bare-metal end-to-end run](../../proofs/Rudd-O__qubes-shared-folders__symlink-escape/README.md) covered the single-grant and rename cases, not this one.

Other notes: the two-line dom0 reply needs dom0 and the template updated together, and folder names with `,` can't be shared. `p9 0.3.3` isn't on `crates.io`; it is built from `crates.io` `p9 0.3.2` plus 4 patches from `Rudd-O/p9-fedora-packaging` in `tests/fixtures/p9_033/`.

Shown by: the audit's suite ran the dom0 Python and `ruddo.ConnectToFolder` with unit tests and a race of 400 reconnects against a stand-in (0 of 400 escapes), dotted `debian-12.1`, and a 9P2000.L smoke test of the compiled `qfsd 0 1 .`, which fails before the fix on the two-line dom0 reply. The reviewers' runs used the real `qfsd`: 41 of 400 escapes upstream, 10 of 400 with the round-1 patch, and 0 of 400 with rounds 2 and 3. A throwaway QEMU/KVM guest mounted the share with the real Linux kernel `9p` client (`mount -t 9p`), `qvm-mount-folder`, the dom0 scripts and `ruddo.ConnectToFolder`: outside reads and writes gave `rc=0` before the fix and were refused with `rc=126` after. On bare-metal Qubes OS 4.3.2 on 12 December 2026, a client with an "always allow" grant for `/home/user/shared` mounted `/home/user/shared/link/private`, read `~/outside/private/key.txt` and wrote a file into it, also after renaming the symlink over a shared directory; with the patch both were refused, and normal use worked as before ([proof](../../proofs/Rudd-O__qubes-shared-folders__symlink-escape/README.md)). Patch: `patches/Rudd-O__qubes-shared-folders.patch`.

### `unman/shaker`

Git policy bypass: `git/qubes.Git` ignored `QREXEC_SERVICE_ARGUMENT` and read the repository name from the client's stdin. A qube allowed only `qubes.Git+public-repo` could clone or push `secret-repo`. Allowing dots in repository names, such as `project.git`, is new behaviour; `..` and names with a leading dot stay rejected.

Firewall load failure in the namespace model: `mullvad/update_dns.nft`, `pihole/update_nft.nft` and `dnscrypt/update_nft.nft` failed as a whole under `nft -f` if `ip qubes dnat-dns` (or `ip6 qubes`) didn't exist yet. In the model that let DNS, and for `mullvad` also TCP, onto the uplink. Qubes rebuilds `dnat-dns` on DNS changes, after which `pihole` and `dnscrypt` fail closed.

The GitHub CLI RPM key and other bugs: `qubes-builder/gh.asc` and `qubes-doc/gh.asc` lacked the current signing key of GitHub (`NOKEY` for key ID `5612B36462313325`), and the old key expired on `2026-09-05`. The patch updates them to fingerprint `7F38BBB59D064DBCB3D84D725612B36462313325` from `https://cli.github.com/packages/githubcli-archive-keyring.asc`. The `syncthing` service had `Restart=on-failur`, and `print_client` bound `socat` to `0.0.0.0`. `setup_mutt.sh` exposed passwords in the `argv` of `sed`, broke on `^`, `&` and `\`, and left `.muttrc` at mode `0644`. `in.sh` expanded `*` from `sys-net` against the current directory in dom0.

Shown by: the audit's suite ran the real `rpm --import` and `rpmkeys --checksig gh_2.106.1_linux_amd64.rpm`, `setup_mutt.sh`, and `unshare -n nft -c` checks, failing before and passing after, plus a `git-qrexec` stand-in and a double `nft -f` reload after the fix. The reviewers ran real `git` clones and pushes over `git-qrexec` against the policy, UDP/53 and TCP/80 probe packets in namespaces, and a byte-identity check of the GitHub keyring. On 12 December 2026 the policy bypass was also shown on Qubes OS 4.3.2: a client allowed only `qubes.Git+public` read a file from `secret` and replaced its history with a force-push, also under the default `ask` rule, and the fix refused both ([proof](../../proofs/unman__shaker__git-repo-argument-debian/README.md), [earlier proof](../../proofs/unman__shaker__git-repo-argument/README.md)). The expired key was shown live too: on `main`, dnf rejects the GitHub CLI package, and with the fix gh 2.107.0 installs ([proof](../../proofs/unman__shaker__gh-signing-key/README.md)). Patch: `patches/unman__shaker.patch`.

### `ben-grande/qusal`

GPG verification: `sys-bitcoin/configure-builder.sls` counted raw `GOODSIG` lines without deduplicating fingerprints or checking ownertrust, so 1 trusted key signing 4 times satisfied the quorum of 4 signers. `electrum/configure-builder.sls` ran `gpg --verify SIG` without naming the archive, which passes on any inline-signed message.

Pi-hole, WireGuard and `qvm-wireguard`: `50-sys-pihole` failed as a whole when `dnat-dns` was absent, which leaked DNS in the namespace model. `60-sys-wireguard-nat` and `50-sys-wireguard-var` lost DNS when `dnat-dns` was absent or rebuilt, or when there were several `DNS =` lines, search domains or malformed IPs; 0 packets leaked. `qvm-wireguard` crashed on IPv6 endpoints of the form `[addr]:port`, and passed unvalidated endpoints such as `0.0.0.0/0:1-65535` to `qvm-firewall` in dom0. Round 3 rewrites the `awk` validator for IPv4 and RFC 4291 IPv6 without `{n,m}` interval regexes, so `gawk`, the `mawk` of Debian 12 and Ubuntu, and `busybox awk` behave the same. If `DNS =` contains only invalid IPs, `50-sys-wireguard-var` treats it as no DNS server and blocks all forwarding (`ip drop; ip6 drop`). With several `[Peer]` sections, `qvm-wireguard` allows only the first `Endpoint`, where upstream mixed the first IP with the last port.

Other fixes: the `/root/.gnupg/pihole` `GNUPGHOME`, the `@tag:bitcoin-clinet` typo, `umask 077` and a literal prefix match in `qusal.BitcoinAuthGet`, `qusal.ConnectTCP`, `qvm-copy-to-dom0` and `qvm-backup-find-last`.

Shown by: the audit's suite ran real `gpg` with one key signing repeatedly and an inline signature, `qvm-wireguard` tests with IPv6 and invalid endpoints, and `unshare -n nft -c`, failing before and passing after, plus a reload with malformed DNS after the fix. The reviewers ran a `gpg` quorum of 5 keys, Salt 3007 `state.show_sls`, namespace packet probes, and the `gawk`, `mawk` and `busybox awk` matrix (55 of 55). Items 1 and 3 of the issue, the trusted `Endpoint` and the missing `DNS=` line, were later run on bare-metal Qubes OS 4.3.2 against the pull request ([proof](../../proofs/ben-grande__qusal__147/README.md), [revision of 16 December](../../proofs/ben-grande__qusal__148-v3/README.md)). Patch: `patches/ben-grande__qusal.patch`.

### `Rudd-O/ansible-qubes`

A hostile target qube that returned `stderr_len = -1`, or a length of several GiB, made the Ansible controller read without bound, because of a `stdout_len` copy-paste typo in `connection_plugins/qubes.py`. `stdout_len` keeps its designed cap of 1 GiB. The patch also removes a leftover debug `class x` that always wrote transport command lines to `~/ansible-qubes.log` with mode `0644`. It bounds and fixes `decode_exception`, which read `stdout` instead of the write-only `stdin`, fixes the Python 3 `OSError` encoding in `encode_exception` and `popen` so the connection stays in sync across errors, caps the frame and confirmation sizes of `bombshell-client`, and hardens the SSH `--` and the `printf` and `mktemp` staging of `qrun`, which fixes `--proxy` under `dash`. [Advisory 62](62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md) describes the same unbounded read under its own heading.

Shown by: the audit's suite ran unit checks of `stderr_len=-1` and `decode_exception` against a stub `ansible`, a Python 3 `FileNotFoundError` round trip, `bombshell-client` and `qrun` checks, and the upstream `make test` probes (11, 5 and 3). The reviewers ran the real `ansible-core` 2.18.20 (`ping`, `copy`, `fetch`, `command` on `work` and `debian-12.1`), and a hostile `stderr_len` raised the RSS of the controller to 336 MiB before the fix and 36 to 37 MiB after. The pull request was later tested over live qrexec on bare-metal Qubes OS 4.3.2 ([proof](../../proofs/Rudd-O__ansible-qubes__23/README.md)). Patch: `patches/Rudd-O__ansible-qubes.patch`.

### `Rudd-O/git-remote-qubes`

This needs `python -O` or `PYTHONOPTIMIZE`, which isn't the default. `server.py` enforced its allowlist of `git-upload-pack` and `git-receive-pack` and its framing checks only with `assert` statements. Under `python -O` those checks vanish, and any `git` subcommand, such as `git config -l`, runs on the server qube. The patch also replaces the `assert` checks of replies in the client with explicit errors, and hardens the validation of `git_dir` and targets. It keeps the framing by character count for UTF-8 paths, which works across mixed unpatched and patched peers, supports `debian-12.1`, `@default` and `@dispvm`, and fixes `str.encode` in `copier.py`.

Shown by: the audit's suite ran real `git` `push` and `clone` over a UTF-8 path (`café/répo.git`) to `debian-12.1`, `@default` and `@dispvm`, and checked that `python3 -O` with `connect git-config` is rejected. The reviewers ran real `git` `clone`, `push` and `fetch` across all 4 pairings of unpatched and patched client and server, in the `C`, `POSIX` and `C.UTF-8` locales. Patch: `patches/Rudd-O__git-remote-qubes.patch`.

### `3hhh/qcrypt`

`qcrypt luksInit --bak` ran `chmod 666` on the unencrypted LUKS keyfile backups in dom0, making them readable and writable by everyone inside dom0. `cleanClose` piped `findmnt` into a bare `xargs umount -A -R`, which failed to unmount paths with spaces (`exit 17, STILL MOUNTED`). The patch also hardens the validation of the operator-supplied `keyId` (`^[0-9a-zA-Z_+][0-9a-zA-Z_+.-]*$`, which keeps `_` and `+` and rejects a leading `.` or `-`), and passes `--` to `cryptsetup`; those operator options have no security impact demonstrated.

Shown by: the audit's suite checked that the backup keyfile has mode `0600`, unmounted mount points with spaces and options using stand-ins for `findmnt` and `umount`, checked the `_backup` and `+plus` regex, and ran `shellcheck -s bash -S warning` with 0 warnings. The reviewers ran real `cryptsetup`, `findmnt` and `umount`. Patch: `patches/3hhh__qcrypt.patch`.

### `kushaldas/qubes_ansible`

When the `put_file` of a playbook targets a missing or unwritable remote directory over `qubes.VMRootShell` (`exec /bin/bash`), `cat > "..."` fails to redirect, and the non-interactive `bash` goes on to read the uploaded file bytes from stdin and run them as root. Remote paths with spaces or shell metacharacters weren't quoted either. The patch also validates Qubes 4.3 qube names, including `debian-12.1`, with `fullmatch`, and ends the options of `qvm-run` with `--`. Playbook and inventory inputs come from the operator, and `--localcmd=` as a host name made `qvm-run` fail, with no execution in dom0 shown.

Shown by: the audit's suite tested the failed redirect of `/bin/bash` running stdin, quoting of spaces and metacharacters, and qube-name checks, with a `qvm-run` stand-in and a stub `ansible`. The reviewers ran the real `ansible-core` 2.18.20 (`ping`, `copy`, `fetch`, `debian-12.1`, `-u root`, pipelining) and a `dash` check. Patch: `patches/kushaldas__qubes_ansible.patch`.

### `raffaeleflorio/qubes-url-redirector`

In `req_handler.js`, `anti_rdr` returned `{redirectUrl: null}` for top-level requests to `http(s)://(www.)google.<tld>/url?...` without a `url=` parameter (for example `?q=...`), and `{redirectUrl: "data:..."}` when given `url=data:...`. Both skipped the whitelist check of the extension for that top-level request; later HTTP hops are filtered again. The patch also validates `http(s)` URLs and Qubes 4.3 targets (`debian-12.1`, `@default`, `$default`, `@dispvm`, `$dispvm`, `@dispvm:debian-12.1-dvm`; `ftp://` and `uuid:` aren't accepted) with `fullmatch` and `--` in `qvm-open-in-vm-we.py` and `settings.js`. It also hardens `href` attributes in the extension and `whitelist_entries.js`.

Shown by: the audit's suite ran a Node.js WebExtension harness for `anti_rdr` and settings persistence, and native-messaging frames into a `sudo` recorder. The reviewers sent native-messaging frames into the real Qubes 4.3 `qvm-open-in-vm`. Patch: `patches/raffaeleflorio__qubes-url-redirector.patch`.

### `nil0x42/qubes-screenshooter`

This is a privacy fix that fails closed. If ImageMagick (`mogrify`) isn't installed in dom0, or fails to crop the window border or strip the EXIF metadata, both scripts ignored the failure and sent the uncropped, unstripped screenshot to the target qube. They now abort before sending on a `mogrify` or geometry error. The patch also supports dotted Qubes 4.3 qube names (`debian-12.1`, up to 31 characters, starting with a letter) and a `_NET_ACTIVE_WINDOW` with 1 or 2 cardinals. It prefixes relative paths with `./` for the real `qvm-move-to-vm`, without an unsupported `--` on `qvm-move-to-vm` or `xclip`, and quotes file names safely; for paths that dom0 generates, that has no security impact demonstrated.

Shown by: the audit's suite ran tool-recorder tests of failing closed and quoting, plus the real `Xvfb`, `xprop`, `xwininfo`, `mogrify`, `qvm-copy-to-vm` and `xclip` after the fix. The reviewers ran the real `qvm-move-to-vm`, the real `qvm-run` parser, `mogrify` and `xclip` before and after. On a real Qubes OS 4.3.2 dom0, the upstream scripts sent the screenshot with the window border or the metadata when `xwininfo` or ImageMagick was missing and still said "Screenshot sent", and the patched scripts sent nothing ([proof](../../proofs/nil0x42__qubes-screenshooter__unstripped-send-v3/README.md)). Patch: `patches/nil0x42__qubes-screenshooter.patch`.

### `Rudd-O/qubes-pass`

`ruddo.PassRead` hid the exit code of a failed `pass` decryption or lookup behind `cat "$tmp" >&2; exit $?`, so it returned `0` on corrupted entries. The patch also validates RPC entry paths with globbing disabled (`set -f`, `read -r -a`), validates `PASSWORD_STORE_CLIP_TIME` after `die()` is defined, and fixes the Python 3 newline stripping `pw[-1] == b"\n"`. It allows spaces and non-ASCII characters in GPG user IDs (`pass init "Vault Key"`, `José <...>`, `山田太郎`, under `LC_ALL=C` and `C.UTF-8`). It keeps existing entries with `*`, `?` or `[` (`Gmail [work]`, `foo*bar`) and directory targets with a trailing slash (`mv web/site archive/`, `get dir/`), supports dotted Qubes 4.3 qube names and the targets `@default`, `@dispvm` and `uuid:`, and rejects `-p` option injection in `pass init`. It now rejects `..`, hidden segments with a leading dot such as `.git`, `.gpg-id` or `.hidden/x`, leading dashes, `//` and control characters.

Shown by: the audit's suite tested error propagation with a `pass` stand-in, the rejection of traversal, hidden segments and options, `CLIP_TIME`, non-ASCII user IDs in `C` and `C.UTF-8`, and `[work]`, `*` and `archive/`, plus the real `pass` and `gpg` after the fix. The reviewers ran the real `pass` and `gpg` across existing stores with `[work]`, `*`, `?` and trailing `/` in `C` and `C.UTF-8`, and the 3-line fixup of round 3 for `[work]` and non-ASCII user IDs. On bare-metal Qubes OS 4.3.2, `qvm-pass show ENTRY` on `master` exited 0 with empty output when the vault failed to decrypt an entry, and with the patch of the pull request it exited with the status of `pass` (`exit=2`) ([proof](../../proofs/Rudd-O__qubes-pass__passread-exit-status/README.md)). Patch: `patches/Rudd-O__qubes-pass.patch`.

### `codewhitesec/qubes-keepass`

These are robustness fixes, Xfce support and bounds on the vault command line, with no security impact demonstrated from dom0. The upstream `README.md` targets `i3`, whose `_NET_ACTIVE_WINDOW` has 1 cardinal. On `xfwm4`, which has 2, `${ID##* }` in `get_id()` extracted `0x0`. The patch supports both, and replaces `xprop -id "$ID" \| grep "$PROP"`, which broke on crafted window titles of a guest and expanded `*` against file names in the current dom0 directory. It supports dotted qube names (`debian-12.1`). In the vault, direct command-line calls of `qubes-keepass.py` no longer wrap `trust_level=0` to index `-1` (black, trust `8`), nor fail open on `trust_level=None`. That isn't reachable from dom0, where `qubes-guid` sets labels `1..8`.

Shown by: the audit's suite ran `xprop` stand-in tests with 1 and 2 cardinals and titles containing `*`, plus unit tests of the vault `Config`, and the real `Xvfb` and `xprop` after the fix. The reviewers ran the real `Xvfb` and `xprop` with 2 cardinals (`xfwm4`) and 1 cardinal (`i3`) before and after. On Qubes OS 4.3.2 on real hardware with Xfce, the upstream script read the window id as `0x0` and never called the vault, and with the pull request the whole flow worked ([proof](../../proofs/codewhitesec__qubes-keepass__xfce-window-id/README.md)). Patch: `patches/codewhitesec__qubes-keepass.patch`.

### `unman/qubes-sync`

This is hardening. `rsyncd.conf` bound `0.0.0.0:873` without `hosts allow` or `hosts deny`, and `README.md` recommended `chmod 777`. On standard Qubes OS 4.3 qubes, `qubes-ipv4.nft` already blocks external connections to port 873 unless the input firewall was opened. The patch restricts `rsyncd` to `127.0.0.1` with `hosts allow = 127.0.0.1`, `hosts deny = *`, `use chroot = yes` and `uid/gid = user`. It doesn't set `munge symlinks`, which keeps legitimate relative symlinks on the server working, while the chroot blocks following escaping symlinks. Existing stores owned by `nobody` may need a `chown`.

Shown by: the audit's and the reviewers' suites ran the real `rsync --daemon` as root with `use chroot = yes` inside `unshare -n`. They verified binding to `127.0.0.1` only, working relative symlinks, and blocked reads and writes through `/etc/passwd` and outside symlinks. Patch: `patches/unman__qubes-sync.patch`.

## Model-only DNS leaks in `shaker` and `qusal`

These are listed in [`advisories/03-community-vpn-guides-leaks/`](../03-community-vpn-guides-leaks/README.md) as model traces only. `shaker` (`mullvad/update_dns.nft`, `pihole/update_nft.nft`, `dnscrypt/update_nft.nft`) and `qusal` (`50-sys-pihole`) are rejected as a whole by `nft -f` when `ip qubes dnat-dns` or `ip6 qubes` doesn't exist yet. In a packet model in Linux network namespaces, client DNS packets, and for `mullvad` also client TCP packets, then reach the uplink. The boot-order precondition, `qubes-firewall.service` ordered before `dnat-dns` is created, comes from reading the upstream Qubes OS source, not from a live `tcpdump` capture in a booted Qubes OS 4.3.2 qube.

Two things are not leaks. In every state before the patch, `qusal` `sys-wireguard` sent 0 packets to the uplink in the namespace model, whether `dnat-dns` was absent or rebuilt by Qubes, because its forward kill switch lives in `55-sys-wireguard-tunnel`, which doesn't depend on `dnat-dns`. That fix is a DNS outage and reliability fix. And the `enX0` interface of `shaker` `mullvad` isn't a leak on Qubes OS templates, which keep the interface name `eth0` (`80-qubes-vif.link` sets `NamePolicy=`). Adding `oifgroup 1` next to `{ "eth0", "enX*" }` is rule hygiene.

## How it was shown

No test of the original audit ran in dom0 or in a booted Qubes OS 4.3.2 qube. Each section distinguishes the audit's tests and logs from the reviewers' separate before-and-after traces. The kinds of evidence were:

- A throwaway QEMU/KVM guest with the real Linux kernel `9p` client, for `qubes-shared-folders` only, in the reviewers' runs.
- Real compiled binaries and third-party tools end to end, with a stand-in for the qrexec hop: the compiled Rust `qfsd` (`p9 0.3.3`), real `git`, `rpm --import` and `rpmkeys`, a chrooted `rsync --daemon`, `gpg`, `pass`, `shellcheck`, a `node` WebExtension sandbox, `Xvfb` with `libX11`, `xprop`, `xwininfo`, ImageMagick `mogrify` and `xclip`, and in the reviewers' runs the real `ansible-core` 2.18.20 and Salt 3007.
- A model in Linux network namespaces with `nftables`, loading the stock Qubes 4.3 `qubes-ipv4.nft` and `qubes-ipv6.nft` and sending real UDP/53 and TCP/80 probes across `vif` (`group 2`), `wg0` and uplink (`eth0`, `group 1`) interfaces, also under the `mawk` of Debian 12.
- Unmodified upstream Qubes OS peer scripts and parsers: `qvm-copy-to-vm` (`qvm-move-to-vm`), `qvm-open-in-vm`, the argument parser of `qvm-run`, and the qrexec policy parser.
- Reading the upstream Qubes OS and component source: the Qubes 4.3 qube-name regex (`\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`), `getopt_long` in `qrexec-client-vm`, the `gawk` dependency of `qubes-core-agent`, the order of `qubes-firewall.service` and `dnat-dns`, the interface naming of `80-qubes-vif.link`, the 2-cardinal `_NET_ACTIVE_WINDOW` of `xfwm4`, and the `..` check of the root inode in `src/server/mod.rs` of `p9`.

From 12 to 16 December 2026, nine upstream pull requests for seven of these repositories were tested on Qubes OS 4.3.2, most on bare metal. Each section above links its proof.

The 12 patches apply cleanly with `git am --whitespace=error` onto fresh `git clone --no-hardlinks` copies of the upstream `HEAD`, with the author `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` and one `Co-authored-by:` trailer. They preserve file modes across all 58 changed files and pass `sha256sum -c --strict patches/SHA256SUMS.txt`. [`patches/`](../../patches) has all the patches of this audit. The 10 patches that both reviews passed in round 2 are byte-identical (`cmp -s`) to their round-2 versions. Round 3 adds two fixups: `+3 -3` for the entries and user IDs of `qubes-pass`, and `+10 -10` for the `awk` portability of `qusal`.

The 12 test suites of the audit run 64 tests. On the upstream `HEAD`, 58 fail and 6 pass; the 6 are baseline sanity checks. 2 of the 58 failures (`test_closeC_propagates_cleanClose_failure`, `test_query_rejects_deny_always_decision`) are regression checks for [withdrawn claims](#withdrawn-round-1-sub-claims-9-refuted-sub-claims-removed), not proofs of a bug. With the round-3 patches, 64 of 64 pass. A separate suite with real binaries passes 12 of 12 after the fix, and the syntax and lint checks (`bash -n`, `dash -n`, `perl -c`, a Python AST parse, `node --check`, an isolated `unshare -n nft -c` and `shellcheck -s bash -S warning`) all pass. The temporary Cargo build directories for `qfsd` were deleted, and no `target/`, `.pyc` or `.pytest_cache` files remain.

The 14 repositories are popular Qubes community projects, from 63 down to 14 GitHub stars, with 1,869 tracked files ([manifest of the 34 community repositories](../../verification/maintainer-triage/community-repos-2026-12-09-34repos.json), [coverage ledger](../../verification/verified-patches/expansion/coverage-ledgers/c3-community-salt-split-tools-coverage.md)). Two of them are clean:

- `henn/qubes-app-split-ssh` (`1b1786f5bac9`, 6 tracked files, 43 stars): minimal split-SSH scripts (`qubes.SshAgent`, `rc.local_client`, `bashrc_client`, `qubes.SshAgent.policy`, `ssh-add.desktop_ssh_vault`, `README.md`). It creates the agent socket of the client inside `~user/` under `umask 177`, defaults the policy to `ask`, passes double-quoted arguments to `notify-send`, and documents in `README.md` that one agent connection is reused.
- `rustybird/qubes-split-dm-crypt` (`cd18d4232742`, 20 tracked files, 32 stars): strong isolation through an offline disposable. It uses `no_part_scan=Y` with `00-blockdev-parsing-disabled.rules`, verified by `CheckDeviceUnparsed`, bounded `head -c` reads, `--disable-keyring`, `qvm-run --service` from dom0 only without a policy a qube can reach, strict `^<vm>:dm-[0-9]+ ` device matching, and exact `LC_ALL=C grep -m 1 -Ex` validation of cipher, key and offset in `split-dm-crypt.Map`.

The test suites need `python3`, `pytest`, `git`, `gpg`, `rpm` and `rpmkeys`, `node`, `shellcheck`, `rsync`, `nft`, `cargo` and `rustc` with a cached `p9-0.3.2` and `tests/fixtures/p9_033/`, `pass`, `Xvfb`, `xprop`, `xwininfo`, ImageMagick `mogrify`, `xclip`, an unpatched checkout of `qubes-core-admin-linux`, and `sudo -n unshare -n` for the isolated `nft` and chrooted `rsync --daemon` checks. Their paths can be set with environment variables, and the suites and logs are in the audit workspace, not in this repository.

## Fix and upstream

The 12 patches are in [`patches/verified/expansion/c3-community-salt-split-tools/`](../../patches/verified/expansion/c3-community-salt-split-tools/README.md), with `SHA256SUMS.txt`. Some pull requests carry only part of a patch, or a smaller version of it.

| Item | State on 17 December 2026 |
|---|---|
| [`Rudd-O/qubes-shared-folders#29`][sf29] | Merged on 12 December and released the same day in v0.5.2 |
| [`Rudd-O/ansible-qubes#23`](https://github.com/Rudd-O/ansible-qubes/pull/23), issue [`#22`](https://github.com/Rudd-O/ansible-qubes/issues/22) | Merged and closed on 12 December |
| [`Rudd-O/qubes-pass#16`](https://github.com/Rudd-O/qubes-pass/pull/16) | Merged on 12 December |
| [`unman/shaker#36`](https://github.com/unman/shaker/pull/36) (the Git policy bypass), [`#37`](https://github.com/unman/shaker/pull/37) (the GitHub CLI key), [`#38`](https://github.com/unman/shaker/pull/38) (`git-qrexec` under bash) | Open, no maintainer comment |
| [`ben-grande/qusal#148`](https://github.com/ben-grande/qusal/pull/148), issue [`#147`](https://github.com/ben-grande/qusal/issues/147) | Open. ben-grande reviewed on 11 December, and the answer of 12 December came with the revised commit `5d329b7`. It was revised again on 16 December. |
| [`codewhitesec/qubes-keepass#14`][kp14] | Open |
| [`nil0x42/qubes-screenshooter#4`][ss4] | Open |

## Corrections

<a name="withdrawn-round-1-sub-claims-9-refuted-sub-claims-removed"></a>The first round made nine claims that later tests refuted. Eight stay withdrawn, and one of them turned out to be true under bash:

1. `shaker`, the background logger of `git-qrexec` racing for stdin. The withdrawal said that in non-interactive POSIX shells, `dash` and `bash`, a background pipeline with `&` reads `/dev/null`. That holds for `dash` only. On 12 December 2026 a test on bare-metal Qubes OS 4.3.2 showed that on clients whose `/bin/sh` is bash, every Fedora template, the `cat` of the logging pipeline reads the same input and diverts data meant for sys-git to `~/log2`, so clone, pull and push hang or fail ([proof](../../proofs/unman__shaker__git-qrexec-stdin/README.md)). The fix is [`unman/shaker#38`](https://github.com/unman/shaker/pull/38).
2. `shaker`, command injection through `in.sh` into net qubes or firewalls of higher trust and into `/rw/config/rc.local`: withdrawn. Untrusted output of `sys-net` only reaches `qvm-run` calls addressed back to `sys-net` itself, because other hops use `qvm-ls` in dom0. The `-p` (`rc.local`) option in `3isec-common/in.sh` hits an upstream `exit` before it runs. Only the expansion of `*` in the current dom0 directory into the `qvm-run` command line for `sys-net` was reachable.
3. `git-remote-qubes`, a framing bug between characters and UTF-8 bytes in `quotedlen`: withdrawn. Upstream `client.py` and `server.py` both counted characters and worked on UTF-8 paths. The one-sided change to a byte length in `client.py` of round 1 deadlocked UTF-8 paths and was reverted.
4. `git-remote-qubes`, traversal with `..`: withdrawn. Without a `QREXEC_SERVICE_ARGUMENT` bound by policy, the client chooses any repository path on the server by design. With a bound argument, the trusted argument overwrites `git_dir`.
5. `qubes-shared-folders`, a bypass of `DENY_ALWAYS`: withdrawn. No qrexec `allow` rule is written for a `DENY_ALWAYS` decision (0 allow rules), so the client can't call `ruddo.ConnectToFolder`. Checking `is_allow()` stays as defence in depth.
6. `qubes-url-redirector`, transfer of local files by the native helper through `qvm-open-in-vm`: withdrawn. On Qubes OS 4.3, `qvm-open-in-vm` routes `file:///...` to `qubes.OpenURL`, which accepts only `http`, `https` and `ftp`, and rejects `/etc/passwd#http://x` as a usage error (0 file transfers). Only the extension can call the native helper.
7. `qusal`, broken `nft` syntax from `DNS =` entries with inline comments: withdrawn. `#` starts a valid `nftables` comment. Only several `DNS =` lines, search domains and malformed IPs broke `60-sys-wireguard-nat`.
8. `qubes-sync`, a symlink escape through unmunged symlinks under `rsyncd`: withdrawn. Under `use chroot = yes`, the default when `rsync --daemon` runs as root, `rsyncd` never follows symlinks outside `/home/user/shared` (`escaped=no`, `leaked=0`). The `munge symlinks = yes` of round 1 broke legitimate relative symlinks on the server and was dropped.
9. `qcrypt`, `qcrypt close` hiding failures of `cleanClose` while layers stay mounted: withdrawn. `cleanClose` runs only without `--force`, where every failure path calls `B_E` of `blib` and exits non-zero (`exit 1`).

Removing `~/log` and `~/log2` was first described as debug-file clean-up only. Under bash it is the fix for the hang above.

## Code execution

A separate check asked whether any of these items gives control of the instruction pointer. None does: all 12 patched projects work in Python 3, POSIX shell and `awk`, or declarative `nftables` and Salt state files, with no native memory corruption.

<details>
<summary>Details of the code-execution check and how to reproduce it</summary>

All 12 patched third-party repositories work in Python 3, POSIX shell and `awk`, or declarative `nftables` and Salt state files: the Python `qfsd` 9p server of `qubes-shared-folders` with its `O_NOFOLLOW` traversal, `qubes-pass`, `ben-grande/qusal`, `unman/shaker`, `ansible-qubes`, `git-remote-qubes`, `qubes-url-redirector`, `qcrypt`, `qubes_ansible`, `qubes-screenshooter`, `qubes-keepass` and `qubes-sync`. There are `0` `ctypes` or `cffi` raw pointer writes and `0` native buffer overflows, and the 9 refuted injection claims of round 1 are withdrawn. Static AST and shell checks and boundary `pytest` tests confirm `PC_CONTROLLED = 0` before and after the fix. Verdict class A2.

The records: [the proof][pc-proof], its [JSON verdict][pc-verdict], the [matrix of all such proofs](../../verification/pc-control-proofs/README.md) (`M1` to `M12`), and the verbatim run in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt). To reproduce from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-18-expansion-51-56/tests/run_test.py
```

</details>

<details>
<summary>Review records</summary>

Round 3 of the two reviews gave 12 of 12 PASS. [`anthropic/claude-fable-5-2`](../../verification/verified-patches/expansion/reviews/fable-5-2-c3-community-salt-split-tools-review.md) mounted the real `qfsd` with the Linux kernel `9p` client in a throwaway VM, found 0 of 400 race escapes, withdrew the 9 refuted claims, passed 11 of 12 in round 2, and delivered the 3-line `qubes-pass` fixup for `[work]` and non-ASCII user IDs and the `mawk`-portable `qusal` fixup. [`google/gemini-4-carbon`](../../verification/verified-patches/expansion/reviews/gemini-4-carbon-c3-community-salt-split-tools-review.md) gave 12 of 12 PASS in round 3, across `gawk`, `mawk` and `busybox awk` (55 of 55) and real `pass` and `gpg` stores with `LC_ALL=C`. The [expansion ledger](../../verification/verified-patches/expansion/README.md) lists every step. The round-3 set also applies the wording corrections of the round-2 review, section 6.4 of its review file.

</details>

[sf29]: https://github.com/Rudd-O/qubes-shared-folders/pull/29
[kp14]: https://github.com/codewhitesec/qubes-keepass/pull/14
[ss4]: https://github.com/nil0x42/qubes-screenshooter/pull/4
[pc-proof]: ../../verification/pc-control-proofs/proofs/lane-18-expansion-51-56.md
[pc-verdict]: ../../verification/pc-control-proofs/verdicts/lane-18-expansion-51-56.json

Models used: finding and patches not recorded, patch review and fixups by Claude Fable 5.2, verification by Gemini 4 Carbon, end-to-end tests of the pull requests not recorded, text by Claude Opus 5.5.
