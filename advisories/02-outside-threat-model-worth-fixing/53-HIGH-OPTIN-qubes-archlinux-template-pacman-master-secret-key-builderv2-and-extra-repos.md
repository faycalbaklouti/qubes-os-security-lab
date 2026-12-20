# The opt-in Arch Linux template ships its pacman master secret key, and 11 fixes for Qubes build, signing and prototype repositories (12 patches across 15 repositories)

The published Qubes Arch Linux templates contain the private half of their pacman master key on the root disk. Anyone can take that key from the public template RPM and sign packages that pacman in the template accepts as trusted. If you have an `archlinux` template, run the [self-check](#am-i-affected) and re-create its keyring as shown below. The other 11 patches fix build and signing tools, unreleased prototypes and legacy repositories.

This is a security bug for users of the opt-in Arch Linux community template. An attacker who can deliver packages to the template, for example through a malicious mirror, can sign them with the published key. Pacman in the template then trusts them. The HTTPS transport to the mirror is the only barrier left. It needs the community template, which isn't installed by default. It was shown on the files of the published R4.3 template RPM in an Arch Linux container: pacman accepted a forged package signed with the leaked key, and refused it after the remediation. No remote compromise was demonstrated. The Qubes maintainers labelled [#11350][i11350] `security` and `P: major`. Community templates lack Qubes security support, so this bug gets no bulletin and belongs here.

The other 11 repositories don't run in a default Qubes OS R4.3 dom0 or qube. Their fixes are hardening and reliability work on build hosts, prototypes and old releases.

| Status | 20 December 2026 |
|---|---|
| Rating | HIGH on this tracker's scale for users of the opt-in Arch Linux template, MEDIUM or LOW for the rest |
| Affected template | `qubes-template-archlinux-4.3.0-202608190001` (R4.3 `templates-community-testing`) and `4.2.0-202309141139` (R4.2 `templates-community`) |
| Shown by | The files of the published template RPM in an Arch Linux container, and both template images booted under plain KVM. On 12 December 2026 also the published R4.3 template on bare-metal Qubes OS 4.3.2 ([record][r11350]). |
| Fix | 12 patches in this repository; for installed templates, the keyring steps below |
| Upstream | [#11350][i11350] and [`qubes-core-agent-linux#712`][pr712] are open. [`qubes-builder-archlinux#83`][pr83] was merged on 19 December 2026 ([details](#fix-and-upstream)) |
| Workaround | Re-create the keyring of every Arch Linux template, clone and standalone |

## The Arch Linux template

### <a name="1-am-i-affected-self-check-run-as-root-inside-the-archlinux-templatevm"></a>Am I affected?

Run this as root inside the `archlinux` template:

```bash
mkdir -p /mnt/root-check
mount --bind / /mnt/root-check
find /mnt/root-check/etc/pacman.d/gnupg/private-keys-v1.d -type f -size +0c ! -name README -ls
umount /mnt/root-check && rmdir /mnt/root-check
pacman-key --finger pacman@localhost
```

A template is affected if `find` lists a non-empty `*.key` file of about 3,789 bytes on the disk underneath. For `qubes-template-archlinux-4.3.0-202608190001` that is `88F86644797BFA44B3B740C4E0B2C31590A66331.key`, with the `Pacman Keyring Master Key` fingerprint `3FF9 24EE A035 1AFC 5418  560C 1EFE B636 D533 71BA`. If `find` prints nothing, there are 0 `.key` files on disk: the template isn't affected or was already fixed.

### Re-create the keyring

Run this as root inside the `archlinux` template:

```bash
gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null || true
if mountpoint -q /etc/pacman.d/gnupg/private-keys-v1.d; then
    umount /etc/pacman.d/gnupg/private-keys-v1.d
fi
chattr -R -i /etc/pacman.d/gnupg/private-keys-v1.d 2>/dev/null || true
shred -u /etc/pacman.d/gnupg/private-keys-v1.d/*.key 2>/dev/null || true
rm -rf /etc/pacman.d/gnupg

install -d -m 0755 /etc/pacman.d/gnupg
install -d -m 0000 /etc/pacman.d/gnupg/private-keys-v1.d
chattr +i /etc/pacman.d/gnupg/private-keys-v1.d
lsattr -d /etc/pacman.d/gnupg/private-keys-v1.d    # must show an "i": nothing can then be written to this directory on disk
mount /etc/pacman.d/gnupg/private-keys-v1.d   # mounts the ramfs entry from /etc/fstab

pacman-key --init
pacman-key --add /usr/share/pacman/keyrings/qubesos-vm.gpg
pacman-key --populate archlinux qubesos-vm
gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null || true
```

`pacman-key --populate` prints `gpg: error reading key: No public key`, twice on a 4.3 template and once on 4.2. These lines appeared in every test run, and the resulting keyring was correct each time.

Run the update of the next section (`pacman -Syu`) before you shut down: while the new master key is still in RAM, a newer `archlinux-keyring` package can add its keys. Then shut down the `archlinux` template (`poweroff`, or `qvm-shutdown --wait archlinux` from dom0), and restart the qubes based on it, so that the master key in `ramfs` is wiped from RAM.

Repeat these steps in every clone of the template and in every standalone made from it, because each has its own copy of the keyring. The steps stop pacman from trusting the published key from now on. They can't tell whether a package signed with that key was installed before.

After every later boot the template has no pacman master key. That is the design: the key lives in RAM only. Signature checks of packages keep working. But when an update brings a newer `archlinux-keyring`, pacman prints `==> ERROR: There is no secret key available to sign with.`, and the new packager keys aren't added. To add them, run this in the same session:

```bash
mountpoint -q /etc/pacman.d/gnupg/private-keys-v1.d || mount /etc/pacman.d/gnupg/private-keys-v1.d
pacman-key --init
pacman-key --populate archlinux qubesos-vm
```

Each such `pacman-key --init` adds one more "Pacman Keyring Master Key" to the public keyring. Its secret half is gone again after shutdown.

### Check the result

```bash
mkdir -p /mnt/root-check
mount --bind / /mnt/root-check
find /mnt/root-check/etc/pacman.d/gnupg/private-keys-v1.d -type f -size +0c ! -name README | wc -l
umount /mnt/root-check && rmdir /mnt/root-check
pacman-key --list-keys "Qubes OS"
pacman -Syu
```

Expected: `0` key files on the root disk underneath, and `[  full  ]` trust on `Qubes OS 4.3 Archlinux Packages Signing Key` (`F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0`). On a 4.2 template the key is `Qubes OS 4.2 Archlinux Packages Signing Key` (`E5001C1D49BE9129DEEC06284C6270146C463D90`). `pacman -Syu` should give no signature error. If `pacman -Syu` runs in a later boot and upgrades `archlinux-keyring`, the one `There is no secret key available to sign with` message described above is expected.

### Why the key is there, and what the steps take care of

`arch-chroot-lite` (line 91) called `setup_volatile_secret_key_dir` without `"$1"`. So the build left an unprotected `Pacman Keyring Master Key <pacman@localhost>` secret key file on the root disk of the template. Patching `qubes-builder-archlinux` protects future template builds. A template that is already installed keeps the key until its keyring is re-created.

The steps above were tested in a real Arch Linux `pacman` 7.1.0 container, against the files extracted from the Qubes-signed `qubes-template-archlinux-4.3.0-202608190001.noarch.rpm` (`tests/test_archlinux_user_remediation.sh`, `logs/qubes-builder-archlinux-user-remediation.log`). That test showed three details that a safe remediation needs:

1. In a running template, `/etc/fstab` mounts an empty `ramfs` over `/etc/pacman.d/gnupg/private-keys-v1.d` at boot. Checking that directory directly shows 0 files even when the `.key` file sits underneath on the root disk. Binding `/` for a moment (`mount --bind / /mnt/root-check`) shows the root filesystem underneath without unmounting the `ramfs`. Don't rely on the `ramfs` being there: when the published 4.2 template image was booted under KVM in a lab (not under Qubes), the `ramfs` was missing in 8 of 11 boots. That image's `/etc/fstab` also lists `/proc/xen` while the mount unit for it is masked, so `local-fs.target` doesn't start. Whether the same happens under Qubes wasn't tested. The bind-mount check gives the right answer either way.
2. Keep the new master key in `ramfs`, never on disk. Before deleting `/etc/pacman.d/gnupg`, unmount `/etc/pacman.d/gnupg/private-keys-v1.d`, so that the leaked `.key` file underneath is really removed and `rm -rf` doesn't fail with `Device or resource busy`. Then create `/etc/pacman.d/gnupg/private-keys-v1.d` again with mode `0000`, mark it immutable (`chattr +i`), and mount the `ramfs` again before running `pacman-key --init`. The new master private key then stays in RAM and is gone when the template shuts down.
3. The installed Qubes Arch Linux template ships `archlinux.gpg` and `qubesos-vm.gpg` in `/usr/share/pacman/keyrings/`, not `qubes.gpg`, and `qubesos-vm.gpg` is ASCII-armored. `pacman-key --add /usr/share/pacman/keyrings/qubesos-vm.gpg` followed by `pacman-key --populate archlinux qubesos-vm` imports the Qubes repository signing key and locally signs all trusted Arch and Qubes keys (`[  full  ]` trust).

<details>
<summary>Verbatim container output: the forged package is accepted before the remediation and refused after it</summary>

This is `logs/qubes-builder-archlinux-user-remediation.log`:

```text
========================================================================
STEP A: END-USER SELF-CHECK (BEFORE REMEDIATION, WITH ramfs MOUNTED)
========================================================================
1. Naive check directly on /etc/pacman.d/gnupg/private-keys-v1.d (hidden by ramfs mount!):
   visible files in ramfs: 0
2. Correct self-check via temporary bind-mount of / (reveals underlying TemplateVM root disk!):
   AFFECTED: underlying disk has /mnt/root-check/etc/pacman.d/gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key (3789 bytes)
3. Active pacman master key fingerprint BEFORE remediation:
   pub   rsa4096 2026-08-19 [SC]
         3FF9 24EE A035 1AFC 5418  560C 1EFE B636 D533 71BA
   uid           [ultimate] Pacman Keyring Master Key <pacman@localhost>
4. Pre-remediation test: does pacman install a forged package signed with the leaked template key?
   PRE-REMEDIATION VULNERABLE: pacman ACCEPTED rogue-poc (exit 0, flag=pwned-by-leaked-template-key)

========================================================================
STEP C: POST-REMEDIATION VERIFICATION
========================================================================
1. Underlying root disk check via bind-mount of / (must have 0 private key files!):
   non-empty key files on underlying disk: 0
2. Simulate TemplateVM shutdown (unmount ramfs, remount fresh empty ramfs as on next boot):
   active secret keys after reboot: 0
3a. Qubes OS R4.3 Arch repository signing key trust AFTER remediation:
   pub   ed25519 2024-04-17 [SC]
         F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0
   uid           [  full  ] Qubes OS 4.3 Archlinux Packages Signing Key
3. Active pacman master key fingerprint AFTER remediation (newly generated ephemeral key, public part only):
   pub   rsa4096 2026-12-09 [SC]
         38AB 68EA 7AE2 3F50 EF94  1DB4 58F8 A006 51A7 5AC9
   uid           [ultimate] Pacman Keyring Master Key <pacman@localhost>
4. Post-remediation test 1: forged package signed with the LEAKED published-template key MUST BE REFUSED:
   rogue-poc pacman exit status: 1; flag installed: NO
     :: Import PGP key 1EFEB636D53371BA, "attacker"? [Y/n] error: key "1EFEB636D53371BA" could not be looked up remotely
     error: required key missing from keyring
     error: failed to commit transaction (unexpected error)
5. Post-remediation test 2: official Arch package (which) AND official Qubes R4.3 package (qubes-vm-qrexec) MUST VERIFY CLEANLY:
   official Arch ('which') + Qubes R4.3 ('qubes-vm-qrexec') pacman exit status: 0
   installed packages in /tmp/testroot-post2:
     qubes-vm-qrexec 4.3.15-1
     which 2.25-1
   control (-Sydd rogue-poc) exit status: 1 (still refused!)
ALL END-USER SELF-CHECK & REMEDIATION CHECKS PASSED!
```

</details>

## The other 11 repositories

| Repository and rating | What the fix does |
|---|---|
| [`qubes-builderv2`](#qubes-builderv2), MEDIUM | Fixes a 100 MiB signing boundary, and isolates the `git` calls of the build host from the fetch cage |
| [`qubes-virtgpu-host`](#qubes-virtgpu-host), MEDIUM | Bounds guest-controlled sizes in an unreleased Rust Virtio-GPU backend |
| [`qubes-gui-rust`](#qubes-gui-rust), LOW-MEDIUM | Fixes a hang and a panic in unreleased Rust GUI protocol crates |
| [`qubes-builderv2-github`](#qubes-builderv2-github), LOW-MEDIUM | Isolates the host `git` calls of the GitHub build automation, plus webhook fixes |
| [`qvm-create-windows-qube`](#qvm-create-windows-qube), LOW | Download, error-code and argument fixes in an opt-in third-party tool |
| [`qubes-core-vchan-socket`](#qubes-core-vchan-socket), LOW | Robustness fixes in the test and development socket `libvchan` |
| [`qubes-pecheck`](#qubes-pecheck), LOW | Robustness fixes in an unreleased PE/COFF validator |
| [`qubes-linux-template-builder`](#qubes-linux-template-builder), LOW | Input-filter fixes in the legacy builder v1 |
| [`qubes-python-hid`](#qubes-python-hid), LOW | Object-lifetime fixes in a legacy `cython-hidapi` wrapper |
| [`panic_report`](#panic_report), LOW | Reliability fixes for the static page `qr.qubes-os.org` |
| [`qubes-mgmt-salt-base-overrides`](#qubes-mgmt-salt-base-overrides), LOW | Escaping and crash fixes in legacy R4.0 Salt overrides |

The fix for `qubes-builder-archlinux` also checks the `gpgv` keyring of `00_prepare.sh` through `gpg --dearmor`, clears `chattr -i` on a refresh of the bootstrap cache, signs the Qubes repository key inside one short-lived `arch-chroot-lite` call in `04_install_qubes.sh`, and quotes `REPO_PROXY`. Those build-configuration and keyring changes have no security impact demonstrated. The pull request [`qubes-builder-archlinux#83`][pr83] also clears `chattr +i` on `BOOTSTRAP_DIR` in the `EXIT` trap of `prepare-chroot-base`, so that a local executor's cache `rm -rf` works.

### `qubes-builderv2`

This is build and signing infrastructure.

`PESign`, `WinSign.Sign` and `WinSign.Timestamp` used `head --bytes=100MB` (100,000,000 B) before checking `-ge 104,857,600` (100 MiB), so payloads of 100 MB or more were truncated. `head --bytes=100M` fixes the boundary, which was verified with a stub signer.

Host-side `git` calls ran directly on the `.git/` that the untrusted fetch cage returns: `QubesComponent.get_version()`, `get_source_commit_hash()`, `qb package diff`, and `FetchPlugin.run()` after `copy_out`. Of these, only the manual developer command `qb package diff` was shown to run helpers from `.git/config`, as [Corrections](#corrections) explains. The patch validates `.git` and `.git/modules/**/config` against a strict allowlist. It passes an explicit `--git-dir <resolved/.git> --work-tree <resolved>`, which closes the fallback to a bare parent `<source>/config`, blocks host-file diff leaks through `core.worktree`, and keeps `safe.directory` setups for foreign owners. `qb package diff` gets `--ignore-submodules=all`, which closes execution in a nested `sub/.git`. Diffs that touch only submodules aren't shown. It also sets `protocol.allow=never`, `core.fsmonitor=false`, `core.hooksPath=/dev/null`, `GIT_NO_LAZY_FETCH=1` and `shell=False`. Developer trees with non-allowlisted `.git/config` keys, or with symlink or worktree checkouts, fail closed.

`get-and-verify-source.py` now counts `VALIDSIG` field 10, the fingerprint of the primary key, toward `--minimum-distinct-maintainers`, and keeps the upstream bound of 500 bytes on the tag list. No shipped release configuration uses a quorum of 2 or more. The checks of certificate and key names and the quoting and `re.fullmatch` of `FetchPlugin` are hardening, with no security impact demonstrated.

Shown by: 9 of 9 hostile tree layouts blocked, 9 of 9 before and 0 of 9 after. The `core.worktree` leak was `True` before and `False` after, and `safe.directory` was kept. 16 tests failed before and 26 passed after. `black -l 80 --check` is clean on 63 files, `mypy` reports 0 errors in touched files (the same 5 container-stub lines as upstream), and `shellcheck -x -e SC1117` gives 0 warnings. Upstream `pytest` in Fedora 42 across 11 files gives 316 passing, 6 skipped, and the same 12 executor-dependent failures before and after (`logs/qubes-builderv2-and-github-fc42-ci.log`). Patch: `../../patches/verified/expansion/e4-qubes-extra/qubes-builderv2.patch`.

### `qubes-virtgpu-host`

This is an unreleased Rust Virtio-GPU backend, not used in Qubes R4.3. In unit tests with a mock virtqueue, unchecked guest values `nr_entries`, `size` and `num_in_fences` in `GpuCommand::decode()` triggered allocation aborts of 64 GiB, or about 3.9 GiB through aliased guest memory descriptors. The patch enforces `MAX_MEM_ENTRIES = 16384` on `ResourceAttachBacking` and `ResourceCreateBlob`, matching QEMU and the upstream `vhost-device-gpu` of `rust-vmm`, plus checked byte counts. The command and fence sizes of `SUBMIT_3D` are still bounded only by `reader.available_bytes()`, so that part is only partly fixed. The patch also writes `plane_info` in `OkResourcePlaneInfo`, bounds `OkEdid`, uses `write_all` in `OkCapset`, and replaces `Renderer` panics with error returns.

Shown by: `RUSTFLAGS="-D warnings" cargo test`, with 16 of 16 unit and aliased-descriptor tests passing. Before the fix: `SIGABRT` on the 64 GiB allocation and an untouched `0xCC` response buffer (`logs/qubes-virtgpu-host-{pre,post}-fix.log`). Patch: `../../patches/verified/expansion/e4-qubes-extra/qubes-virtgpu-host.patch`.

### `qubes-gui-rust`

These are unreleased Rust GUI protocol crates. In unit tests with a mock transport, a partly buffered unknown message made `RawMessageStream::read_message_internal()` spin forever in `ReadState::Discard`. A 0-byte `Msg::Unmap` always panicked (`0 != 20`) while dropping the bidirectional `Msg::Configure`. The patch fixes `ReadState::Discard`, rejects unknown messages on `Kind::Daemon`, keeps major version `1` and `ReadState::Negotiating`, and sets `<ShmCmd as Message>::KIND = Msg::MfnDump`. It also fixes `vchan --no-default-features`, bounds FFI lengths to `c_int::MAX`, and references the ctypes lint helpers in `qubes-castable` without adding `#[allow(dead_code)]`.

Shown by: `RUSTFLAGS="-D warnings" cargo check -p vchan --no-default-features` and `cargo test --workspace`, with all unit tests and 18 doc-tests passing and `0` `allow(dead_code)`. Before the fix: a compile error, a panic, and `timeout rc=124` (`logs/qubes-gui-rust-{pre,post}-fix.log`). Patch: `../../patches/verified/expansion/e4-qubes-extra/qubes-gui-rust.patch`.

### `qubes-builderv2-github`

This is build automation and webhooks. The patch isolates all 9 host-side `git` calls in `githubbuilder/notify_issues.py`. It validates `.git` and `.git/modules/**/config`, passes an explicit `--git-dir <resolved/.git> --work-tree <resolved>` so that a fallback to a bare parent `<source>/config` can't run `gpg.program`, and disables `fsmonitor`, hooks and remote protocols.

The rest is a plain bug fix and hardening, with no security impact demonstrated. `Upload-component` accepts comma-separated and space-separated distributions (`utils/parse-command` and `github-command.py`), without the `argparse` `--distribution` (`nargs="+"`) overwrite. Webhook secrets and headers are encoded to UTF-8 `bytes` before `hmac.compare_digest()`, which gives HTTP 403 instead of an HTTP 500 `TypeError` on non-ASCII input. The patch fixes the unreachable `Reponse` typo and `debug=True` in `webhooks/webhooks.py`, enables Jinja2 `autoescape=True` in `utils/combine-status.py`, rejects `..` in `Build-iso`, and hardens `TriggerBuild`, `mktemp` and `BuildLog`.

Shown by: 4 of 4 hostile `git` vectors blocked, 4 of 4 before and 0 of 4 after, with 11 tests failing before and 14 passing after. A Flask authentication matrix of 35 cases gave 0 HTTP 500s. `black -l 80 --check .` is clean on 20 files, `mypy` reports 0 issues, and `shellcheck` passes. Upstream `pytest` in Fedora 42 across 7 files gives 30 passing and the same 6 failures and 13 service-dependent errors before and after (`logs/qubes-builderv2-and-github-fc42-ci.log`). Patch: `../../patches/verified/expansion/e4-qubes-extra/qubes-builderv2-github.patch`.

### `qvm-create-windows-qube`

This is an opt-in third-party community tool, and the fix is a functional bug fix and hardening, with no security impact demonstrated. `scurl_file()` in `mido.sh` deleted an already verified `$out_file` instead of `$part_file`. The non-POSIX `case` expression in `handle_curl_error()` misreported curl exit codes up to 125 as fatal signals. The patch escapes literal dots and `[?]` in the URL patterns for Microsoft downloads while keeping the link extraction for Windows Server and Enterprise evaluations working. `install.sh` now runs `git verify-commit --raw HEAD` against pinned maintainer keys. `--iso`, `--answer-file` and `--packages` are validated without an invalid `--` in `[ -f ... ]`, keeping the dormant upstream `$choco_pkgs` block. The temporary `qubes.Filecopy` policy in dom0 is cleaned up on `EXIT` and `ERR`, and `-P` is passed only when `--pool` is set. The redundant `--proto-redir =https` of round 1 was dropped, because `--proto =https` already blocks HTTP redirects.

Shown by: 5 of 5 `pytest` tests, including valid end-to-end remote `qvm-run` execution under `bash` and `dash`, and the enterprise link pattern run on a sample page (`logs/qvm-create-windows-qube-{pre,post}-fix.log`). It was also checked against the live Microsoft page for Server 2022, and with `sh -n`, `dash -n` and `bash -n`. Patch: `../../patches/verified/expansion/e4-qubes-extra/qvm-create-windows-qube.patch`. [Advisory 63](63-MEDIUM-qubes-builderv2-iso-template-sigcheck-and-qvm-create-windows-qube.md) has a later finding in the same tool.

### `qubes-core-vchan-socket`

This is the `libvchan` over sockets used for tests and development, and the fixes are robustness and memory and file-descriptor safety, with no security impact demonstrated. The patch bounds `min_size` in `ring_init()` against a shift to 0 and an infinite loop, and checks `mmap()` against `MAP_FAILED`. It stops a 100% CPU busy loop on `POLLHUP` in `comm_loop()` when `read_ring` is full, without losing unread socket bytes. That holds for clean peer closes (`POLLHUP`, `K=0`) and for closes with unread bytes on the peer's side (`POLLERR` or `ECONNRESET`, `K > 0`), through `(POLLHUP \| POLLERR) && !POLLIN`, `MSG_PEEK \| MSG_DONTWAIT` and `fds[0].fd = -1`. It also fixes file-descriptor, mmap and heap leaks in `vchan` and `vchan-simple`, rejects a `sun_path` of 108 bytes or more (`ENAMETOOLONG`), fixes the scaling of `CONNECT_DELAY_MS` (from 0.1 ms to 100 ms), fixes checks of file descriptor `0`, and prevents a `SIGSEGV` on a missing argument in `node` and `node-select`.

Shown by: GCC and Clang with `-Wall -Wextra -Werror -fsanitize=address,undefined`. 7 of 7 C unit tests pass, and 14 of 14 C scenarios of peer closes and unread bytes in both directions, up to 100,000 bytes, with under 0.05 ms of idle CPU and 0 bytes lost. 4 of 4 `vchan-simple` tests pass, plus `node` and `node-select`. Of 22 upstream Python tests, 21 pass and 1 is skipped by upstream, the same before and after (`logs/qubes-core-vchan-socket-{pre,post}-fix.log`). Patch: `../../patches/verified/expansion/e4-qubes-extra/qubes-core-vchan-socket.patch`.

### `qubes-pecheck`

This is a PE/COFF validator still in its `for-review` state, and the patch is byte-identical to rounds 1 and 2. The fixes are robustness and spec alignment, with no security impact demonstrated. The validator returns `NULL` before `assert(*len > 0)` on empty section names, masks all 4 bits of the PE section alignment (`0x00F00000`) and rejects the reserved value `0xF`. It tracks `last_raw_section_name` separately, to avoid undefined behaviour from a `NULL` `%.*s` in `fprintf`, fixes log format specifiers, and exits cleanly on an unexpected `read() == 0` end of file and on files that aren't regular in `main.c`.

Shown by: GCC and Clang with `-Wall -Wextra -Werror -fsanitize=address,undefined`, the upstream `test-winpe` and 5 of 5 regression tests (`logs/qubes-pecheck-{pre,post}-fix.log`). Patch: `../../patches/verified/expansion/e4-qubes-extra/qubes-pecheck.patch`.

### `qubes-linux-template-builder`

This is the legacy builder v1 for R3.x to R4.1, and the fixes are input filters and fixed-string matching, with no security impact demonstrated. `build_template_rpm` now escapes the literal `.` before `desktop`, and forbids `/`, `..` and a leading `-` or `.`. It accepts empty lists (`grep` exit 1) and still aborts the build when a whitelist file is missing (`grep` exit 2). `umount-kill` uses fixed-string `grep -F --` in both `mountPoints()` and the `lsof` process selection.

Shown by: 4 of 4 `pytest` tests (`logs/qubes-linux-template-builder-{pre,post}-fix.log`), and `sh -n`, `dash -n` and `bash -n`. Patch: `../../patches/verified/expansion/e4-qubes-extra/qubes-linux-template-builder.patch`.

### `qubes-python-hid`

This is a legacy `cython-hidapi` wrapper for Debian 9, and the fixes are about object misuse, with no security impact demonstrated. The patch sets and clears `_c_hid` across `close()`, `__dealloc__()` and a new open, which prevents use-after-free, double free and NULL dereferences. `error()` returns `''` when `_c_hid == NULL`, so `except IOError: dev.error()` works after a failed `open()`. It checks `malloc()` for `NULL` and negative lengths, raises `IOError` on negative hidapi return codes as upstream `cython-hidapi` does, and matches the `size_t` and `wchar.h` signatures in `chid.pxd` and `hid.pyx`.

Shown by: Cython 3 with GCC and Clang and `-Werror=incompatible-pointer-types`. 10 of 10 lifecycle and error cases ran against a mock `hidapi` library, and the bundled `hidapi/linux/hid.c` compiles cleanly on both compilers (`logs/qubes-python-hid-{pre,post}-fix.log`). Patch: `../../patches/verified/expansion/e4-qubes-extra/qubes-python-hid.patch`.

### `panic_report`

This is the public static page `qr.qubes-os.org`, and the patch is byte-identical to rounds 1 and 2. The fixes are client-side reliability and hardening. No DOM XSS or prototype pollution was found, and no security impact was demonstrated. The patch fixes the `chunk.len` typo in `numbers_to_data2()`. It replaces `String.fromCharCode.apply()`, which overflowed the stack on logs over 125 KiB and corrupted UTF-8, with `TextDecoder('utf-8')`. It bounds the output of `pako.Inflate` at 2 MiB, catches malformed numeric input cleanly, replaces `innerHTML` with `textContent`, and adds a strict `<meta>` Content-Security-Policy.

Shown by: 5 of 5 Node.js tests (`logs/panic_report-{pre,post}-fix.log`). Patch: `../../patches/verified/expansion/e4-qubes-extra/panic_report.patch`.

### `qubes-mgmt-salt-base-overrides`

These are the legacy Salt overrides for R4.0 and Python 2, and the patch is byte-identical to rounds 1 and 2. The fixes are escaping and a crash, with no security impact demonstrated. `localemod.gen_locale()` escapes `locale` with `re.escape()` before matching it against `/usr/share/i18n/SUPPORTED` and `/etc/locale.gen`. The patch passes argument lists instead of command strings to `cmd.retcode(..., python_shell=False)`. `python_shell=False` already prevented shell execution. The lists avoid the internal string splitting of Salt on quotes or spaces. It also adds the missing `import sys` in `src/qubessaltpatches/config.py`.

Shown by: 2 of 2 `pytest` tests (`logs/qubes-mgmt-salt-base-overrides-{pre,post}-fix.log`). Patch: `../../patches/verified/expansion/e4-qubes-extra/qubes-mgmt-salt-base-overrides.patch`.

## How it was shown

Evidence by test environment:

- The Arch Linux template: the published template RPM and a stock `pacman` container, plus plain KVM. The remediation was tested against the files of `qubes-template-archlinux-4.3.0-202608190001.noarch.rpm` in an Arch container (`logs/qubes-builder-archlinux-user-remediation.log`). `00_prepare.sh`, `prepare-chroot-base` and the key-signing steps of `04_install_qubes.sh` ran in a rootless container with `chattr` logged, plus a real `ext4` `chattr +i` test of `00_prepare.sh` (`logs/qubes-builder-archlinux-e2e.log`). The second review ran the unmodified builder scripts (`00_prepare.sh`, `01_install_core.sh`, `02_install_groups.sh`, the full `04_install_qubes.sh`, `09_cleanup.sh`) as real root on an `ext4` loop image in a throwaway KVM guest. It also downloaded and verified the official Qubes-signed R4.3 and R4.2 template RPMs, booted both images under plain KVM, and tested the remediation across reboots and an upgrade of 335 packages. Nothing was booted under Qubes, and no network attack was run.
- Container CI and functional tests of scripts and units: `qubes-builderv2`, `qubes-builderv2-github`, `qvm-create-windows-qube`, `qubes-linux-template-builder`, `panic_report` and `qubes-mgmt-salt-base-overrides`.
- Source-bound sanitizer and strict-warning unit tests with mock transports and libraries (GCC and Clang `-Wall -Wextra -Werror -fsanitize=address,undefined`, and `RUSTFLAGS="-D warnings" cargo test`): `qubes-virtgpu-host`, `qubes-gui-rust`, `qubes-core-vchan-socket` with real `AF_UNIX` sockets, `qubes-pecheck`, and `qubes-python-hid` with a mock `hidapi` library.

None of these tests ran in dom0 or in a booted Qubes OS 4.3.2 qube.

All 12 patches apply cleanly with `git am --whitespace=error` onto fresh `--no-hardlinks` clones of `origin/HEAD` (`logs/00-git-am-verify.log`). All 12 test suites fail before the fix and pass after it (`logs/verification-matrix.log`). For `qubes-builderv2` and `qubes-builderv2-github`, `test_bv1_hostile_matrix.py` and `test_bvg_hostile_matrix.py` use only upstream entry points: 16 and 11 tests fail on upstream `origin/HEAD` and pass with the fix, next to the unit tests of the new helpers, 26 and 14 passing in all.

The 15 repositories were audited at their upstream `origin/HEAD` on 9 December 2026 ([manifest of the 204 repositories](../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json)). 12 got a patch in [`patches/verified/expansion/e4-qubes-extra/`](../../patches/verified/expansion/e4-qubes-extra/README.md). The other 3, `qubes-gnome-software-plugin`, `qubes-release-configs` and `qubes-secpack`, are clean ([coverage ledger](../../verification/verified-patches/expansion/coverage-ledgers/e4-qubes-extra-coverage.md)).

<details>
<summary>Base commits, trees and SHA-256 of the 12 patches</summary>

These match `../../patches/verified/expansion/e4-qubes-extra/SHA256SUMS.txt`. The tree is `git rev-parse HEAD^{tree}` after `git am`, which is the same whoever applies the patch and whenever. All 12 test suites fail before the fix and pass after it. Three patches changed in round 3 (`qubes-builderv2` +11/-1, `qubes-builderv2-github` +4/-0, `qubes-core-vchan-socket` +3/-2, 21 changed lines in all), and the other 9 are byte-identical (`cmp -s`) to round 2.

```text
patch                                  base          tree          round 3     SHA-256
qubes-builder-archlinux.patch          02f6d3b47785  67006cee5e11  identical   21ad1ad2d84b8da1c2c4722c0f1cd091eac1a3ead1118491c635b7bc937eec75
qubes-builderv2.patch                  12fc331b832e  8275a5be315b  +11/-1      7873d7fbf616add26c6c4e5519527a6bb04545a272b10e15e62564b4da8f8f2c
qubes-virtgpu-host.patch               b81683f9b12d  00ef4d93b5ca  identical   98b7344ebf2a1c9bb0fec30e42ccd76a8c50ae7b447b8aa24e1b0c0ad59c3766
qubes-gui-rust.patch                   d5fa72c40e6e  8af184189317  identical   7edbfe3791e01d62a74769b7dd4ba3bbce8ad04554821745496ccf9e82a2984e
qubes-builderv2-github.patch           4d5630ed3c3c  3a1c95b22d71  +4/-0       7895067109f0b4a34119991713d94a53eb99d745269c3cc98bda2cd7173ffdab
qvm-create-windows-qube.patch          c8a9cb09e93a  381a85d99616  identical   0c45c170acc06744a1f289aa9ffbb28088034fa6054c5e2b936c2d99dc97bf0e
qubes-core-vchan-socket.patch          e1da6dacf190  3e2a04041448  +3/-2       9caeccd1d05e300b7ed495bc767d52748340c1e9404ed558aec6dbccf8b3ea7b
qubes-pecheck.patch                    fce643c01882  696ed1b47757  identical   e87520b5ad30ad7a35293386f75e6b7cef471f81c27286f91fabb7a957e983a7
qubes-linux-template-builder.patch     44e9d8f979ec  a90de7a080de  identical   c02bfdf0238306f3d7cbeac5cfc0b8d46b04253ee2e467e899e4c45dd554e22f
qubes-python-hid.patch                 d4a75b0bd3ba  d7519a2494de  identical   d9eeb37036839069e326713d6dd51f18d7a715183703f2b54466ce006b3a24f7
panic_report.patch                     057d15f51beb  01e28b1febb3  identical   dc7be43015834a2dc87c479e895bad2b1ba412249ed550c8fe4d85581bea91fa
qubes-mgmt-salt-base-overrides.patch   ac7827c6e5f6  333cae191625  identical   46d6e032d180f443f90154642201c403fbc00d9be46af3a819dd4311fe91af82
```

The files are in `../../patches/verified/expansion/e4-qubes-extra/` under the names above. The `qubes-builder-archlinux` patch takes base `02f6d3b47785` to tree `67006cee5e11`, and its tests include 4 of 4 `pytest`.

</details>

## Fix and upstream

The Arch Linux template key is filed as [#11350][i11350], with tested re-keying commands in its first comment, and with the PGP-signed pull requests [`qubes-builder-archlinux#83`][pr83] and [`qubes-core-agent-linux#712`][pr712]. On 10 December 2026 marmarek wrote on the issue: "FYI community templates are not covered by security support, so there will be no QSB for this one. But (if correct) this definitely want fixing." On 16 December DemiMarie asked on `#712` whether it should also import a revocation for the published keys, and the audit answered the same day. All three were open on 17 December 2026. On 19 December marmarek merged `#83`, so new template builds leave the key out. No template built with it is published yet: the R4.3 `templates-community-testing` repository still has `4.3.0-202608190001` as its newest Arch Linux template. The same day he requested changes on `#712`: "Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?" On 20 December the audit revised `#712` as requested. It now removes the published key from whichever keyring GPGDir in pacman.conf selects ([test record](../../proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring/README.md)). [WORKAROUNDS.md, section 20](../WORKAROUNDS.md#20-opt-in-qubes-archlinux-templatevm-shipped-pacman-master-secret-key-self-check--keyring-rotation) has the self-check and the keyring rotation for users.

The host `git` part of the `qubes-builderv2` patch isn't sent upstream and stays in this repository only: it needs an already compromised fetch cage, and there is no small fix. The other patches weren't filed either.

## Corrections

This page and the folder index once said that the host-side `QubesComponent.get_version()` and `get_source_commit_hash()` of `qubes-builderv2` run helpers named in a `.git/config` copied out of the fetch cage. A retest on 12 December 2026 with real git 2.43 and 2.54 against the real builderv2 code found that they don't: none of `core.fsmonitor`, `filter.<x>.clean`, `diff.external` or `diff.<x>.textconv` ran. Only the manual `qb package diff` developer command runs them ([harness proof](../../proofs/QubesOS__qubes-builderv2__host-git-config/README.md)). The attacker must already control the fetch cage, which decides the built source anyway.

## Code execution

A separate check asked whether any of these bugs gives control of the instruction pointer across a qube boundary. None does in the default Qubes R4.3 dom0 or qubes, because none of these repositories runs there. On build hosts, the host `git` calls of `qubes-builderv2` and `qubes-builderv2-github` could run a `.git/config` helper before the fix and can't after it.

<details>
<summary>Details of the code-execution check and how to reproduce it</summary>

`qubes-builder-archlinux` shipped an unprotected `pacman` master GPG secret key in opt-in community template RPMs. That is a key-hygiene defect (class A2), with no native memory corruption or remote exploit shown. On build hosts running `qubes-builderv2` or `qubes-builderv2-github`, host-side `git` calls on the `.git/` returned by an untrusted fetch cage could trigger `.git/config` helpers (`core.fsmonitor`, `gpg.program`) before the fix: `build_host_cmd_hits = 1`. After the fix it is `0`, with `.git/config` allowlisting, explicit `--git-dir` and `--work-tree`, and `-c core.fsmonitor=false -c core.hooksPath=/dev/null -c protocol.allow=never`. That is class D, build-host infrastructure only. C `pc_guard` and `elf_cfg_check.py` harnesses on `qubes-core-vchan-socket` and `qubes-pecheck` found `0` dynamic indirect calls and `PC_CONTROLLED = 0` before and after the fix. The other repositories are classes A2, B and C, with `PC_CONTROLLED = 0` after the fix.

A [multi-step supply-chain proof][chain] ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)) runs the three stages, from an untrusted git repository through `copy_out` of the fetch cage to `git` on the build host. It verifies two independent circuit breakers after the fix: the `.git/config` key allowlist at stage 2, and `-c core.fsmonitor=false -c core.hooksPath=/dev/null -c protocol.allow=never` at stage 3.

The records: [the proof][pc-proof], its [JSON verdict][pc-verdict], the [matrix of all such proofs](../../verification/pc-control-proofs/README.md) (`M1` to `M12`), and the verbatim run in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt). To reproduce from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-18-expansion-51-56/tests/run_test.py
```

</details>

<details>
<summary>Review records</summary>

Both reviews passed all 12 patches. [`anthropic/claude-fable-5-2`](../../verification/verified-patches/expansion/reviews/fable-5-2-e4-qubes-extra-review.md) downloaded and verified the official Qubes-signed R4.3 and R4.2 Arch template RPMs in round 1. In round 2 it booted both images under plain KVM and tested the remediation across reboots and an upgrade of 335 packages, with 9 of 12 PASS, and the 3 remaining patches passed in the combined round 3. [`google/gemini-4-carbon`](../../verification/verified-patches/expansion/reviews/gemini-4-carbon-e4-qubes-extra-review.md) gave 12 of 12 PASS in round 3. The [expansion ledger](../../verification/verified-patches/expansion/README.md) lists every step.

</details>

[i11350]: https://github.com/QubesOS/qubes-issues/issues/11350
[pr83]: https://github.com/QubesOS/qubes-builder-archlinux/pull/83
[pr712]: https://github.com/QubesOS/qubes-core-agent-linux/pull/712
[r11350]: ../../proofs/QubesOS__qubes-issues__11350/README.md
[chain]: ../../verification/pc-control-proofs/proofs/lane-26-chain-whonix-vpn-builderv2-supplychain.md
[pc-proof]: ../../verification/pc-control-proofs/proofs/lane-18-expansion-51-56.md
[pc-verdict]: ../../verification/pc-control-proofs/verdicts/lane-18-expansion-51-56.json

Models used: finding and patches not recorded, patch review and remediation tests by Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Opus 5.5. GPT 6.3 Astra reviewed the 19 and 20 December fix state.
