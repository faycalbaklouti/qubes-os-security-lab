# Opt-in Qubes ArchLinux TemplateVM shipped `pacman` master secret key (`qubes-builder-archlinux`), `qubes-builderv2` host-`git` isolation & 100 MiB signing boundary, and 10 extra `QubesOS` repositories (`12` patches across `15` repositories)

> **Upstream (checked 12 December 2026):** [`QubesOS/qubes-core-agent-linux#712`](https://github.com/QubesOS/qubes-core-agent-linux/pull/712) (open).

> **Corrected 12 Dec (`qubes-builderv2` host `git`):** this page and README chain 5 said that the host-side `QubesComponent.get_version()` and `get_source_commit_hash()` run helpers named in a `.git/config` copied out of the fetch cage. A retest with real git 2.43 and 2.54 against the real builderv2 code found that they don't: none of `core.fsmonitor`, `filter.<x>.clean`, `diff.external` or `diff.<x>.textconv` ran. Only the manual `qb package diff` developer command runs them ([harness proof](../../proofs/QubesOS__qubes-builderv2__host-git-config/README.md)). The attacker must already control the fetch cage, which decides the built source anyway. **Not sent upstream** (recorded as do-not-send): it needs an already compromised fetch cage, and there is no small fix. The builderv2 host-`git` part of the patch below stays in this repository only.

| | |
|---|---|
| **Classification** | Outside the Qubes security-bulletin bar (`02-outside-threat-model-worth-fixing`), **HIGH for opt-in Qubes ArchLinux TemplateVM users** (`qubes-template-archlinux-4.3.0-202608190001` in R4.3 `templates-community-testing` and `4.2.0-202309141139` in R4.2 `templates-community` ship an unprotected `pacman` master GPG secret key on disk; opt-in community template, not installed by default, no remote compromise demonstrated) + **MEDIUM / LOW** across build infrastructure, WIP Rust/C prototypes, and legacy repositories. |
| **Repositories audited** | 15 `QubesOS` repositories at 9 December 2026 `origin/HEAD` ([204-repo manifest](../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json)): `12` patched in [`../../patches/verified/expansion/e4-qubes-extra/verified/expansion/e4-qubes-extra/`](../../patches/verified/expansion/e4-qubes-extra/README.md) and `3` `CLEAN` (`qubes-gnome-software-plugin`, `qubes-release-configs`, `qubes-secpack`; [coverage ledger](../../verification/verified-patches/expansion/coverage-ledgers/e4-qubes-extra-coverage.md)). |
| **Independent reviews** | **Dual `12/12 PASS`:** [`anthropic/claude-fable-5-2`](../../verification/verified-patches/expansion/reviews/fable-5-2-e4-qubes-extra-review.md) (downloaded and verified the official Qubes-signed R4.3 & R4.2 Arch template RPMs in Round 1, booted both images under plain KVM and tested remediation across reboots and a 335-package upgrade in Round 2, `9/12` `PASS` + `3/12` combined Round-3 patches) and [`google/gemini-4-carbon`](../../verification/verified-patches/expansion/reviews/gemini-4-carbon-e4-qubes-extra-review.md) (Round-3 `12/12 PASS`; [expansion ledger](../../verification/verified-patches/expansion/README.md)). |
| **Upstream tracking & Arch workaround** | Filed upstream as [`QubesOS/qubes-issues#11350`](https://github.com/QubesOS/qubes-issues/issues/11350) (with tested re-keying commands in Comment #1) and PGP-signed PR [`QubesOS/qubes-builder-archlinux#83`](https://github.com/QubesOS/qubes-builder-archlinux/pull/83) (which also clears `chattr +i` on `BOOTSTRAP_DIR` in `prepare-chroot-base`'s `EXIT` trap for local-executor cache `rm -rf`). Immediate user self-check & keyring rotation: [WORKAROUNDS.md §20](../WORKAROUNDS.md#20-opt-in-qubes-archlinux-templatevm-shipped-pacman-master-secret-key-self-check--keyring-rotation). |

## Overview & Evidence Scope

This directory contains the unified, Round-3 verified patch set (`12` patches) across Qubes OS community template builders, active R4.3 build/signing infrastructure, opt-in community tools, unreleased Rust/C prototypes, and legacy repositories. It preserves byte-for-byte (`cmp -s`) all **9** Round-2 patches that received unanimous dual-reviewer `PASS` (`qubes-builder-archlinux`, `qvm-create-windows-qube`, `qubes-virtgpu-host`, `qubes-gui-rust`, `qubes-pecheck`, `qubes-linux-template-builder`, `qubes-python-hid`, `panic_report`, `qubes-mgmt-salt-base-overrides`), incorporates the converged Round-3 fixups (`21` changed lines total) across the remaining **3** patches (`qubes-builderv2`, `qubes-builderv2-github`, `qubes-core-vchan-socket`), and incorporates all Round-2 technical wording and end-user remediation updates.

- **Verified Patches Produced:** **12** minimal patches in `../../patches/verified/expansion/e4-qubes-extra/<repo>.patch` (`../../patches/verified/expansion/e4-qubes-extra/SHA256SUMS.txt`). *(No patch was produced for 3 additional repositories inspected in Round 1: `qubes-gnome-software-plugin`, `qubes-release-configs`, `qubes-secpack`.)*
- **Qubes OS 4.3.2 Threat-Model Placement:** **0 / 12** in `01-in-qubes-threat-model-qsb/`; **12 / 12** in `02-outside-threat-model-worth-fixing/` (Non-QSB: none of these repositories is part of the default end-user Qubes OS R4.3 `dom0`/guest runtime TCB).
- **Evidence Tiers (Kept Strictly Distinct):**
  - **Published template RPM + stock `pacman` container & plain-KVM verification (not booted under Qubes, no network attack):** `qubes-builder-archlinux` end-user remediation tested against the files of `qubes-template-archlinux-4.3.0-202608190001.noarch.rpm` in an Arch container (`logs/qubes-builder-archlinux-user-remediation.log`) and against `00_prepare.sh`, `prepare-chroot-base`, and the key-signing steps of `04_install_qubes.sh` in a rootless container (`chattr` logged) plus a real-`ext4` `chattr +i` test of `00_prepare.sh` (`logs/qubes-builder-archlinux-e2e.log`); Round-2 independent review additionally ran the unmodified builder scripts (`00_prepare.sh`, `01_install_core.sh`, `02_install_groups.sh`, full `04_install_qubes.sh`, `09_cleanup.sh`) as real `root` on an `ext4` loop image in a throw-away KVM guest and booted the published R4.3 and R4.2 template images under plain KVM.
  - **Container CI & script/unit functional verification:** `qubes-builderv2` (`black -l 80 --check`, `mypy`, `shellcheck`, hostile/honest `git` matrices, and upstream `pytest` parity across all 11 upstream test files in Fedora 42: `316` pass, `6` skipped, and the same `12` executor-dependent test IDs failing before and after the patch), `qubes-builderv2-github` (`black -l 80 --check`, `mypy`, `shellcheck`, Flask webhook parity matrix, and upstream `pytest` parity across all 7 upstream test files in Fedora 42: `30` pass, and the same `6` failed + `13` service-dependent errors before and after the patch), `qvm-create-windows-qube`, `qubes-linux-template-builder`, `panic_report`, and `qubes-mgmt-salt-base-overrides`.
  - **Source-bound C / Cython / Rust sanitizer & strict-warning unit tests (`GCC` + `Clang` `-Wall -Wextra -Werror -fsanitize=address,undefined` and `RUSTFLAGS="-D warnings" cargo test` with mock transports / mock libraries):** `qubes-virtgpu-host`, `qubes-gui-rust`, `qubes-core-vchan-socket` (real `AF_UNIX` sockets), `qubes-pecheck`, and `qubes-python-hid` (mock `hidapi` library + compilation check of bundled `hidapi/linux/hid.c`).
  - **Not live-lab results:** None of these tests was run inside `dom0` or a booted Qubes OS 4.3.2 VM.
- **Patch Hygiene:** All 12 patches apply cleanly with `git am --whitespace=error` onto fresh `--no-hardlinks` clones of `origin/HEAD` (`logs/00-git-am-verify.log`), and all 12 pre/post test suites deterministically transition **pre-fix FAIL -> post-fix PASS** (`logs/verification-matrix.log`; for `qubes-builderv2` and `qubes-builderv2-github`, `test_bv1_hostile_matrix.py` and `test_bvg_hostile_matrix.py` exercise only upstream entry points so `16` and `11` tests respectively fail on upstream `origin/HEAD` and pass post-fix alongside the post-fix helper unit tests, `26` and `14` passing total).

---

## Ranked Summary Table (Most Important First — Plain English)

| Rank | Repository (`Base HEAD -> Post Tree`) | Scope & Calibrated Non-QSB Impact (`02-outside-threat-model-worth-fixing`) | How It Was Proven (Pre-Fix -> Post-Fix) | Verified Patch |
|---:|---|---|---|---|
| 1 | `qubes-builder-archlinux` (`02f6d3b47785 -> 67006cee5e11`) | **[HIGH — Opt-in community template & build infrastructure]** Published Qubes community ArchLinux template RPMs (`4.3.0-202608190001` and `4.2.0-202309141139`) ship an unprotected `Pacman Keyring Master Key <pacman@localhost>` secret key file on the root disk because `arch-chroot-lite:91` called `setup_volatile_secret_key_dir` without `"$1"`. Anyone can extract that key from the public RPM and sign packages that `pacman` in the template trusts (leaving only HTTPS mirror transport; **no remote compromise demonstrated**). Also isolates `00_prepare.sh` `gpgv` keyring verification via `gpg --dearmor`, clears `chattr -i` on bootstrap cache refresh, signs the Qubes repo key inside one ephemeral `arch-chroot-lite` call in `04_install_qubes.sh`, and quotes `REPO_PROXY` (`no security impact demonstrated` for build-config quoting/keyring hardening). | Container steps `00_prepare.sh`, `prepare-chroot-base`, & `04_install_qubes.sh` key-signing (`chattr` logged) + real-`ext4` `chattr +i` `00_prepare.sh` refresh (`logs/qubes-builder-archlinux-e2e.log`) + published R4.3 RPM container remediation (`logs/qubes-builder-archlinux-user-remediation.log`) + `4/4` `pytest` *(plus full real-`root` KVM `ext4` build & plain-KVM booted R4.3/R4.2 remediation in Round-2 review)* | `../../patches/verified/expansion/e4-qubes-extra/qubes-builder-archlinux.patch` |
| 2 | `qubes-builderv2` (`12fc331b832e -> 8275a5be315b`) | **[MEDIUM — Build & signing infrastructure]** (1) `PESign`, `WinSign.Sign`, and `WinSign.Timestamp` used `head --bytes=100MB` (100,000,000 B) before checking `-ge 104,857,600` (100 MiB), truncating >=100 MB payloads (`head --bytes=100M` fixes the boundary; verified with stub signer). (2) Host-side `git` calls (`QubesComponent.get_version()`, `get_source_commit_hash()`, `qb package diff`, and post-`copy_out` `FetchPlugin.run()`) ran directly on `.git/` returned by the untrusted `fetch` cage *(Corrected 12 Dec: of these, only the manual `qb package diff` was shown to run `.git/config` helpers; `get_version()` and `get_source_commit_hash()` did not; not sent upstream)*; now gated by strict `.git` & `.git/modules/**/config` allowlist validation, explicit `--git-dir <resolved/.git> --work-tree <resolved>` (closing bare-parent `<source>/config` fallback, blocking `core.worktree` host-file diff leaks, and preserving foreign-owner `safe.directory` setups), `--ignore-submodules=all` in `qb package diff` (closing nested-repo `sub/.git` execution; submodule-only diffs are not shown), and `protocol.allow=never` / `core.fsmonitor=false` / `core.hooksPath=/dev/null` / `GIT_NO_LAZY_FETCH=1` / `shell=False` *(developer trees with non-allowlisted `.git/config` keys or symlink/worktree checkouts fail closed)*. (3) `get-and-verify-source.py` counts `VALIDSIG` field 10 (primary key fingerprint) toward `--minimum-distinct-maintainers` while **preserving upstream's 500-byte tag-list bound** (`no shipped release config uses quorum >= 2`). Cert/key name checks and `FetchPlugin` quoting/`re.fullmatch` are hardening (`no security impact demonstrated`). | `9/9` hostile tree layouts blocked (`9/9 -> 0/9`, `core.worktree` leak `True -> False`, `safe.directory` preserved; `16` pre-fix FAIL -> `26` post-fix PASS) + `black -l 80 --check` (`63` files clean) + `mypy` (`0` errors in touched files; identical `5` container-stub lines as upstream) + `shellcheck -x -e SC1117` (`0` warnings) + Fedora 42 upstream `pytest` parity across 11 files (`316` pass, `6` skip, same `12` executor-dependent failures pre & post; `logs/qubes-builderv2-and-github-fc42-ci.log`) | `../../patches/verified/expansion/e4-qubes-extra/qubes-builderv2.patch` |
| 3 | `qubes-virtgpu-host` (`b81683f9b12d -> 00ef4d93b5ca`) | **[MEDIUM — WIP / unreleased Rust Virtio-GPU backend, not used in Qubes R4.3]** In unit-level mock-virtqueue tests, unchecked guest `nr_entries`/`size`/`num_in_fences` in `GpuCommand::decode()` triggered 64 GiB allocation aborts (or ~3.9 GiB via aliased guest memory descriptors). Enforces `MAX_MEM_ENTRIES = 16384` (matching QEMU and upstream `rust-vmm` `vhost-device-gpu`) on `ResourceAttachBacking` and `ResourceCreateBlob` plus checked byte-count bounds (**scope note:** `SUBMIT_3D` command/fence sizes remain bounded by `reader.available_bytes()` only — partly fixed), writes `plane_info` in `OkResourcePlaneInfo`, bounds `OkEdid`, uses `write_all` in `OkCapset`, and replaces `Renderer` panics with error returns. | `RUSTFLAGS="-D warnings" cargo test` (`16/16` unit & aliased-descriptor tests PASS; pre-fix `SIGABRT` on 64 GiB alloc and untouched `0xCC` response buffer; `logs/qubes-virtgpu-host-{pre,post}-fix.log`) | `../../patches/verified/expansion/e4-qubes-extra/qubes-virtgpu-host.patch` |
| 4 | `qubes-gui-rust` (`d5fa72c40e6e -> 8af184189317`) | **[LOW-MEDIUM — WIP / unreleased Rust GUI protocol crates]** In unit-level mock-transport tests, a partially buffered unknown message caused `RawMessageStream::read_message_internal()` to spin forever in `ReadState::Discard`, and 0-byte `Msg::Unmap` unconditionally panicked (`0 != 20`) while dropping bidirectional `Msg::Configure`. Fixes `ReadState::Discard`, rejects unknown messages on `Kind::Daemon`, preserves major version `1` and `ReadState::Negotiating`, sets `<ShmCmd as Message>::KIND = Msg::MfnDump`, fixes `vchan --no-default-features`, bounds FFI lengths to `c_int::MAX`, and references ctypes lint helpers in `qubes-castable` without adding `#[allow(dead_code)]`. | `RUSTFLAGS="-D warnings" cargo check -p vchan --no-default-features` + `cargo test --workspace` (all unit + 18 doc-tests PASS, `0` `allow(dead_code)`; pre-fix compile error, panic, and `timeout rc=124`; `logs/qubes-gui-rust-{pre,post}-fix.log`) | `../../patches/verified/expansion/e4-qubes-extra/qubes-gui-rust.patch` |
| 5 | `qubes-builderv2-github` (`4d5630ed3c3c -> 3a1c95b22d71`) | **[LOW-MEDIUM — Build automation & webhooks]** (1) Isolates all 9 host-side `git` calls in `githubbuilder/notify_issues.py` (validating `.git` & `.git/modules/**/config`, passing explicit `--git-dir <resolved/.git> --work-tree <resolved>` so bare-parent `<source>/config` fallback cannot run `gpg.program`, and disabling `fsmonitor`, hooks, and remote protocols). (2) Plain functional bugfix and defense-in-depth hardening (`no security impact demonstrated`): supports comma-separated and space-separated distributions in `Upload-component` (`utils/parse-command` and `github-command.py`) without `argparse` `--distribution` (`nargs="+"`) overwrite; encodes webhook secrets/headers to UTF-8 `bytes` before `hmac.compare_digest()` (HTTP 403 instead of HTTP 500 `TypeError` on non-ASCII inputs); fixes unreachable `Reponse` typo and `debug=True` in `webhooks/webhooks.py`; enables Jinja2 `autoescape=True` in `utils/combine-status.py`; rejects `..` in `Build-iso`; and hardens `TriggerBuild`, `mktemp`, and `BuildLog`. | `4/4` hostile `git` vectors blocked (`4/4 -> 0/4`; `11` pre-fix FAIL -> `14` post-fix PASS) + `35`-case Flask auth parity matrix (`0` HTTP 500s) + `black -l 80 --check .` (`20` files clean) + `mypy` (`0` issues) + `shellcheck` + Fedora 42 upstream `pytest` parity across 7 files (`30` pass, same `6` failed + `13` service-dependent errors pre & post; `logs/qubes-builderv2-and-github-fc42-ci.log`) | `../../patches/verified/expansion/e4-qubes-extra/qubes-builderv2-github.patch` |
| 6 | `qvm-create-windows-qube` (`c8a9cb09e93a -> 381a85d99616`) | **[LOW — Opt-in third-party community tool]** Functional bugfix and defense-in-depth hardening (`no security impact demonstrated`). Fixes `mido.sh` `scurl_file()` deleting an already-verified `$out_file` instead of `$part_file`, fixes the non-POSIX `case` expression in `handle_curl_error()` (which misreported curl exit codes <= 125 as fatal signals), escapes literal dots and `[?]` in Microsoft URL `grep` patterns while keeping Windows Server/Enterprise evaluation link extraction working, verifies `git verify-commit --raw HEAD` against pinned maintainer keys in `install.sh`, validates `--iso`/`--answer-file`/`--packages` without invalid `--` in `[ -f ... ]` (preserving upstream's dormant `$choco_pkgs` block), cleans up temporary `dom0` `qubes.Filecopy` policy on `EXIT`/`ERR`, and passes `-P` only when `--pool` is set. *(Dropped Round-1's redundant `--proto-redir =https`; `--proto =https` already blocks HTTP redirects.)* | `5/5` `pytest` tests including valid end-to-end `bash` & `dash` remote `qvm-run` execution and running the enterprise link pattern on a sample page (`logs/qvm-create-windows-qube-{pre,post}-fix.log`; also checked against Microsoft's live Server 2022 page) + `sh -n`/`dash -n`/`bash -n` | `../../patches/verified/expansion/e4-qubes-extra/qvm-create-windows-qube.patch` |
| 7 | `qubes-core-vchan-socket` (`e1da6dacf190 -> 3e2a04041448`) | **[LOW — Test / development socket `libvchan`]** Robustness and memory/FD safety fixes (`no security impact demonstrated`). Bounds `ring_init()` `min_size` against shift-to-0 infinite loops, checks `mmap()` against `MAP_FAILED`, eliminates `comm_loop()`'s 100% CPU `POLLHUP` busy-spin when `read_ring` is full **without losing unread socket bytes** across both clean peer closes (`POLLHUP`, `K=0`) and peer closes with unread bytes on the peer's side (`POLLERR` / `ECONNRESET`, `K > 0`) via `(POLLHUP \| POLLERR) && !POLLIN` + `MSG_PEEK \| MSG_DONTWAIT` + `fds[0].fd = -1`, fixes `vchan`/`vchan-simple` FD/mmap/heap leaks, rejects `sun_path >= 108` B (`ENAMETOOLONG`), fixes `CONNECT_DELAY_MS` scaling (0.1 ms -> 100 ms), fixes FD `0` checks, and prevents missing-arg `SIGSEGV` in `node`/`node-select`. | GCC & Clang `-Wall -Wextra -Werror -fsanitize=address,undefined` (`7/7` unit C tests + `14/14` peer-close & bidirectional unread-bytes C scenarios up to `100,000` B at `<0.05 ms` idle CPU and `0` bytes lost + `4/4` `vchan-simple` + `node`/`node-select`) + `22` upstream Python tests (`21` pass, `1` skipped by upstream, same before and after; `logs/qubes-core-vchan-socket-{pre,post}-fix.log`) | `../../patches/verified/expansion/e4-qubes-extra/qubes-core-vchan-socket.patch` |
| 8 | `qubes-pecheck` (`fce643c01882 -> 696ed1b47757`) | **[LOW — WIP `for-review` PE/COFF validator, byte-identical to Round 1 & Round 2]** Robustness and spec-alignment fixes (`no security impact demonstrated`). Returns `NULL` before `assert(*len > 0)` on empty section names, masks all 4 PE section alignment bits (`0x00F00000`) and rejects reserved `0xF`, tracks `last_raw_section_name` separately to avoid `NULL` `%.*s` `fprintf` UB, fixes log format specifiers, and exits cleanly on unexpected `read() == 0` EOF and non-regular files in `main.c`. | GCC & Clang `-Wall -Wextra -Werror -fsanitize=address,undefined` (`upstream test-winpe` + `5/5` regression tests; `logs/qubes-pecheck-{pre,post}-fix.log`) | `../../patches/verified/expansion/e4-qubes-extra/qubes-pecheck.patch` |
| 9 | `qubes-linux-template-builder` (`44e9d8f979ec -> a90de7a080de`) | **[LOW — Legacy Builder v1, R3.x–R4.1]** Input-filter and fixed-string matching fixes (`no security impact demonstrated`). Escapes literal `.` before `desktop` and forbids `/`, `..`, and leading `-`/`.` in `build_template_rpm` while accepting empty lists (`grep` exit 1) and still aborting the build on missing whitelist files (`grep` exit 2), and uses fixed-string `grep -F --` in both `mountPoints()` and `lsof` process selection in `umount-kill`. | `4/4` `pytest` tests (`logs/qubes-linux-template-builder-{pre,post}-fix.log`) + `sh -n`/`dash -n`/`bash -n` | `../../patches/verified/expansion/e4-qubes-extra/qubes-linux-template-builder.patch` |
| 10 | `qubes-python-hid` (`d4a75b0bd3ba -> d7519a2494de`) | **[LOW — Legacy Debian 9 `cython-hidapi` wrapper]** Local object-misuse safety fixes (`no security impact demonstrated`). Initializes and clears `_c_hid` across `close()`, `__dealloc__()`, and re-open to prevent UAF/double-free/NULL dereferences, returns `''` from `error()` when `_c_hid == NULL` so `except IOError: dev.error()` works after a failed `open()`, checks `malloc()` for `NULL` and negative lengths, raises `IOError` on negative hidapi return codes (matching upstream `cython-hidapi`), and matches `size_t` / `wchar.h` signatures in `chid.pxd` and `hid.pyx`. | Cython 3 + GCC & Clang `-Werror=incompatible-pointer-types`: `10/10` lifecycle & error cases executed against a mock `hidapi` library, and bundled `hidapi/linux/hid.c` compiles cleanly on both compilers (`logs/qubes-python-hid-{pre,post}-fix.log`) | `../../patches/verified/expansion/e4-qubes-extra/qubes-python-hid.patch` |
| 11 | `panic_report` (`057d15f51beb -> 01e28b1febb3`) | **[LOW — Public static web page `qr.qubes-os.org`, byte-identical to Round 1 & Round 2]** Client-side reliability and defense-in-depth fixes (`no DOM XSS or prototype pollution found; no security impact demonstrated`). Fixes `chunk.len` typo in `numbers_to_data2()`, replaces `String.fromCharCode.apply()` (stack overflow on >125 KiB logs + UTF-8 corruption) with `TextDecoder('utf-8')`, bounds `pako.Inflate` output at 2 MiB, catches malformed numeric inputs cleanly, replaces `innerHTML` with `textContent`, and adds a strict `<meta>` Content-Security-Policy. | `5/5` Node.js tests (`logs/panic_report-{pre,post}-fix.log`) | `../../patches/verified/expansion/e4-qubes-extra/panic_report.patch` |
| 12 | `qubes-mgmt-salt-base-overrides` (`ac7827c6e5f6 -> 333cae191625`) | **[LOW — Legacy R4.0 / Python 2 Salt overrides, byte-identical to Round 1 & Round 2]** Input-escaping and crash fixes (`no security impact demonstrated`). Escapes `locale` with `re.escape()` in `localemod.gen_locale()` before regex matching against `/usr/share/i18n/SUPPORTED` and `/etc/locale.gen`, passes argv lists instead of string commands to `cmd.retcode(..., python_shell=False)` *(note: `python_shell=False` already prevented shell execution; argv lists avoid Salt's internal string splitting on quotes or spaces)*, and adds missing `import sys` in `src/qubessaltpatches/config.py`. | `2/2` `pytest` tests (`logs/qubes-mgmt-salt-base-overrides-{pre,post}-fix.log`) | `../../patches/verified/expansion/e4-qubes-extra/qubes-mgmt-salt-base-overrides.patch` |

---

## Verified End-User Self-Check & Remediation for Installed Qubes ArchLinux Templates

Because published Qubes community ArchLinux template RPMs (`qubes-template-archlinux-4.3.0-202608190001` in R4.3 `templates-community-testing` and `qubes-template-archlinux-4.2.0-202309141139` in R4.2 `templates-community`) already contain the build-time pacman master secret key on their root filesystem, patching `qubes-builder-archlinux` protects future template builds while users with an **already-installed** `archlinux` TemplateVM should check and re-initialize their TemplateVM keyring.

Testing the procedure in a real Arch Linux `pacman` 7.1.0 container against the actual files extracted from the Qubes-signed `qubes-template-archlinux-4.3.0-202608190001.noarch.rpm` (`tests/test_archlinux_user_remediation.sh`, `logs/qubes-builder-archlinux-user-remediation.log`) highlighted three practical details required for a safe remediation:
1. **`ramfs` masks the underlying disk in a booted VM:** `/etc/fstab` mounts an empty `ramfs` over `/etc/pacman.d/gnupg/private-keys-v1.d` at boot, so checking `/etc/pacman.d/gnupg/private-keys-v1.d` directly in a running VM shows `0` files even when the `.key` file is sitting underneath on the TemplateVM's root disk. Binding `/` temporarily (`mount --bind / /mnt/root-check`) exposes the underlying root filesystem without unmounting `ramfs`. **Do not rely on the `ramfs` being there:** when the published 4.2 template image was booted in a lab under KVM (not under Qubes), the `ramfs` was missing in 8 of 11 boots, because that image's `/etc/fstab` also lists `/proc/xen` while the mount unit for it is masked, and `local-fs.target` then does not start. Whether the same happens under Qubes was not tested. The bind-mount check gives the right answer whether or not the `ramfs` is mounted.
2. **Keep the new master key in `ramfs`, never on disk:** Before deleting `/etc/pacman.d/gnupg`, unmount `/etc/pacman.d/gnupg/private-keys-v1.d` so the underlying leaked `.key` file is actually removed (and `rm -rf` does not hit `Device or resource busy`). Then recreate `/etc/pacman.d/gnupg/private-keys-v1.d` (`mode 0000`), mark it immutable (`chattr +i`), and **re-mount the `ramfs` before running `pacman-key --init`** so the newly generated ephemeral master private key stays strictly in RAM and vanishes when the TemplateVM shuts down.
3. **Qubes keyring filename & ASCII-armor detail:** Inside the installed Qubes ArchLinux template, `/usr/share/pacman/keyrings/` ships `archlinux.gpg` and **`qubesos-vm.gpg`** (not `qubes.gpg`), and `qubesos-vm.gpg` is ASCII-armored. Running `pacman-key --add /usr/share/pacman/keyrings/qubesos-vm.gpg` followed by `pacman-key --populate archlinux qubesos-vm` imports the Qubes repository signing key and locally signs all trusted Arch and Qubes keys (`[  full  ]` trust).

### 1. "Am I affected?" Self-Check (Run as `root` inside the `archlinux` TemplateVM)

```bash
mkdir -p /mnt/root-check
mount --bind / /mnt/root-check
find /mnt/root-check/etc/pacman.d/gnupg/private-keys-v1.d -type f -size +0c ! -name README -ls
umount /mnt/root-check && rmdir /mnt/root-check
pacman-key --finger pacman@localhost
```

- **Affected output:** Lists a non-empty `*.key` file (~3,789 bytes) on the underlying disk (for `qubes-template-archlinux-4.3.0-202608190001`, `88F86644797BFA44B3B740C4E0B2C31590A66331.key` with `Pacman Keyring Master Key` fingerprint `3FF9 24EE A035 1AFC 5418  560C 1EFE B636 D533 71BA`).
- **Not affected / remediated output:** `find` prints nothing (`0` `.key` files on disk).

### 2. Safe Remediation Commands (Run as `root` inside the `archlinux` TemplateVM, then shut down the TemplateVM)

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

`pacman-key --populate` prints `gpg: error reading key: No public key` (twice on a 4.3 template, once on 4.2). These lines appeared in every test run and the resulting keyring was correct each time.

Run the update of section 3 (`pacman -Syu`) **before** shutting down: while the new master key is still in RAM, a newer `archlinux-keyring` package can add its keys. Then shut down the `archlinux` TemplateVM (`poweroff`, or `qvm-shutdown --wait archlinux` from `dom0`) and restart any AppVMs based on it so the ephemeral `ramfs` master key is wiped from RAM.

Repeat these steps in every clone of the template and in every StandaloneVM made from it; each has its own copy of the keyring. The steps stop pacman from trusting the published key from now on. They cannot tell whether a package signed with that key was installed before.

**After every later boot the template has no pacman master key. That is the design: the key lives in RAM only.** Signature checks of packages keep working. But when an update brings a newer `archlinux-keyring`, pacman prints `==> ERROR: There is no secret key available to sign with.` and the new packager keys are not added. To add them, run this in the same session:

```bash
mountpoint -q /etc/pacman.d/gnupg/private-keys-v1.d || mount /etc/pacman.d/gnupg/private-keys-v1.d
pacman-key --init
pacman-key --populate archlinux qubesos-vm
```

Each such `pacman-key --init` adds one more "Pacman Keyring Master Key" to the public keyring; its secret half is gone again after shutdown.

### 3. Post-Mitigation Verification Commands

```bash
mkdir -p /mnt/root-check
mount --bind / /mnt/root-check
find /mnt/root-check/etc/pacman.d/gnupg/private-keys-v1.d -type f -size +0c ! -name README | wc -l
umount /mnt/root-check && rmdir /mnt/root-check
pacman-key --list-keys "Qubes OS"
pacman -Syu
```

Expected: `0` key files on the underlying root disk, `[  full  ]` trust on `Qubes OS 4.3 Archlinux Packages Signing Key` (`F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0`; on a 4.2 template: `Qubes OS 4.2 Archlinux Packages Signing Key`, `E5001C1D49BE9129DEEC06284C6270146C463D90`), and no signature error from `pacman -Syu`. If `pacman -Syu` is run in a later boot and upgrades `archlinux-keyring`, the one `There is no secret key available to sign with` message described above is expected.

### 4. Verbatim Container Verification Output (`logs/qubes-builder-archlinux-user-remediation.log`)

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

---

## Patch Verification & SHA-256 Digest Ledger (`../../patches/verified/expansion/e4-qubes-extra/SHA256SUMS.txt`)

*(Note: `Post-git am Tree` lists `git rev-parse HEAD^{tree}` after `git am`, which is deterministic regardless of who applies the patch or when.)*

| Patch File | Base `origin/HEAD` | Post-`git am` Tree | R2 -> R3 Status | Pre-Fix Suite | Post-Fix Suite | SHA-256 |
|---|---|---|---|---:|---:|---|
| `../../patches/verified/expansion/e4-qubes-extra/qubes-builder-archlinux.patch` | `02f6d3b47785` | `67006cee5e11` | Byte-identical (`cmp -s`) | `FAIL` | `PASS` | `21ad1ad2d84b8da1c2c4722c0f1cd091eac1a3ead1118491c635b7bc937eec75` |
| `../../patches/verified/expansion/e4-qubes-extra/qubes-builderv2.patch` | `12fc331b832e` | `8275a5be315b` | **Updated (R3, +11/-1)** | `FAIL` | `PASS` | `7873d7fbf616add26c6c4e5519527a6bb04545a272b10e15e62564b4da8f8f2c` |
| `../../patches/verified/expansion/e4-qubes-extra/qubes-virtgpu-host.patch` | `b81683f9b12d` | `00ef4d93b5ca` | Byte-identical (`cmp -s`) | `FAIL` | `PASS` | `98b7344ebf2a1c9bb0fec30e42ccd76a8c50ae7b447b8aa24e1b0c0ad59c3766` |
| `../../patches/verified/expansion/e4-qubes-extra/qubes-gui-rust.patch` | `d5fa72c40e6e` | `8af184189317` | Byte-identical (`cmp -s`) | `FAIL` | `PASS` | `7edbfe3791e01d62a74769b7dd4ba3bbce8ad04554821745496ccf9e82a2984e` |
| `../../patches/verified/expansion/e4-qubes-extra/qubes-builderv2-github.patch` | `4d5630ed3c3c` | `3a1c95b22d71` | **Updated (R3, +4/-0)** | `FAIL` | `PASS` | `7895067109f0b4a34119991713d94a53eb99d745269c3cc98bda2cd7173ffdab` |
| `../../patches/verified/expansion/e4-qubes-extra/qvm-create-windows-qube.patch` | `c8a9cb09e93a` | `381a85d99616` | Byte-identical (`cmp -s`) | `FAIL` | `PASS` | `0c45c170acc06744a1f289aa9ffbb28088034fa6054c5e2b936c2d99dc97bf0e` |
| `../../patches/verified/expansion/e4-qubes-extra/qubes-core-vchan-socket.patch` | `e1da6dacf190` | `3e2a04041448` | **Updated (R3, +3/-2)** | `FAIL` | `PASS` | `9caeccd1d05e300b7ed495bc767d52748340c1e9404ed558aec6dbccf8b3ea7b` |
| `../../patches/verified/expansion/e4-qubes-extra/qubes-pecheck.patch` | `fce643c01882` | `696ed1b47757` | Byte-identical (`cmp -s`) | `FAIL` | `PASS` | `e87520b5ad30ad7a35293386f75e6b7cef471f81c27286f91fabb7a957e983a7` |
| `../../patches/verified/expansion/e4-qubes-extra/qubes-linux-template-builder.patch` | `44e9d8f979ec` | `a90de7a080de` | Byte-identical (`cmp -s`) | `FAIL` | `PASS` | `c02bfdf0238306f3d7cbeac5cfc0b8d46b04253ee2e467e899e4c45dd554e22f` |
| `../../patches/verified/expansion/e4-qubes-extra/qubes-python-hid.patch` | `d4a75b0bd3ba` | `d7519a2494de` | Byte-identical (`cmp -s`) | `FAIL` | `PASS` | `d9eeb37036839069e326713d6dd51f18d7a715183703f2b54466ce006b3a24f7` |
| `../../patches/verified/expansion/e4-qubes-extra/panic_report.patch` | `057d15f51beb` | `01e28b1febb3` | Byte-identical (`cmp -s`) | `FAIL` | `PASS` | `dc7be43015834a2dc87c479e895bad2b1ba412249ed550c8fe4d85581bea91fa` |
| `../../patches/verified/expansion/e4-qubes-extra/qubes-mgmt-salt-base-overrides.patch` | `ac7827c6e5f6` | `333cae191625` | Byte-identical (`cmp -s`) | `FAIL` | `PASS` | `46d6e032d180f443f90154642201c403fbc00d9be46af3a819dd4311fe91af82` |

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** `0` cross-qube `PC` control in the default Qubes R4.3 `dom0`/guest runtime TCB; **Class D (build-host infrastructure only)** pre-fix on `qubes-builderv2` / `qubes-builderv2-github` host-`git` `.git/config` isolation -> **closed post-fix (`0` hits)**; **Class A2 / Class B / Class C** across `qubes-builder-archlinux`, `qubes-core-vchan-socket`, `qubes-pecheck`, `qubes-virtgpu-host`, `qubes-gui-rust`, and companion repos (`PC_CONTROLLED = 0` post-fix)
- **What the proof shows:** None of these 15 repositories runs in the default Qubes OS R4.3 `dom0`/guest TCB. `qubes-builder-archlinux` shipped an unprotected `pacman` master GPG secret key in opt-in community template RPMs (`Class A2` key-hygiene defect; no native memory corruption or remote exploit shown). On **build hosts** running `qubes-builderv2` or `qubes-builderv2-github`, pre-fix host-side `git` calls on `.git/` returned by an untrusted `fetch` cage could trigger `.git/config` (`core.fsmonitor` / `gpg.program`) helper execution (`build_host_cmd_hits = 1` pre-fix -> **`0` post-fix** with `.git/config` allowlisting, explicit `--git-dir`/`--work-tree`, and `-c core.fsmonitor=false -c core.hooksPath=/dev/null -c protocol.allow=never`). C `pc_guard` + `elf_cfg_check.py` harnesses on `qubes-core-vchan-socket` and `qubes-pecheck` confirm `0` dynamic indirect calls and `PC_CONTROLLED = 0` pre- and post-fix.
- **Proof artifacts & recorded trace:** [`lane-18-expansion-51-56.md`](../../verification/pc-control-proofs/proofs/lane-18-expansion-51-56.md) (JSON verdict: [`lane-18-expansion-51-56.json`](../../verification/pc-control-proofs/verdicts/lane-18-expansion-51-56.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Multi-step supply-chain verification (`Untrusted Git repo → Fetch cage copy_out → Build-host git`):** [`lane-26-chain-whonix-vpn-builderv2-supplychain.md`](../../verification/pc-control-proofs/proofs/lane-26-chain-whonix-vpn-builderv2-supplychain.md) ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)) executes the 3-stage pipeline and verifies two independent post-fix circuit-breakers (`.git/config` key allowlisting at Stage 2 and `-c core.fsmonitor=false -c core.hooksPath=/dev/null -c protocol.allow=never` at Stage 3).
- **Reproduce from a clone of this repository:**
  ```bash
  PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-18-expansion-51-56/tests/run_test.py
  ```
