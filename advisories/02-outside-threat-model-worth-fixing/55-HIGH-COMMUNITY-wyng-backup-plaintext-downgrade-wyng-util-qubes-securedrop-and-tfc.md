# Wyng backups: whoever controls the backup storage can swap an encrypted archive for an unencrypted one, plus fixes for `wyng-util-qubes`, `Qubes-Community/Contents`, SecureDrop Workstation and TFC (8 patches)

Whoever controls the storage of your Wyng backups can replace an encrypted archive with an unencrypted one, and Wyng 0.8.1 accepts it without an error. It then restores data the attacker chose, and writes the next backup in cleartext without a passphrase. With `wyng-util-qubes`, such a forged archive can also make a restore in dom0 copy a root-only file into the `notes.txt` of a qube, which the next backup writes to the storage. If you use Wyng, run the self-check in [WORKAROUNDS.md, section 22][wa22], and update once a Wyng release with the maintainer's fix is out.

This is a security bug for users of Wyng, an opt-in third-party backup tool. The attacker controls the backup storage, for example a remote server or a backup drive. They break what the encryption of Wyng promises: that a restore returns the user's own data, and that the next backup stays encrypted. It needs Wyng with an encrypted archive. It was shown with the real `wyng` and `wyng-util-qubes` tools in a private namespace on Btrfs, with a stand-in for `qubesd`, not on a live dom0. The maintainer fixed it on his development branches on 13 December 2026, and no release has the fix yet. The page is here because Qubes OS doesn't ship Wyng, a third-party project, and issues no bulletins for it.

The other four patches, for `Qubes-Community/Contents`, SecureDrop Workstation, `securedrop-client` and TFC, are hardening and bug fixes with no security impact demonstrated.

