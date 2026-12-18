# The opt-in Arch Linux template ships its pacman master secret key, and 11 fixes for Qubes build, signing and prototype repositories (12 patches across 15 repositories)

 The official, Qubes-signed Arch Linux template packages for R4.3 and R4.2 contain the master secret key trusted by the template's `pacman` keyring. With that key public, only HTTPS to the mirrors protects package installs. No remote compromise was demonstrated. [WORKAROUNDS.md, section 20](../../../../advisories/WORKAROUNDS.md#20-opt-in-qubes-archlinux-templatevm-shipped-pacman-master-secret-key-self-check--keyring-rotation) has the self-check and keyring reset commands.

The other 11 patches fix the Qubes build and signing tools, two unreleased Rust prototypes and several small or legacy repositories. None of the 12 qualify for a Qubes security bulletin. See [advisory 53](../../../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md) (`0` QSBs).

## The patches

| Patch | Fix and rating |
|---|---|
| [qubes-builder-archlinux.patch](qubes-builder-archlinux.patch) | The template build leaves the pacman master secret key in the published image. HIGH for users of the opt-in Arch Linux template. |
| [qubes-builderv2.patch](qubes-builderv2.patch) | Build and signing infrastructure: payloads of 100 MB or more are cut before signing, and host `git` calls run on the `.git` that the untrusted fetch cage returns. MEDIUM. |
| [qubes-virtgpu-host.patch](qubes-virtgpu-host.patch) | The unreleased Rust Virtio-GPU backend doesn't bound sizes that the guest controls. MEDIUM. |
| [qubes-gui-rust.patch](qubes-gui-rust.patch) | A hang and a panic in the unreleased Rust GUI protocol crates. LOW-MEDIUM. |
| [qubes-builderv2-github.patch](qubes-builderv2-github.patch) | The GitHub build automation runs host `git` calls the same way, plus webhook fixes. LOW-MEDIUM. |
| [qvm-create-windows-qube.patch](qvm-create-windows-qube.patch) | Download, error-code and argument fixes in this opt-in community tool. LOW. |
| [qubes-core-vchan-socket.patch](qubes-core-vchan-socket.patch) | The test and development `libvchan` over sockets spins at 100% CPU and leaks descriptors. LOW. |
| [qubes-pecheck.patch](qubes-pecheck.patch) | Crashes and an endless loop in the PE validator under review. LOW. |
| [qubes-linux-template-builder.patch](qubes-linux-template-builder.patch) | The legacy builder v1 doesn't escape `.` in its whitelist filter, and `umount-kill` matches paths as patterns. LOW. |
| [qubes-python-hid.patch](qubes-python-hid.patch) | A closed device object of the legacy HID wrapper can be used after free or freed twice. LOW. |
| [panic_report.patch](panic_report.patch) | The static panic-report decoder fails on large reports and has no size cap or CSP. LOW. |
| [qubes-mgmt-salt-base-overrides.patch](qubes-mgmt-salt-base-overrides.patch) | Escaping and crash fixes in the legacy R4.0 Salt overrides. LOW. |

No security impact was demonstrated for the seven LOW patches. `panic_report` has no DOM XSS.

## Where they were sent

