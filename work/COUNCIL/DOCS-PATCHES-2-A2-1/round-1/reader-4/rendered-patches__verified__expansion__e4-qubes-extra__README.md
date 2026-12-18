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

[collapsed: Review records]

Three other repositories audited `CLEAN`: `qubes-gnome-software-plugin`, `qubes-release-configs` and `qubes-secpack` ([coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e4-qubes-extra-coverage.md)).

[collapsed: Each patch's base commit, tree after git am and changes]

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