| Status | 18 December 2026 |
|---|---|
| Rating | HIGH on this tracker's scale for Wyng users, MEDIUM or LOW for the rest |
| Affected | Wyng `v0.8.1` and `09alpha` at `f2cf5bd566`; `wyng-util-qubes` `09beta` at `885d3e82a2` and `10alpha` at `65a1b5f25b` |
| Shown by | The real Wyng tools in a private namespace, with a stand-in for `qubesd`. Not on a live dom0. |
| Fix | 8 patches in this repository. The maintainer's own fix is on the Wyng development branches. |
| Upstream | Wyng [issue #311][wyng311], opened and closed by the maintainer. No release has the fix yet. |
| Workaround | [WORKAROUNDS.md, section 22][wa22] |

## Wyng: the archive swap

### What happens

If whoever controls the backup storage replaces an encrypted Wyng archive with an unencrypted one (`ci = 00`) that carries its own UUID, stock Wyng 0.8.1 goes on with `rc=0` on `list`, `verify`, `receive`, `arch-check` and `send`. It restores bytes the attacker chose, and writes the next backup unencrypted without a passphrase. The only sign is one output line saying `Un-encrypted archive`. A plaintext `archive.ini` with the same UUID also succeeds (`rc=0`), although it needs the victim's UUID, which is inside the encrypted `archive.ini`. That works because `get_configs_remote()` catches `BadGzipFile` and deletes the encrypted local cache (`shutil.rmtree(arch_dir)`).

An unencrypted or downgraded archive can also list a volume ID such as `../../...`. Stock `wyng list` then creates directories outside `/var/lib/wyng` and writes bytes the attacker chose to `<dir>/volinfo`, a fixed file name capped at about 1.2 MB, before the hash checks fail.

The `09alpha` branch has the same swap, the same-UUID downgrade and the volume-ID traversal. Its upstream commit `ccdda94` added a `ci_mode` check, but the `DecodeError` it raises is caught by the same `except Exception:` block that deletes the cache. `_save_overview()` also wiped `cached`, because of a leading `/` in an `os.path.join`.

### What the patches change

The patches refuse a swap to an unencrypted archive: it aborts with exit code 3 and `AuthenticationError: Encrypted cache, not present on remote!`. They keep working with rotating encrypted drives without deleting the rollback caches of other drives, with read-only indexing, a deliberate new `arch-init`, `setproperty --prop=uuid`, restores on a fresh machine and self-repair of a damaged cache.

<details>
<summary>The other changes in the two <code>wyng-backup</code> patches</summary>

`tasket__wyng-backup.patch`, for `v0.8.1` (`0af2e76aad`): hardening and bug fixes, with no security impact demonstrated. It strips `S_ISUID`, `S_ISGID` and `S_ISVTX` in `LocalStorage.setperms()`, moves the FIFOs of the key agent into per-UID directories with mode `0700`, and hardens the quoting and target checks of `Destination` and `misc/sync-archive.py`. The `qubes://` and `qubes-ssh://` transports were reviewed by reading only. It also fixes the release of the LVM snapshot in `cleanup()`, `opts.vouch`, `show_exc`, and a walrus precedence bug.

`tasket__wyng-backup-09alpha.patch`, for `v0.9 alpha` (`f2cf5bd566`): hardening and bug fixes of the alpha branch, with no security impact demonstrated. It verifies chunk digests and AEAD decryption, and syncs the `mcrypto` and `datacrypto` counters in `_arch_sync()`. It replaces the `assert`-only checks of the V4 `archive.salt` KDF, which `python3 -O` strips, with explicit runtime and RAM bounds, and uses validated `Vol_...` IDs in `_arch_check --clean`. It isolates lock files (`/run/wyng.lock` as root, `/run/user/<uid>/wyng-agent-<uid>/` otherwise) and `wyng-debug` in per-UID directories with mode `0700`. It also fixes `arch-init`, `receive --save-to`, `delete` and the `time_start` refresh of `WyngContext` in the alpha command line. Upstream may split these functional repairs from the security hardening when merging.

</details>

<details>
<summary>How the Wyng swap was tested</summary>

Both patches are byte-identical (`cmp -s`) to the round-2 versions that both reviews passed.

`v0.8.1`: the real command line ran in a private namespace on Btrfs. Stock Wyng gave `rc=0` on `list`, `verify`, `receive`, `arch-check` and `send`. The patched version gave `rc=3` (`AuthenticationError`, `forged_restore=no`, `plaintext_leak=no`) for both the UUID swap and the same-UUID downgrade. That holds even after a read-only `list` on a machine with an existing `cached` index (scenario `S60`: `rc=3`). The traversal was blocked (`S40`: `dir_created_outside_cache=no`). The lifecycle and an empty-cache recovery on a fresh machine gave `0` failures (`S20`). All `26/26` probes of normal use gave `rc=0` (`S30`): rotating encrypted drives, a new `arch-init`, `--change-uuid`, the key agent, and paths with spaces and single quotes. A deliberate change from encrypted to unencrypted with a new `arch-init` gave `rc=0`, and so did the self-repair of a truncated cached `archive.ini` (`S50`). The source-bound `pytest` suite (`tests/test_tasket_wyng_backup.py`, `logs/tasket__wyng-backup-{pre,post}-fix.log`) fails before the fix and passes `7/7` after (`6` passed, `1` skipped when the optional `zstd` module is absent).

`09alpha`: the real command line ran in a private namespace on Btrfs, with private `/run` and `/tmp`. The UUID swap and the same-UUID downgrade were blocked (`rc=3` across `list`, `verify`, `receive`, `arch-check` and `send`, and `S60` with a read-only command first gave `rc=3`). The traversal was blocked (`S40`). The lifecycle and the recovery on a fresh machine gave `0` failures (`S20`). Rotating drives, a new `arch-init`, the key agent and paths with single quotes gave `rc=0` (`S30`). The deliberate change to unencrypted and the self-repair of a truncated cache gave `rc=0` (`S50`). The source-bound `pytest` suite (`tests/test_wyng_backup_09alpha.py`, `logs/tasket__wyng-backup-09alpha-{pre,post}-fix.log`, which needs the Python `zstd` module for `8/8`) fails before and passes `8/8` after. The test archives are isolated under the `tmp_path` of `pytest`, and the runtime entries of `09alpha` in `/tmp/wyngrpc/` and `/run/user/<uid>/wyng-agent-<uid>/wyng-debug/` are confined by private `/tmp` and `/run` mount namespaces.

</details>

### Known limits of the downgrade protection

1. Trust on first use: a fresh machine with no `/var/lib/wyng` cache that connects to an archive for the first time can't know whether that URL held an encrypted archive before. The administrator has to check the encryption of the archive separately before restoring or sending.
2. Deleted or damaged cache index: if `/var/lib/wyng/cached` is deleted by hand, or truncated or corrupted, while the `a_*` subdirectories remain, Wyng loses the mapping from URL to cache directory. It then can't detect a plaintext swap with a different UUID at that URL. Same-UUID swaps stay blocked by the `a_*` cache directory itself.
3. Encrypted and unencrypted archives alternating at one URL: alternating several encrypted backup drives at the same `--dest` URL works without flags, on both `main` and `09alpha`. Mixing one encrypted and one unencrypted drive at exactly the same URL without `arch-init` is refused by design. Use different `--dest` paths for encrypted and unencrypted archives.
4. Damage to the first 17 bytes of the cached `archive.ini` together with a swap: the self-repair of a damaged cache relies on the first 17 bytes (`[WYNG03]\nci = 35\n`) of `/var/lib/wyng/a_*/archive.ini` as the local record that the archive was encrypted. If that cached file is missing, empty or damaged within those bytes, or the `a_*` directory is missing, at the same time as the storage swaps in an unencrypted archive, both kinds of swap are accepted. Truncation or corruption after byte 17, for example at 24 or 60 bytes, flipped ciphertext bytes or salt damage, keeps the protection.
5. Other spellings of `--dest`: the cache index compares the literal `--dest` string (`dest.spec`). The same destination spelled differently, with or without a trailing slash, `file:///...` against `file:/...`, `/./` or `//`, doesn't match the earlier entry. That allows a plaintext swap with a different UUID on first contact under the new spelling. Same-UUID swaps stay blocked by the `a_*` directory. Use one spelling of the `--dest` URL.
6. Upgrading after read-only contact only: an archive that unpatched Wyng only ever read (`list`, `verify`, `receive`, `arch-check`) has no entry in `/var/lib/wyng/cached`. A swap with a different UUID before the first contact with patched Wyng is accepted on that transition. After one read or write with patched Wyng, the URL is indexed and swaps are refused.
7. Upgrading after an earlier deliberate swap: if a user had replaced an encrypted archive with an unencrypted one at the same `--dest` URL under unpatched Wyng, patched Wyng refuses that unencrypted archive with `Encrypted cache, not present on remote!`, also with `--remap` and `--force-allow-rollback`. The stale encrypted `a_*` directory is still referenced in `/var/lib/wyng/cached`. To recover, confirm that the archive at `--dest` is meant to be unencrypted, then delete the stale directory `/var/lib/wyng/a_<id>` by hand.

## `wyng-util-qubes`: symlinks in restored metadata

This needs a metadata volume that can be forged, which means an unencrypted archive or the Wyng downgrade above. Stock `get_qubes_metadata()` runs a raw `tar -xzf` on `qmeta.tgz`, and `_do_restore()` copies `notes.txt` and `firewall.xml` with `shutil.copy2`, which follows symlinks. So a forged symlink in `qmeta.tgz` makes the restore in dom0 copy a root-only file into `/var/lib/qubes/appvms/<vm>/notes.txt`, from where the next backup writes it to the storage. The `10alpha` branch has the same unfiltered `tar -xzf` and the same restore copy.

A [multi-step check][chain] modelled the whole chain, from the Wyng swap through the `qmeta.tgz` symlink to `notes.txt` ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)). It showed a root file leaving dom0 through `notes.txt` before the fix. The fixed output file names prevent overwriting startup files such as `.bashrc` or `/etc/qubes-rpc` in dom0, and each of the `wyng-backup` and `wyng-util-qubes` patches blocks its stage on its own.