The Arch Linux template key is filed as [qubes-issues#11350](https://github.com/QubesOS/qubes-issues/issues/11350), with tested re-keying commands in its first comment, and with the PGP-signed pull requests [qubes-builder-archlinux#83](https://github.com/QubesOS/qubes-builder-archlinux/pull/83) and [qubes-core-agent-linux#712](https://github.com/QubesOS/qubes-core-agent-linux/pull/712). On 10 December 2026 marmarek wrote on the issue: "FYI community templates are not covered by security support, so there will be no QSB for this one. But (if correct) this definitely want fixing." On 16 December DemiMarie asked on #712 whether it should also import a revocation for the published keys, and the audit answered the same day. All three were open on 18 December 2026.

The `qubes-builderv2` host `git` fix stays in this repository: it requires an already compromised fetch cage and has no small fix. The other patches weren't filed either. A later fix of the same `install.sh` check of `qvm-create-windows-qube` is patch `02` in [`final-completion-20261212`](../../final-completion-20261212/README.md), which went upstream as [qubes-issues#11392](https://github.com/QubesOS/qubes-issues/issues/11392) with [qvm-create-windows-qube#102](https://github.com/QubesOS/qvm-create-windows-qube/pull/102), both open on 18 December 2026. Advisory 53 keeps the current state.

## How they were tested

Each file applies with `git am --whitespace=error` onto the upstream `origin/HEAD` of 9 December 2026, as recorded in the [manifest of upstream heads](../../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json). Each test failed before its patch and passed afterward:

- real Arch Linux template builds, in a container and in KVM with `ext4`,
- the upstream CI of `qubes-builderv2` and `qubes-builderv2-github` on Fedora 42 (`black -l 80`, `mypy`, `shellcheck`, `pytest` parity),
- `RUSTFLAGS="-D warnings" cargo test`,
- GCC and Clang suites with `-Wall -Wextra -Werror -fsanitize=address,undefined`.

Two model families each reported `12/12 PASS`.

<details>
<summary>Review records</summary>

[`anthropic/claude-fable-5-2`](../../../../verification/verified-patches/expansion/reviews/fable-5-2-e4-qubes-extra-review.md) passed `9/12` in round 2 and the other `3/12` as combined round-3 patches. [`google/gemini-4-carbon`](../../../../verification/verified-patches/expansion/reviews/gemini-4-carbon-e4-qubes-extra-review.md) passed `12/12` in round 3.

</details>

Three other repositories audited `CLEAN`: `qubes-gnome-software-plugin`, `qubes-release-configs` and `qubes-secpack` ([coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e4-qubes-extra-coverage.md)).

<details>
<summary>Each patch's base commit, tree after <code>git am</code> and changes</summary>

### `qubes-builder-archlinux.patch`

`QubesOS/qubes-builder-archlinux` at `02f6d3b47785`; tree after `git am`: `67006cee5e11`.

`arch-chroot-lite:91` omitted `"$1"` on `setup_volatile_secret_key_dir`. That made the official, published and Qubes-signed R4.3 (`4.3.0-202608190001`) and R4.2 (`4.2.0-202309141139`) Arch Linux template RPMs ship an unprotected `Pacman Keyring Master Key <pacman@localhost>` secret key on disk. `pacman` inside the template trusts that key, so only the HTTPS transport of the mirrors is left; no remote compromise was demonstrated. The patch also isolates `gpgv` in `00_prepare.sh` through `gpg --dearmor`, clears `chattr -i` when the bootstrap cache is refreshed, and signs the Qubes repository key in one ephemeral `arch-chroot-lite` call.

### `qubes-builderv2.patch`

`QubesOS/qubes-builderv2` at `12fc331b832e`; tree after `git am`: `8275a5be315b`.

Fixes the `head --bytes=100MB -> 100M` boundary truncation in `PESign` and `WinSign`. Isolates the host-side `git` calls (`get_version`, `get_source_commit_hash`, `qb package diff`, and `FetchPlugin` after `copy_out`) across hostile `.git`, `.git/modules`, bare-parent and `core.worktree` layouts (`9/9 -> 0/9`), while keeping `safe.directory` and the 500-byte tag bound of upstream. Counts the primary-key fingerprints of `VALIDSIG` field 10 toward `--minimum-distinct-maintainers`.

### `qubes-virtgpu-host.patch`

`QubesOS/qubes-virtgpu-host` at `b81683f9b12d`; tree after `git am`: `00ef4d93b5ca`. Unreleased Rust Virtio-GPU backend under development.

Enforces `MAX_MEM_ENTRIES = 16384` and checked byte bounds in `GpuCommand::decode()` (`ResourceAttachBacking`, `ResourceCreateBlob`; `SUBMIT_3D` stays bounded by `reader.available_bytes()`), writes `plane_info` in `OkResourcePlaneInfo`, bounds `OkEdid`, uses `write_all` in `OkCapset`, and replaces `Renderer` panics with errors (`16/16` in `cargo test` with `-D warnings`).

### `qubes-gui-rust.patch`

`QubesOS/qubes-gui-rust` at `d5fa72c40e6e`; tree after `git am`: `8af184189317`. Unreleased Rust GUI crates under development.

Fixes an endless loop of `ReadState::Discard` on a partial message, rejects unknown messages on `Kind::Daemon`, fixes the panic of a 0-byte `Msg::Unmap` and the dropped `Msg::Configure`, sets `ShmCmd::KIND = Msg::MfnDump`, fixes `vchan --no-default-features`, and keeps `0` `#[allow(dead_code)]` (`-D warnings` clean).

### `qubes-builderv2-github.patch`

`QubesOS/qubes-builderv2-github` at `4d5630ed3c3c`; tree after `git am`: `3a1c95b22d71`. 

Isolates all 9 host-side `git` calls in `notify_issues.py` (`4/4 -> 0/4` hostile layouts), supports multi-distro `Upload-component` (lists separated by commas and spaces), compares UTF-8 `bytes` with `hmac.compare_digest` (HTTP 403 instead of 500 on non-ASCII input), sets Jinja2 `autoescape=True`, and adds checks to `TriggerBuild` and `BuildLog`.

### `qvm-create-windows-qube.patch`

`QubesOS/qvm-create-windows-qube` at `c8a9cb09e93a`; tree after `git am`: `381a85d99616`. An opt-in community tool; no security impact demonstrated.

Fixes the `$part_file` cleanup of `mido.sh`, POSIX `handle_curl_error`, and the `[?]LinkID=` regex for evaluation downloads. Verifies the signature of the pinned `HEAD` in `install.sh`, validates `--iso`, `--answer-file` and `--packages` under `bash` and `dash`, and removes the temporary dom0 `qubes.Filecopy` policy on `EXIT` and `ERR`.

### `qubes-core-vchan-socket.patch`

`QubesOS/qubes-core-vchan-socket` at `e1da6dacf190`; tree after `git am`: `3e2a04041448`. The socket `libvchan` for tests and development; no security impact demonstrated.

Ends the 100% CPU `POLLHUP` spin of `comm_loop()` when `read_ring` is full, with `0` bytes lost across `14/14` clean-close and unread-peer-close scenarios (`(POLLHUP | POLLERR) && !POLLIN` plus `MSG_PEEK | MSG_DONTWAIT`). Fixes the shift overflow and `MAP_FAILED` of `ring_init`, and plugs descriptor and `mmap` leaks (GCC and Clang with ASan and UBSan, and 22 upstream Python tests).

### `qubes-pecheck.patch`

`QubesOS/qubes-pecheck` at `fce643c01882`; tree after `git am`: `696ed1b47757`. PE validator under development (`for-review`); no security impact demonstrated.

Fixes the `assert` on an empty section name, the 4-bit alignment mask `0x00F00000`, the undefined behaviour of `%.*s` with `NULL`, and the EOF loop on `read() == 0` (GCC and Clang with ASan and UBSan).

### `qubes-linux-template-builder.patch`

`QubesOS/qubes-linux-template-builder` at `44e9d8f979ec`; tree after `git am`: `a90de7a080de`. The legacy Builder v1; no security impact demonstrated.

Escapes the `.desktop` whitelist filter and aborts on a missing whitelist file (`grep` exit 2), and uses `grep -F --` in `umount-kill`.

### `qubes-python-hid.patch`

`QubesOS/qubes-python-hid` at `d4a75b0bd3ba`; tree after `git am`: `d7519a2494de`. A legacy wrapper from the Stretch era; no security impact demonstrated.

Guards the use-after-free and double free of a closed `_c_hid`, returns `''` from `error()` after a failed `open()`, and checks `malloc()` and negative lengths (GCC and Clang, Cython 3).

### `panic_report.patch`

`QubesOS/panic_report` at `057d15f51beb`; tree after `git am`: `01e28b1febb3`. The static decoder of `qr.qubes-os.org`; no DOM XSS and no security impact demonstrated.

Fixes the `chunk.len` typo and the `TextDecoder('utf-8')` decode of reports over 125 KiB, adds a 2 MiB `pako.Inflate` cap, uses `textContent`, and adds a `<meta>` CSP.

### `qubes-mgmt-salt-base-overrides.patch`

`QubesOS/qubes-mgmt-salt-base-overrides` at `ac7827c6e5f6`; tree after `git am`: `333cae191625`. The legacy Salt overrides of R4.0; no security impact demonstrated.

Escapes the `locale` regex in `gen_locale()`, passes argument lists to `cmd.retcode`, and adds `import sys`.

</details>

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