<details>
<summary>The other changes in the two <code>wyng-util-qubes</code> patches</summary>

`tasket__wyng-util-qubes.patch`, for `main` (`v0.9 beta`, `885d3e82a2`):

Passphrase expansion in the Python API (`--passcmd=echo $WYNGPASS`) and the position of `--`: this affects only Python programs that pass `passphrase=` to `WyngQubesContext`. The command-line tool never takes this path, because Wyng asks for the passphrase directly. The unquoted `echo $WYNGPASS` expanded globs, collapsed spaces and stripped a leading `-n`. The patch inserts `--passcmd=/usr/bin/printenv WYNGPASS` at argument index 1, ahead of `--`, so that `verify`, `prune` and `delete` through the API work. Archives created through the old API with a passphrase containing globs, spaces or a leading dash must be opened once with the string as the shell altered it, or created again.

Scoped XML checks and the quarantine tag, with no security impact demonstrated: the patch validates only the active `qubes.xml` that `Core3Qubes` parses, through `xml.parsers.expat`. `lxml 4.9.4` resolves external `file://` entities into feature values of qubes, while `lxml 5.2.1` and later refuse external entities by default; the `python3-lxml` version of a live dom0 wasn't checked. Truncated historical copies `/var/lib/qubes/backup/qubes-*.xml` and user `.xml` files therefore never lock users out of `list --session`, `verify` or `restore`. A malformed `firewall.xml`, or one with a `DOCTYPE`, fails only its own qube (`rc=2`, the bad `firewall.xml` not installed), while the healthy qubes of the same restore finish. The Qubes tag `backup-restore-in-progress` stays on a qube when a settings step or a metadata step of `_do_restore()` fails for it. For an existing qube whose data `receive` fails before the settings loop runs, the tag isn't added yet, as in stock; newly created qubes keep the tag added at creation. The patch also validates dotted Qubes 4.3 qube names (`debian-12.1`) and builds `qmeta.tgz` without `shell=True`.

`tasket__wyng-util-qubes-10alpha.patch`, for `10alpha` (`v1.0 alpha`, `65a1b5f25b`): the `echo $WYNGPASS` problem is already gone upstream there, because `10alpha` calls `wyng09lib` in the same process. Round 3 applies the same scoped XML check, validating only the active `qubes.xml` before `Core3Qubes` parses it with `lxml`. That is a real defence against external entities on `lxml` before 5.0, such as `4.9.4`, and hardening on `5.0` and later, such as `5.2.1`. A malformed or `DOCTYPE`-bearing `firewall.xml` fails only its own qube. The patch keeps `backup-restore-in-progress` with the same scope as above, validates dotted qube names, builds `qmeta.tgz` without `shell=True`, passes `util_args` and a `passphrase` of type `str` or `bytearray` through `--check-after-send`, avoids `os.chdir()` on import, and closes `wyng_ctx` cleanly in `WyngQubesContext.close()`.

Round 3 integrated two 11-line fixups into both patches. They limit the XML `DOCTYPE` and `ENTITY` validation to the active `qubes.xml`, and limit a bad `firewall.xml` to its own qube, so that truncated historical copies never lock users out of honest backups.

</details>

<details>
<summary>How the <code>wyng-util-qubes</code> fixes were tested</summary>

Both branches ran through the real command line and the Python API, in a private namespace on Btrfs. The `main` branch used the real `wyng` and the real `Core3Qubes` with `lxml 4.9.4` and `5.2.1`, and `10alpha` used the real `wyng09lib` (`wyng09a`) and the real `Core3Qubes` (`lxml.etree`). A stand-in replaced `qubesd`.

- Case `2(a)`: external, internal, parameter, bare and UTF-16 `DOCTYPE` declarations in the active `qubes.xml`, and a symlink `notes.txt`, were rejected (`rc=1`, nothing leaked, on `lxml 4.9.4` and `5.2.1`).
- Case `2(b)`: an honest encrypted archive with a truncated `/var/lib/qubes/backup/qubes-old.xml`, a 0-byte `qubes-empty.xml`, a non-XML `custom.xml` and a `page.xml` with `<!DOCTYPE html>` works on `backup`, `list --session`, `verify` and `restore` (`rc=0`, `3/3` SHA-256 volume matches). That includes restoring a round-2 archive that round 2 had locked out, and on `10alpha` it works through the command line and the API.
- Case `2(c)`: a batch `restore vm-bad vm-good` with a truncated, empty or `DOCTYPE` `firewall.xml` on `vm-bad` returns `rc=2` (`err_domains=['vm-bad']`). It rejects `vm-bad/firewall.xml` and keeps `backup-restore-in-progress` on `vm-bad`, while `vm-good` restores cleanly.

The source-bound `pytest` suites (`tests/test_tasket_wyng_util_qubes.py`, `tests/test_wyng_util_qubes_10alpha.py`) fail before the fix and with the round-2 version, and pass with round 3: `6/6` and `4/4`. The temporary directories of the tests are isolated under `tmp_path`, and the runtime directories `/tmp/wyngrpc/` and `/run/user/<uid>/` of `wyng09lib` by private mount namespaces.

A first-round claim about `10alpha` stays refuted: `RuntimeError: Set changed size during iteration` doesn't happen with the real `qubesadmin`, whose `Tags.__iter__` iterates over a list.

</details>

## `Qubes-Community/Contents`: a VPN guide whose kill switch fails open, and old helper scripts

The repository has been read-only upstream since August 2023 (GitHub `master`, `bb88fb9597`). Its ExpressVPN kill-switch guide for a VPN qube is also listed in [`03-community-vpn-guides-leaks/`](../03-community-vpn-guides-leaks/README.md). Users should also be pointed to the active copy of the guide on the Qubes OS Forum.

The old `iptables -I FORWARD` snippet fails open for IPv4 when the `iptables` binary is missing. With `iptables-nft` installed, the old IPv4 rules still block. It fails open for IPv6 when IPv6 is enabled on the qube, which isn't the Qubes default. The patched `nftables` rules block cleartext IPv4 and IPv6 on `eth0`, and drop all forwarded IPv6, also over the tunnel. They guard `ip6 qubes` with `nft list table ip6 qubes`, so VPN qubes with IPv6 disabled show no error. The patch also fixes the typo `www.qubes.org`.

The frozen dom0 helper scripts and build recipes also get fixes. `qvm-copy-to-vm2.sh` had its redirection the wrong way round, so it overwrote the local path instead of writing into the qube. `qvm-copy-to-dom0.sh` quoted `"~/QubesIncoming"`, which created a literal `./~`. `mount_lvm_image.sh` used a racy 5-second `qvm-ls` diff. It now creates and starts (`qvm-start`) a dedicated named disposable before `qvm-block attach`, then detaches it (`qvm-block detach`) and halts it (`qvm-shutdown --wait --force \|\| qvm-kill`) before `qvm-remove` and the QubesDB clean-up. This needs one run in a live dom0. `qvm-screenshot-to-clipboard` uses `mktemp -d`, and `build-archlinux.sh` and `iaq.adoc` fail closed on `git verify-commit`.

Shown by: the patch is byte-identical (`cmp -s`) to the round-2 version. A real-packet test in network namespaces with `nftables` and `tcpdump` loaded the unmodified upstream `origin/release4.3` files `qubes-ipv4.nft` and `qubes-ipv6.nft` (`v6on`) and `qubes-ipv6-disabled.nft` (`v6off`). It gave `0` stderr lines, `0` cleartext IPv4 or IPv6 packets on `eth0` across all probes, and `3/3` ICMP and `1/1` TCP SYN IPv4 packets forwarded through `tun0` while the VPN was up. A stateful model of the `qvm-*` lifecycle (`qvm-start`, `qvm-block attach`, the session, `qvm-block detach`, `qvm-shutdown`, `qvm-remove`), `shellcheck -S warning` and the `pytest` suite (`tests/test_qubes_community_contents.py`, `logs/Qubes-Community__Contents-{pre,post}-fix.log`) fail before the fix and pass `7/7` after (`leftover_vms=0`).

## SecureDrop Workstation, `securedrop-client` and TFC

### `securedrop-client` (`72630be6f5`, GitHub `main`)

`securedrop.Proxy`, between `sd-app` and `sd-proxy`: the patch validates `X-Request-ID` without regard to case and rejects malformed mixed-case or duplicate `X-Request-ID` headers. It parses the HTTP method before syslog formatting, caps JSON responses that aren't streams at 10 MB, and checks null handles and frees the `qdb_read()` buffers of libc in `config_qubesdb.rs`.

`securedrop-export`: `safe_extractall()` rejects FIFOs, device nodes, escaping links and oversized tarballs. It uses the PEP 706 `filter="data"` on Python 3.12 and later, with an automatic fallback on the Python 3.11.2 of Debian 12. It normalises validated absolute member paths inside `dest`, and enforces `0o700` on extracted empty and leaf directories, which the `data_filter` of Python 3.12 and later otherwise leaves at `0o777 & ~umask`.

Hardening inside one qube for `sd-log` and the Electron client, with no boundary between qubes crossed: `os.makedirs(logs_root)` stays inside the `try:` block of `log_saver.main()`, so permission errors exit cleanly with code `1`. The patch validates dotted Qubes 4.3 qube names (`debian-12.1`), fixes the clean-up of `openfiles.values()`, adds `--` to `qvm-open-in-vm`, and hardens `app/src/main/{export,crypto,index}.ts`. `crypto.ts` caps gunzip decompression at 500 MiB. The TypeScript changes were reviewed by reading and static checks, not run.

Shown by: byte-identical (`cmp -s`) to the round-2 version. With the compiled Rust binary, all upstream test suites pass (`logs/upstream-securedrop-client.log`): `log/tests` `21/21`, `export/tests` `110` passed and `14` skipped, `proxy` `cargo test --locked` with `-D warnings` `6/6` and `0` warnings, and `proxy/tests` against the compiled binary `30/30`. The source-bound and binary `pytest` suite (`tests/test_securedrop_client.py`) fails before the fix and passes `5/5` after. All temporary Cargo `target/` directories were deleted.

### `maqp/tfc` (`ab76f2d8a8`, GitHub `master`)

A memory exhaustion on a sequence gap and a recovery problem after a link outage, with no security impact demonstrated: in the threat model of TFC, the Networked Computer can already drop all traffic. The stock Receiver and Relay dispatchers allocate `range(expected_packet_number, packet_number)` before they validate a packet. That raises `MemoryError`, or triggers the OOM killer without a memory cap, on huge sequence gaps while resend tracking is active. A single malformed frame with number `2^64 - 1` then locks out all later packets. With the patch, sequence tracking resynchronises after validation, so valid packets after a real outage of more than `5,000` packets get through (`4/4` delivered) instead of being dropped until a restart.

Hardening of the Qubes `qrexec` writer, the fragment cache and path validation: `qubes/writer.py` caps frames at `1 MiB` toward Destination and `256 MiB` toward Networker. It caps the queue of unread packet files at `10,000`, dropping the excess instead of filling the disk, and stages files atomically with `os.link` and `os.replace`. The patch bounds multicast fragment counts and senders, confines the base26 IDs of `load_cached_file()` and `Nick("..")`, and refreshes all `254/254` BLAKE2b digests in `install/pinned_hashes.txt` and `PINNED_HASHES_DIGEST` in `install/install.sh`. The upstream detached PGP signature `install/install.sh.asc` won't verify over a modified `install.sh` until upstream signs it again.

Shown by: byte-identical (`cmp -s`) to the round-2 version. The source-bound `pytest` suite runs with a mandatory `2 GiB` `RLIMIT_AS` cap (`tests/test_maqp_tfc.py` under `prlimit --as=2147483648`). It fails before the fix with `MemoryError` in under a second, and with no OOM on the host, and passes `7/7` after, with `254/254` BLAKE2b hashes verified. Outages of `5,001` and `19,999` packets both deliver `4/4` packets, and a gap of `2^40` with resend tracking delivers `2/2` without `MemoryError`. The `reed_solomon` Rust crate builds cleanly (`cargo test` compiles, and the crate has `0` unit tests).

### `securedrop-workstation` (`0b340c0141`, GitHub `main`)

Both reviews passed this in rounds 1, 2 and 3, as hardening and bug fixes. No Qubes boundary is crossed, and no security impact was demonstrated.

File modes in dom0 and alignment of the developer script: `tails_import.py` writes `sd-journalist.sec` and `config.json` directly with mode `0600`, without leaving copies in `/tmp`. dom0 has one user, and `/tmp` is a tmpfs. The developer helper `scripts/configure-environment.py` (`make dev`, `staging`) now matches the `%post` of the production RPM: it leaves `sd-journalist.sec` out of `/srv/salt/securedrop_salt/` and sets `config.json` to mode `0600`.

USB export and input hardening: `copy_pub_key_to_usb()` in `files/securedrop-submission-key.py` now works with USB labels that contain spaces. It rejects normalised paths outside `/media` or `/run/media`, symlink targets, and newlines in organisation names, and passes `--no-options` to `gpg` on the home directories of Tails USB drives.

A stricter PGP key check: `confirm_submission_privkey_fingerprint()` parses `gpg2 --with-colons` in an isolated `GNUPGHOME`, so only a single matching primary secret key passes. Files with several keys or extra public key blocks are rejected.

Shown by: byte-identical (`cmp -s`) to the versions that both reviews passed in rounds 1 and 2. The local upstream test suite (`logs/upstream-securedrop-workstation.log`) gives `257` passed, `2` expected refusals by the `sudo` guard, and `238` skipped because they need dom0, the same as stock `0b340c0`. The source-bound `pytest` suite (`tests/test_securedrop_workstation.py`) fails before the fix and passes `5/5` after. A rebased diff for `3adb253708` is [`16-securedrop-workstation-rebased-3adb253708.diff`](../../patches/verified/full-tcb-20261210/16-securedrop-workstation-rebased-3adb253708.diff), and a direct notice went to the maintainers on 10 December 2026.

## How it was shown

The kinds of evidence are kept apart: command-line runs of the real tools in private namespaces on Btrfs, real packets in network namespaces with `nftables` and `tcpdump`, tests of compiled binaries, source-bound unit tests, models with stand-in `qvm-*` scripts, and reading the source. Nothing ran in a live Qubes dom0. A single read-only query of a dom0 package version in round 2 failed because the lab's dom0 console channel refused the connection, and the lab VM was left untouched as the lab rules require.

The audit covered the top 9 Qubes community repositories, from 1,328 GitHub stars down to deprecation tombstones, with 1,219 tracked files (223,573 newline-terminated lines, 223,742 physical lines). It also covered 2 active pre-release branches on Codeberg: `wyng-backup` `09alpha` (`f2cf5bd566eb06115c5e5cda69ef31ae396ccbd1`, pushed 8 December 2026, `src/wyng09a`, 6,660 lines) and `wyng-util-qubes` `10alpha` (`65a1b5f25b94d970d464df85cd018e476b35c3d9`, pushed 6 December 2026, `src/wyng-util-qubes`, 876 lines). The [manifest of the 34 community repositories](../../verification/maintainer-triage/community-repos-2026-12-09-34repos.json) and the [coverage ledger](../../verification/verified-patches/expansion/coverage-ledgers/c1-top-community-coverage.md) list them.

Of the 9 repositories, 6 got a patch and 3 are clean deprecation tombstones that point to `freedomofpress/securedrop-client`, which is audited above:

| Repository and commit | Content |
|---|---|
| `securedrop-export` at `d917139929f1` | One `README.md` of 125 bytes, pointing to `export/` |
| `securedrop-log` at `7b169265165b` | One `README.md` of 125 bytes, pointing to `log/` |
| `securedrop-proxy` at `13a53a2f435f` | A `README.md` of 125 bytes pointing to `proxy/`, plus a historical SQLite `.coverage` database of 53,248 bytes with six developer path records, not sensitive and with no executable code |

The full commit IDs are `d917139929f137f0b122bdcdcefbb6cdb3420ae9` for `securedrop-export`, `7b169265165bfb9fab3a2a484a89317cc84fed6d` for `securedrop-log` and `13a53a2f435f415f7c05691807c92526f6f919e8` for `securedrop-proxy`.

Every patch applies cleanly with `git am --whitespace=error` on a fresh `git clone --no-hardlinks` of its upstream commit, with the author line `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` and one `Co-authored-by:` trailer. The 8 `pytest` suites have `7`, `8`, `6`, `4`, `7`, `5`, `7` and `5` tests. The patches are in [`patches/verified/expansion/c1-top-community/`](../../patches/verified/expansion/c1-top-community/README.md), with `SHA256SUMS.txt`. The coverage table, the test suites and the logs named above are in the audit workspace, not in this repository.

## Fix and upstream

The Wyng finding was mailed directly to the maintainer on 10 December 2026, because this audit has no Codeberg account. The maintainer, Chris Laprise, answered on 11 December and opened [`tasket/wyng-backup#311`][wyng311] on Codeberg with a mitigation. He closed it on 13 December after patching his development branches. With [his change](https://codeberg.org/tasket/wyng-backup/commit/736a4b1654cece8302ed72149bdac765504798bb), Wyng exits with an error on an unencrypted archive unless `--encrypt=off` is given for each access. His two commits, [`736a4b1654`](https://codeberg.org/tasket/wyng-backup/commit/736a4b1654cece8302ed72149bdac765504798bb) and [`b0e1597237`](https://codeberg.org/tasket/wyng-backup/commit/b0e1597237021b29de3f393e805777d282b0f904), are on the `08beta` branch, and the `09alpha` branch has the first of them as `a25784208b`. No release has the fix yet: the newest tag is `v0.8.1`, from 31 May 2026. This audit hasn't tested his change.

The other patches weren't filed upstream, apart from the notice to the SecureDrop Workstation maintainers.

## Corrections

Two claims have been narrowed. The chain from the Wyng swap to the `wyng-util-qubes` symlink was shown with the real `wyng` and `wyng-util-qubes` against a stand-in for `qubesd` in a private namespace, not on a live dom0. The reviewer's confirmation of the swap and the symlink leak on `main` and `09alpha` used the same setup, with dom0 never contacted, so it isn't a live Qubes result either.

## Code execution

A separate check found no control of the instruction pointer: the Wyng and `wyng-util-qubes` flaws are logic errors in Python 3 about archive authentication and file extraction, with no native memory corruption.

<details>
<summary>Details of the code-execution check and how to reproduce it</summary>

The Wyng swap and downgrade (`wyng-backup` `v0.8.1` and `09alpha`) and the `qmeta.tgz` symlink and XML `DOCTYPE` flaws of `wyng-util-qubes` are pure Python 3 defects in cryptographic binding and file extraction: `0` `ctypes` or `cffi` pointer writes and `0` `eval` or `exec`. The Python-API `--passcmd=echo $WYNGPASS` of `wyng-util-qubes` expanded globs and spaces through the `shlex.split` of Wyng without running a shell command, and the fix replaces it with `/usr/bin/printenv WYNGPASS`. Static Python AST checks (`py_ast_boundary_check.py`) and boundary `pytest` runs confirm `PC_CONTROLLED = 0` before and after the fix. Verdict class A2.

The records: [the proof][pc-proof], its [JSON verdict][pc-verdict], the [matrix of all such proofs](../../verification/pc-control-proofs/README.md) (`M1` to `M12`), the verbatim run in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt), and the [multi-step chain proof][chain] with [Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt). To reproduce from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-18-expansion-51-56/tests/run_test.py
```

</details>

<details>
<summary>Review records</summary>

Round 3 of the two reviews gave 8 of 8 PASS. [`anthropic/claude-fable-5-2`](../../verification/verified-patches/expansion/reviews/fable-5-2-c1-top-community-review.md) confirmed the Wyng swap and the `wyng-util-qubes` symlink leak with the real tools on `main` and `09alpha`, passed 6 of 8 in round 2, and delivered the two 11-line round-3 fixups. [`google/gemini-4-carbon`](../../verification/verified-patches/expansion/reviews/gemini-4-carbon-c1-top-community-review.md) gave 8 of 8 PASS in round 3, across an 11-scenario Btrfs command-line suite and multi-qube batch restores. The [expansion ledger](../../verification/verified-patches/expansion/README.md) lists every step.

</details>

[wa22]: ../WORKAROUNDS.md#22-third-party-wyng-encrypted-backups-wyng-backup--wyng-util-qubes-plaintext-archive-swap-self-check
[wyng311]: https://codeberg.org/tasket/wyng-backup/issues/311
[chain]: ../../verification/pc-control-proofs/proofs/lane-24-chain-windows-qwt-and-restore-wyng.md
[pc-proof]: ../../verification/pc-control-proofs/proofs/lane-18-expansion-51-56.md
[pc-verdict]: ../../verification/pc-control-proofs/verdicts/lane-18-expansion-51-56.json

Models used: finding and patches not recorded, patch review, round-3 fixups and tests by Claude Fable 5.2, verification by Gemini 4 Carbon, text by Claude Opus 5.5.
