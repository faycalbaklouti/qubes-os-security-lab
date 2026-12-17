# LHF-SWEEP-SH-RUST-20261217: Shell, Rust, and Dependency Static-Analysis Sweep

Mechanical static-analysis and known-vulnerability sweep across shell scripts, Rust crates, dependency manifests, and shipped vendored upstream archives in `/srv/qubes-lab/repos` (260 repositories) and `/srv/qubes-lab/community-repos` (34 repositories), plus explicit exclusion of `/srv/qubes-lab/forks/linux-next` (295 total). All scans ran on the `aws` host (`boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) using tools installed exclusively under `/srv/qubes-lab/tools/sh-rust/`.

## Ranked Leads (by Plausible Severity)

| Rank | Plausible severity | Lead file | Repository / scope | Summary |
|---:|---|---|---|---|
| 1 | High (if live udev preserves TAB) / Medium | `leads/qubes-linux-utils-udev-block-add-change-env-injection.md` | `QubesOS/qubes-linux-utils` (`main` `3272160ced6a`, shipped default) | `udev-block-add-change:58-64` (`refresh_another()`) runs as root via `udev` in `dom0`/`sys-usb`/storage qubes, strips only ASCII space (`tr ' ' ':'`), and passes unquoted `$launch_env` to `env -i PATH=$PATH $launch_env $0`; any `E:` property preserving TAB (`\x09`, e.g. `ID_LOOP_BACKING_FILENAME` or raw USB/SCSI/dm property) executes arbitrary commands as root. |
| 2 | Medium | `leads/securedrop-client-cargo-lock-url-and-h2-cves.md` | `freedomofpress/securedrop-client` (`main` `72630be6f5c6`, community) | `Cargo.lock` pins `<email>` (`RUSTSEC-2026-0592`, stack overflow in `Url::origin()` on nested `blob:` URLs) directly reachable from untrusted `sd-app` stdin (`proxy/src/main.rs:279,285`), plus `<email>` (`RUSTSEC-2026-0258`, empty DATA frame DoS with unbounded `incoming_request.timeout`) and `<email>` (`RUSTSEC-2026-0386`). |
| 3 | Medium | `leads/qubes-vmm-xen-stubdom-linux-vendored-libusb-and-busybox-cves.md` | `QubesOS/qubes-vmm-xen-stubdom-linux` (`main` `33cfacfd50a1`, shipped R4.3/R4.4) | HVM `full` stubdomain links `libusb-1.0.23` (`CVE-2026-23679` NULL deref in `parse_interface`, `CVE-2026-47104` 1-byte OOB read in `parse_iad_array` on malformed USB passthrough descriptors) and compiles `busybox-1.38.0` with `CONFIG_VOLUMEID=y`, `CONFIG_TAR=y`, `CONFIG_CPIO=y`, and `CONFIG_AWK=y`. |
| 4 | Medium (planned R4.4) / Low (unshipped R4.3) | `leads/rust-vmm-xen-retry-paged-pages-oob-and-map-resource-leak.md` | `QubesOS/rust-vmm-xen` (`virtio-pvh` `96695ad21678`, unshipped WIP) | `xen-ioctls/src/xfm/xfm.rs:145-212` (`retry_paged_pages`) lacks an `if i >= pages { break; }` guard after scanning `err[]`, passing `arr.add(pages)`/`err.add(pages)` (1 element OOB) to `IOCTL_PRIVCMD_MMAPBATCH_V2` (kernel OOB write past `err_vec`); plus inverted `if !addr.is_null()` munmap cleanup in `xenforeignmemory_map_resource` (`xfm.rs:105`) and VMA leaks. |
| 5 | Medium (planned R4.4) / Low (unshipped R4.3) | `leads/qubes-vhost-frontend-xfm-unsound-mut-from-ref-and-vcpu-oob.md` | `QubesOS/qubes-vhost-frontend` (`xenbus` `2df70bc8c71b`, unshipped WIP) | `src/xfm.rs:29-71` (`clippy::mut_from_ref`) creates `&mut ioreq` from `&self` over Xen/guest shared memory and indexes `self.ioreq.offset(vcpu as isize)` without checking NULL or the hardcoded 1-page (128-vCPU) mapping; plus `src/xec.rs:63` `.unwrap()` panic and `src/mmio.rs:53` `nr_pages - 4` underflow. |
| 6 | Low-Medium | `leads/securedrop-client-app-zod-unconstrained-array-oom.md` | `freedomofpress/securedrop-client` (`main` `72630be6f5c6`, community) | Runtime `app/package.json` dependency `<email>` (`GHSA-mrhx-c7xc-m3w5` / `CVE-2023-54404`) validates untrusted server JSON via unconstrained `z.array(UUIDSchema)` (`app/src/schemas.ts:75,85`), enabling OOM crash in `sd-app`. |
| 7 | Low | `leads/nixos-qubes-notification-proxy-cargo-lock-unsound-deps.md` | `QubesOS/qubes-notification-proxy` (`b8c3dd971f21`) & `CertainLach/nixos-qubes` (`d50ecf2185ed`) | Arch/NixOS `Cargo.lock` files pin `<email>`/`1.53.1` (`RUSTSEC-2026-0386`), `<email>` (`RUSTSEC-2026-0486`), unmaintained `<email>` (`RUSTSEC-2025-0141`, directly deserializing untrusted guest frames in `notification-proxy-server.rs:35`), plus `<email>` (3 CVEs), `<email>`, and `<email>` in NixOS. |
| 8 | Low (unshipped) | `leads/qubes-system76-firmware-cargo-lock-23-cves-tar-and-openssl.md` | `QubesOS/qubes-system76-firmware` (`master` `b64262e18768`, not in R4.3/R4.4 builder configs) | `Cargo.lock` pins 23 RustSec CVEs including `<email>` (`RUSTSEC-2021-0080` CVSS 7.5, `2026-0067`, `2026-0068`, called via `unpack_in()` at `src/util.rs:38`), 11 `<email>` CVEs, `<email>`, `<email>`, `<email>`, and `<email>`. |
| 9 | Low | `leads/maqp-tfc-pinned-requirements-cves.md` | `maqp/tfc` (`master` `ab76f2d8a829`, community) | `install/requirements.txt` and `install/requirements-relay.txt` pin `cryptography==46.0.6` (statically linked vulnerable OpenSSL wheel `GHSA-537c-gmf6-5ccf` and `GHSA-p423-j2cm-9vmq`, imported by `x448.py`), plus `urllib3==2.6.3`, `certifi==2026.2.25`, and `idna==3.11`. |

## Tools and Versions

All tools were installed under `/srv/qubes-lab/tools/sh-rust/` on `aws` (never into system Python).

| Tool | Version | Invocation / Notes |
|---|---|---|
| `shellcheck` | `0.10.0` | `shellcheck -S warning -f json1` across all 160 in-scope shell repos (1,868 shell scripts including extensionless `qubes-rpc/*` and `tools/hotplug/Linux/*` scripts) |
| `semgrep` | `1.189.0` | `r/bash` (note: `p/bash` returns HTTP 404 on `semgrep.dev`, so `r/bash` with all 7 bash rules was cached to `raw/semgrep-bash/r-bash.yaml` and run across all 1,868 scripts) and `p/rust` (cached to `raw/semgrep-rust/p-rust.yaml`, run across all 14 Rust repos / 513 `.rs` files) |
| `rustc` / `cargo` / `cargo-clippy` | `rustc 1.100.1` (2026-11-25) / `cargo 1.100.1` / `clippy 0.1.100` | `cargo clippy --all-targets --message-format=json` in clean scratch copies under `/tmp/lhf-rust-clippy*` (upstream clones unmodified); 6 of 13 `Cargo.toml` repos built cleanly, 2 produced partial lints before `#![deny]`/deprecated errors (`qubes-gui-rust`, `qubes-rpm-oxide`), 5 failed to build due to missing C system libs (`pkg-config`/OpenSSL/virglrenderer) or unresolvable private/path crates (`p9 ^0.3.3`, `qubes-castable`, `ecflash`) |
| `cargo-audit` | `0.23.0` | `cargo-audit audit --json -f <Cargo.lock>` on all 11 committed `Cargo.lock` files plus 5 scratch-generated lockfiles (`rust-vmm`, `rust-vmm-xen`, `vhost`, `qubes-notification-proxy`, `qubes-rpm-oxide`) |
| `osv-scanner` | `2.7.1` (`osv-scalibr 0.5.3`) | `osv-scanner scan source --recursive --format json` across `/srv/qubes-lab/repos` and `/srv/qubes-lab/community-repos` |
| `pip-audit` | `2.10.1` | `pip-audit -r <file> --format json --disable-pip --no-deps` across all 24 `requirements*.txt` files |
| `custom-shell-audit` | lane script | Supplementary regex pass over boundary shell paths for `eval`, `sh -c`, `su -c`, unquoted `QREXEC_*`, unquoted `qubesdb-read`/`xenstore-read`, `find -exec sh -c {}` |
| `vendored-versions` | lane script + OSV API | Cataloged all 58 packaging repos with `.sha512`/`.sha256` archives and queried `api.osv.dev/v1/query` for shipped R4.3/R4.4 upstream tarballs (`libusb-1.0.23`, `busybox-1.38.0`, `xorg-server-21.1.23`, `salt-3007.15`, `seabios-1.16.2`, `fwupd-2.0.16`, `pulseaudio-14.2`) |

## Hit Counts per Tool and Triage Counts

| Tool / Analyzer | Raw hits | Triaged boundary rows | `possible issue` | `known` | `not reachable from another qube` | `false positive` | Skipped (style / non-boundary / test) |
|---|---:|---:|---:|---:|---:|---:|---:|
| `shellcheck` | 2974 (176 err, 2798 warn) | 198 | 4 | 72 | 105 | 17 | 632 style + 2143 non-bnd/test |
| `semgrep-bash` | 3698 | 191 | 19 | 130 | 38 | 4 | 3507 style/non-bnd/test |
| `custom-shell-audit` | 247 | 132 | 0 | 55 | 66 | 11 | 115 source/tmp checked |
| `semgrep-rust` | 1260 (1246 unsafe, 14 other) | 86 | 2 | 14 | 13 | 57 | auto-generated bindings/kvm/tests skipped; hand-written unsafe grouped by file (72 files) |
| `cargo-clippy` | 202 warn + 18 err | 9 | 1 | 0 | 0 | 8 | 200 style/dead-code/deprecated |
| `cargo-audit` | 35 vuln + 49 warn (16 locks) | 84 | 43 | 0 | 0 | 41 | 0 skipped (all 84 triaged) |
| `osv-scanner` | 586 entries (68 repos, 518 comm) | 95 | 6 | 0 | 84 | 5 | Cargo.lock deduped via cargo-audit; non-Cargo grouped per pkg@ver (95 rows) |
| `pip-audit` | 38 entries (24 req files) | 9 | 5 | 0 | 1 | 3 | deduped per pkg@ver (9 rows) |
| `vendored-versions` | 58 packaging repos / 7 shipped OSV checks | 4 | 2 | 1 | 1 | 0 | clean/unshipped repos noted in `raw/packaged-versions.json` |
| **Total** | — | **808** | **82** | **272** | **308** | **146** | — |

## Non-Security Notes Observed

- **`QubesOS/qubes-gui-rust` (`qubes-gui-connection/src/lib.rs:287-289`, `main` `d5fa72c40e6e`, unshipped):** In `Kind::Daemon` protocol negotiation, `let version = version.min(qubes_gui::PROTOCOL_VERSION_MINOR);` compares the combined `major<<16 | minor` `u32` against `PROTOCOL_VERSION_MINOR` (`u32`), zeroing the major version (`0.<minor>`) in `self.xconf.version` and causing `Kind::Agent` to reject the handshake. Functional bug only (no security impact; not shipped in R4.3).

- **`QubesOS/qubes-xorg-x11-server` (`main` `4578e5786206`, `21.1.23`, shipped in R4.3/R4.4 dom0):** Confirmed 22 unpatched 2026 X.Org X Server CVEs (`CVE-2026-55999`, `CVE-2026-56000`, `CVE-2026-88812`, `CVE-2026-93515..93524`, `CVE-2026-93536`, `CVE-2026-109091..109096`, `CVE-2026-109903..109904`, fixed in upstream `21.1.24`–`21.1.26`). Recorded as **`known`** in `triage.tsv` because all 22 are already cataloged in `EXP-U38/cve/cve-table.tsv` and `EXP-U38/SUMMARY.md` (`EXP-U38-03`).

- **`cargo clippy` build failures on `aws` (5 crates without clippy output):** `community/Rudd-O__qubes-shared-folders` (`p9 ^0.3.3` not on crates.io), `community/freedomofpress__securedrop-client` (missing `pkg-config` for `openssl-sys`), `repos/qubes-gui-agent-wayland` (path dep `qubes-castable` outside crate), `repos/qubes-system76-firmware` (external `ecflash` dep), `repos/qubes-virtgpu-host` (missing `pkg-config` for `rutabaga_gfx`/`virglrenderer`). All 5 were still scanned with `semgrep p/rust` and `cargo audit`.

## Scope Classification (All 295 Repositories)

- **Total cataloged:** `295` (`260` in `/srv/qubes-lab/repos`, `34` in `/srv/qubes-lab/community-repos`, plus `forks/linux-next`).
- **In scope:** `175` repositories (`160` shell repos / `1,868` scripts, `14` Rust repos / `513` `.rs` files / `11` committed `Cargo.lock` files, `40` manifest repos).
- **Out of scope:** `120` repositories (zero shell/Rust code and no lockfile/requirements manifests, packaging/test-helper-only scripts, or explicitly skipped `forks/linux-next`).
- Full machine-readable table: `raw/repo-scope.tsv`.

<details><summary>Complete 295-repository scope table (in / out and reason)</summary>

| Repository | In scope | Scan types | Role | Reason |
|---|---|---|---|---|
| `community/3hhh__qcrypt` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 3 scripts) |
| `community/CertainLach__nixos-qubes` | yes | `shell,rust,manifest` | `community-cross-qube` | shell IN (community-cross-qube, 6 scripts); rust IN (0 .rs, 1 Cargo.lock); manifest IN (3 files) |
| `community/Qubes-Community__Contents` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 18 scripts) |
| `community/Rudd-O__ansible-qubes` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 1 scripts) |
| `community/Rudd-O__git-remote-qubes` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 1 scripts) |
| `community/Rudd-O__qubes-network-server` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=n/a) checked in vendored/packaged version sweep |
| `community/Rudd-O__qubes-pass` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 2 scripts) |
| `community/Rudd-O__qubes-shared-folders` | yes | `shell,rust,manifest` | `community-cross-qube` | shell IN (community-cross-qube, 1 scripts); rust IN (1 .rs, 1 Cargo.lock); manifest IN (1 files) |
| `community/Rudd-O__qubes-vpn` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 5 scripts) |
| `community/TommyTran732__QubesOS-Scripts` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 19 scripts) |
| `community/a-barinov__liteqube` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 121 scripts) |
| `community/ben-grande__qusal` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 72 scripts) |
| `community/codewhitesec__qubes-keepass` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 1 scripts) |
| `community/evq__qubes-nixos-template` | yes | `shell,manifest` | `community-cross-qube` | shell IN (community-cross-qube, 1 scripts); manifest IN (1 files) |
| `community/freedomofpress__securedrop-client` | yes | `shell,rust,manifest` | `community-cross-qube` | shell IN (community-cross-qube, 20 scripts); rust IN (4 .rs, 1 Cargo.lock); manifest IN (13 files) |
| `community/freedomofpress__securedrop-export` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `community/freedomofpress__securedrop-log` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `community/freedomofpress__securedrop-proxy` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `community/freedomofpress__securedrop-workstation` | yes | `shell,manifest` | `community-cross-qube` | shell IN (community-cross-qube, 8 scripts); manifest IN (2 files) |
| `community/henn__qubes-app-split-ssh` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 1 scripts) |
| `community/hkbakke__qubes-wireguard` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 2 scripts) |
| `community/kushaldas__qubes_ansible` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `community/maqp__tfc` | yes | `shell,rust,manifest` | `community-cross-qube` | shell IN (community-cross-qube, 6 scripts); rust IN (1 .rs, 1 Cargo.lock); manifest IN (4 files) |
| `community/mirage__mirage-qubes` | yes | `manifest` | `manifest-only` | manifest IN (2 files) |
| `community/nil0x42__qubes-screenshooter` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `community/raffaeleflorio__qubes-url-redirector` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `community/reynir__qubes-mirage-ssh-agent` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `community/rustybird__qubes-split-dm-crypt` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 13 scripts) |
| `community/tasket__Qubes-VM-hardening` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 4 scripts) |
| `community/tasket__Qubes-vpn-support` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 7 scripts) |
| `community/tasket__wyng-backup` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 3 scripts) |
| `community/tasket__wyng-util-qubes` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `community/unman__qubes-sync` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 2 scripts) |
| `community/unman__shaker` | yes | `shell` | `community-cross-qube` | shell IN (community-cross-qube, 19 scripts) |
| `repos/anon-apps-config` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 5 scripts) |
| `repos/anon-apt-sources-list` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 1 scripts) |
| `repos/anon-connection-wizard` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/anon-gw-anonymizer-config` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 22 scripts) |
| `repos/anon-gw-base-files` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 3 scripts) |
| `repos/anon-meta-packages` | no | `none` | `out-of-scope` | shell OUT: Debian build helper override only (make-helper-overrides.bsh) |
| `repos/anon-ws-base-files` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 3 scripts) |
| `repos/anon-ws-disable-stacked-tor` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 8 scripts) |
| `repos/apparmor-profile-dist` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 1 scripts) |
| `repos/apparmor-profile-hexchat` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/apparmor-profile-thunderbird` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/apparmor-profile-torbrowser` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/bindp` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 1 scripts) |
| `repos/bootclockrandomization` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 3 scripts) |
| `repos/corridor` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 13 scripts) |
| `repos/damngpl` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/debug-misc` | no | `none` | `out-of-scope` | shell OUT: Debugging/crash-testing scripts, not cross-qube boundary |
| `repos/dist-base-files` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 14 scripts) |
| `repos/gpg-bash-lib` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 10 scripts) |
| `repos/grub-live` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 6 scripts) |
| `repos/grub-upstream` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 31 scripts) |
| `repos/hardened-kernel` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 3 scripts) |
| `repos/helper-scripts` | yes | `shell,manifest` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 165 scripts); manifest IN (1 files) |
| `repos/initializer-dist` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 7 scripts) |
| `repos/kicksecure-base-files` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 8 scripts) |
| `repos/kicksecure-meta-packages` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 3 scripts) |
| `repos/kicksecure-network-conf` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 1 scripts) |
| `repos/kicksecure-welcome-page` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 3 scripts) |
| `repos/kloak` | no | `none` | `out-of-scope` | shell OUT: Build/fuzz helper scripts only (C daemon covered by C sweep) |
| `repos/legacy-dist` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 6 scripts) |
| `repos/live-config-dist` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 20 scripts) |
| `repos/msgcollector` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 16 scripts) |
| `repos/onion-grater` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 2 scripts) |
| `repos/open-link-confirmation` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 6 scripts) |
| `repos/openqa-tests-qubesos` | no | `none` | `out-of-scope` | shell OUT: External openQA test runner script, not shipped in Qubes runtime/build TCB |
| `repos/panic_report` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/privleap` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 9 scripts) |
| `repos/qubes-alsa-lib` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.2.4) checked in vendored/packaged version sweep |
| `repos/qubes-alsa-sof-firmware` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=2.1.1) checked in vendored/packaged version sweep |
| `repos/qubes-alsa-utils` | no | `none` | `out-of-scope` | shell OUT: Single upstream packaging helper script (alsaunmute), not cross-qube |
| `repos/qubes-anaconda` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=41.35) checked in vendored/packaged version sweep |
| `repos/qubes-anaconda-addon` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.3.4) checked in vendored/packaged version sweep |
| `repos/qubes-ansible` | yes | `shell` | `dom0` | shell IN (dom0, 6 scripts) |
| `repos/qubes-ansible-collections` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=0.2.0) checked in vendored/packaged version sweep |
| `repos/qubes-antievilmaid` | yes | `shell` | `dom0` | shell IN (dom0, 7 scripts) |
| `repos/qubes-app-linux-gpg-sign` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 2 scripts) |
| `repos/qubes-app-linux-img-converter` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 3 scripts) |
| `repos/qubes-app-linux-input-proxy` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 5 scripts) |
| `repos/qubes-app-linux-pdf-converter` | yes | `shell,manifest` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 2 scripts); manifest IN (1 files) |
| `repos/qubes-app-linux-snapd-helper` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 1 scripts) |
| `repos/qubes-app-linux-split-gpg` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 3 scripts) |
| `repos/qubes-app-linux-split-gpg2` | yes | `shell,manifest` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 4 scripts); manifest IN (1 files) |
| `repos/qubes-app-linux-split-ssh` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 5 scripts) |
| `repos/qubes-app-linux-tor` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 2 scripts) |
| `repos/qubes-app-linux-usb-proxy` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 6 scripts) |
| `repos/qubes-app-shutdown-idle` | yes | `shell,manifest` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 3 scripts); manifest IN (1 files) |
| `repos/qubes-app-split-browser` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 10 scripts) |
| `repos/qubes-app-split-git` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 2 scripts) |
| `repos/qubes-app-thunderbird` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=2.0.8) checked in vendored/packaged version sweep |
| `repos/qubes-app-u2f` | yes | `shell,manifest` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 7 scripts); manifest IN (1 files) |
| `repos/qubes-app-yubikey` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 1 scripts) |
| `repos/qubes-artwork` | no | `none` | `out-of-scope` | shell OUT: Build-only wallpaper generator script (bin/mkkdewallpaper.sh), no runtime boundary |
| `repos/qubes-blivet` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=3.10.1) checked in vendored/packaged version sweep |
| `repos/qubes-builder` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 32 scripts) |
| `repos/qubes-builder-archlinux` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 10 scripts) |
| `repos/qubes-builder-debian` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 36 scripts) |
| `repos/qubes-builder-gentoo` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 9 scripts) |
| `repos/qubes-builder-github` | yes | `shell,manifest` | `build-update-template` | shell IN (build-update-template, 7 scripts); manifest IN (1 files) |
| `repos/qubes-builder-rpm` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 19 scripts) |
| `repos/qubes-builder-windows` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 2 scripts) |
| `repos/qubes-builderv2` | yes | `shell,manifest` | `build-update-template` | shell IN (build-update-template, 59 scripts); manifest IN (1 files) |
| `repos/qubes-builderv2-github` | yes | `shell,manifest` | `build-update-template` | shell IN (build-update-template, 6 scripts); manifest IN (1 files) |
| `repos/qubes-continuous-integration` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 17 scripts) |
| `repos/qubes-contrib-configs` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/qubes-core-admin` | yes | `shell,manifest` | `dom0` | shell IN (dom0, 15 scripts); manifest IN (2 files) |
| `repos/qubes-core-admin-addon-bridge-device` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.0.7) checked in vendored/packaged version sweep |
| `repos/qubes-core-admin-addon-kicksecure` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.3.2) checked in vendored/packaged version sweep |
| `repos/qubes-core-admin-addon-whonix` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.4.0) checked in vendored/packaged version sweep |
| `repos/qubes-core-admin-client` | yes | `shell,manifest` | `dom0` | shell IN (dom0, 6 scripts); manifest IN (1 files) |
| `repos/qubes-core-admin-linux` | yes | `shell,manifest` | `dom0` | shell IN (dom0, 27 scripts); manifest IN (1 files) |
| `repos/qubes-core-agent-linux` | yes | `shell,manifest` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 120 scripts); manifest IN (1 files) |
| `repos/qubes-core-agent-linux-addon-bridge-device` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 1 scripts) |
| `repos/qubes-core-agent-windows` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.2.2) checked in vendored/packaged version sweep |
| `repos/qubes-core-libvirt` | no | `none` | `out-of-scope` | shell OUT: Packaging-only apply-patches script, no runtime shell boundary |
| `repos/qubes-core-qrexec` | yes | `shell,manifest` | `dom0` | shell IN (dom0, 7 scripts); manifest IN (1 files) |
| `repos/qubes-core-qubesdb` | yes | `shell` | `dom0` | shell IN (dom0, 2 scripts) |
| `repos/qubes-core-vchan-socket` | yes | `manifest` | `manifest-only` | shell OUT: Test-runner script only (run-tests), no runtime shell boundary; manifest IN (1 files) |
| `repos/qubes-core-vchan-xen` | no | `none` | `out-of-scope` | shell OUT: Debian packaging helper (debian-quilt) only |
| `repos/qubes-desktop-linux-awesome` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.3) checked in vendored/packaged version sweep |
| `repos/qubes-desktop-linux-common` | yes | `shell,manifest` | `dom0` | shell IN (dom0, 5 scripts); manifest IN (1 files) |
| `repos/qubes-desktop-linux-i3` | no | `none` | `out-of-scope` | shell OUT: Debian packaging helper (debian-quilt) only |
| `repos/qubes-desktop-linux-i3-gaps` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.18.1) checked in vendored/packaged version sweep |
| `repos/qubes-desktop-linux-i3-settings-qubes` | yes | `shell,manifest` | `dom0` | shell IN (dom0, 2 scripts); manifest IN (1 files) |
| `repos/qubes-desktop-linux-kde` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=6.2.0) checked in vendored/packaged version sweep |
| `repos/qubes-desktop-linux-manager` | yes | `shell,manifest` | `dom0` | shell IN (dom0, 7 scripts); manifest IN (1 files) |
| `repos/qubes-desktop-linux-menu` | yes | `manifest` | `manifest-only` | shell OUT: CI/test scripts only (ci/codecov-wrapper, run-tests.sh); manifest IN (1 files) |
| `repos/qubes-desktop-linux-xfce4` | yes | `shell` | `dom0` | shell IN (dom0, 2 scripts) |
| `repos/qubes-desktop-linux-xfce4-xfwm4` | yes | `shell` | `dom0` | shell IN (dom0, 3 scripts) |
| `repos/qubes-disk-password-gui` | yes | `shell` | `dom0` | shell IN (dom0, 2 scripts) |
| `repos/qubes-dist-upgrade` | yes | `shell` | `dom0` | shell IN (dom0, 5 scripts) |
| `repos/qubes-dnf` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.5.2) checked in vendored/packaged version sweep |
| `repos/qubes-doc` | yes | `manifest` | `manifest-only` | manifest IN (2 files) |
| `repos/qubes-dracut` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=059) checked in vendored/packaged version sweep |
| `repos/qubes-dummy-backlight` | yes | `shell` | `dom0` | shell IN (dom0, 3 scripts) |
| `repos/qubes-dummy-psu` | yes | `shell` | `dom0` | shell IN (dom0, 1 scripts) |
| `repos/qubes-efitools` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.9.2) checked in vendored/packaged version sweep |
| `repos/qubes-flashrom` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.3.0) checked in vendored/packaged version sweep |
| `repos/qubes-fwupd` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=2.0.16) checked in vendored/packaged version sweep |
| `repos/qubes-g2g-report` | yes | `manifest` | `manifest-only` | manifest IN (1 files) |
| `repos/qubes-gentoo` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/qubes-gnome-software-plugin` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.0.0) checked in vendored/packaged version sweep |
| `repos/qubes-grub2` | yes | `shell` | `dom0` | shell IN (dom0, 3 scripts) |
| `repos/qubes-grub2-theme` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=5.14.4) checked in vendored/packaged version sweep |
| `repos/qubes-grubby-dummy` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=9.0.0) checked in vendored/packaged version sweep |
| `repos/qubes-gui-agent-linux` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 30 scripts) |
| `repos/qubes-gui-agent-wayland` | yes | `shell,rust,manifest` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 2 scripts); rust IN (5 .rs, 1 Cargo.lock); manifest IN (1 files) |
| `repos/qubes-gui-agent-windows` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.2.3) checked in vendored/packaged version sweep |
| `repos/qubes-gui-agent-xen-hvm-stubdom` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.4.0) checked in vendored/packaged version sweep |
| `repos/qubes-gui-common` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.4.0) checked in vendored/packaged version sweep |
| `repos/qubes-gui-daemon` | yes | `shell` | `dom0` | shell IN (dom0, 3 scripts) |
| `repos/qubes-gui-rust` | yes | `rust,manifest` | `rust-boundary` | rust IN (7 .rs, 1 Cargo.lock); manifest IN (1 files) |
| `repos/qubes-infrastructure` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 2 scripts) |
| `repos/qubes-infrastructure-mirrors` | yes | `manifest` | `manifest-only` | manifest IN (2 files) |
| `repos/qubes-initial-setup` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=0.3.101) checked in vendored/packaged version sweep |
| `repos/qubes-installer-qubes-os-windows-tools` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.3.0) checked in vendored/packaged version sweep |
| `repos/qubes-intel-microcode` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=20261110) checked in vendored/packaged version sweep |
| `repos/qubes-libcomps` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=0.1.15) checked in vendored/packaged version sweep |
| `repos/qubes-libdnf` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=0.55.2) checked in vendored/packaged version sweep |
| `repos/qubes-librepo` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.12.1) checked in vendored/packaged version sweep |
| `repos/qubes-libsolv` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=0.7.14) checked in vendored/packaged version sweep |
| `repos/qubes-libwnck3` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=43.0) checked in vendored/packaged version sweep |
| `repos/qubes-linux-firmware` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=20261124) checked in vendored/packaged version sweep |
| `repos/qubes-linux-gbulb` | no | `none` | `out-of-scope` | shell OUT: Debian packaging helper (debian-quilt) only |
| `repos/qubes-linux-kernel` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 6 scripts) |
| `repos/qubes-linux-pvgrub2` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=n/a) checked in vendored/packaged version sweep |
| `repos/qubes-linux-repo-archlinux` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 4 scripts) |
| `repos/qubes-linux-scrypt` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.3.3) checked in vendored/packaged version sweep |
| `repos/qubes-linux-template-builder` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 27 scripts) |
| `repos/qubes-linux-utils` | yes | `shell,manifest` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 21 scripts); manifest IN (1 files) |
| `repos/qubes-lorax` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=37.8) checked in vendored/packaged version sweep |
| `repos/qubes-lorax-templates` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.3.0) checked in vendored/packaged version sweep |
| `repos/qubes-lvm2` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=2.03.38) checked in vendored/packaged version sweep |
| `repos/qubes-manager` | yes | `shell,manifest` | `dom0` | shell IN (dom0, 6 scripts); manifest IN (1 files) |
| `repos/qubes-meta-packages` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.4.0) checked in vendored/packaged version sweep |
| `repos/qubes-mgmt-salt` | yes | `shell` | `dom0` | shell IN (dom0, 15 scripts) |
| `repos/qubes-mgmt-salt-base` | yes | `shell` | `dom0` | shell IN (dom0, 1 scripts) |
| `repos/qubes-mgmt-salt-base-config` | yes | `shell` | `dom0` | shell IN (dom0, 1 scripts) |
| `repos/qubes-mgmt-salt-base-overrides` | yes | `shell` | `dom0` | shell IN (dom0, 1 scripts) |
| `repos/qubes-mgmt-salt-base-topd` | yes | `shell` | `dom0` | shell IN (dom0, 1 scripts) |
| `repos/qubes-mgmt-salt-dom0-qvm` | yes | `shell` | `dom0` | shell IN (dom0, 2 scripts) |
| `repos/qubes-mgmt-salt-dom0-update` | yes | `shell` | `dom0` | shell IN (dom0, 4 scripts) |
| `repos/qubes-mgmt-salt-dom0-virtual-machines` | yes | `shell` | `dom0` | shell IN (dom0, 1 scripts) |
| `repos/qubes-mirage-firewall` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 3 scripts) |
| `repos/qubes-nautilus` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=43.3) checked in vendored/packaged version sweep |
| `repos/qubes-notification-proxy` | yes | `shell,rust,manifest` | `dom0` | shell IN (dom0, 2 scripts); rust IN (8 .rs, 1 Cargo.lock); manifest IN (1 files) |
| `repos/qubes-openssh` | no | `none` | `out-of-scope` | shell OUT: Upstream Fedora OpenSSH packaging scripts only, no Qubes boundary code |
| `repos/qubes-pecheck` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/qubes-plymouth` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=22.02.122) checked in vendored/packaged version sweep |
| `repos/qubes-polybar` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=3.4.2) checked in vendored/packaged version sweep |
| `repos/qubes-pykickstart` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=3.72) checked in vendored/packaged version sweep |
| `repos/qubes-pytest` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=9.1.1) checked in vendored/packaged version sweep |
| `repos/qubes-python-cffi` | no | `none` | `out-of-scope` | shell OUT: Debian packaging unit test scripts only |
| `repos/qubes-python-daemon` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=2.2.3) checked in vendored/packaged version sweep |
| `repos/qubes-python-fido2` | no | `none` | `out-of-scope` | shell OUT: Upstream signing-key packaging script only |
| `repos/qubes-python-hid` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/qubes-python-lockfile` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=0.11.0) checked in vendored/packaged version sweep |
| `repos/qubes-python-looseversion` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.3.0) checked in vendored/packaged version sweep |
| `repos/qubes-python-objgraph` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=3.6.2) checked in vendored/packaged version sweep |
| `repos/qubes-python-panflute` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=n/a) checked in vendored/packaged version sweep |
| `repos/qubes-python-pytest-asyncio` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.4.0) checked in vendored/packaged version sweep |
| `repos/qubes-python-qasync` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=0.27.1) checked in vendored/packaged version sweep |
| `repos/qubes-python-quamash` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=n/a) checked in vendored/packaged version sweep |
| `repos/qubes-python-u2flib-host` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=3.0.3) checked in vendored/packaged version sweep |
| `repos/qubes-python-xcffib` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=0.8.1) checked in vendored/packaged version sweep |
| `repos/qubes-qmenu` | yes | `shell` | `dom0` | shell IN (dom0, 3 scripts) |
| `repos/qubes-qubes-release` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.4) checked in vendored/packaged version sweep |
| `repos/qubes-qvm-screenshot-tool` | yes | `shell` | `dom0` | shell IN (dom0, 1 scripts) |
| `repos/qubes-release-configs` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/qubes-remote-desktop` | yes | `shell` | `dom0` | shell IN (dom0, 1 scripts) |
| `repos/qubes-remote-support` | yes | `shell` | `dom0` | shell IN (dom0, 4 scripts) |
| `repos/qubes-repo-templates` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 1 scripts) |
| `repos/qubes-rofi` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.7.3) checked in vendored/packaged version sweep |
| `repos/qubes-rpm` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=n/a) checked in vendored/packaged version sweep |
| `repos/qubes-rpm-oxide` | yes | `rust,manifest` | `rust-boundary` | rust IN (28 .rs, 1 Cargo.lock); manifest IN (1 files) |
| `repos/qubes-salt` | yes | `shell` | `dom0` | shell IN (dom0, 13 scripts) |
| `repos/qubes-sbsigntools` | no | `none` | `out-of-scope` | shell OUT: Tarball packaging script only (sbsigntools-mktarball.sh) |
| `repos/qubes-screenshot-helper` | yes | `shell` | `dom0` | shell IN (dom0, 1 scripts) |
| `repos/qubes-seabios` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.16.2) checked in vendored/packaged version sweep |
| `repos/qubes-secpack` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/qubes-system76-firmware` | yes | `rust,manifest` | `rust-boundary` | shell OUT: Dev rebuild.sh only (Rust code and Cargo.lock are IN scope); rust IN (18 .rs, 1 Cargo.lock); manifest IN (1 files) |
| `repos/qubes-template-configs` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/qubes-template-kicksecure` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 3 scripts) |
| `repos/qubes-template-whonix` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 4 scripts) |
| `repos/qubes-tpm-extra` | yes | `shell` | `dom0` | shell IN (dom0, 5 scripts) |
| `repos/qubes-tpm2-tools` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=5.2) checked in vendored/packaged version sweep |
| `repos/qubes-tpm2-tss` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=3.1.0) checked in vendored/packaged version sweep |
| `repos/qubes-trousers-changer` | yes | `shell` | `dom0` | shell IN (dom0, 4 scripts) |
| `repos/qubes-tunnel` | yes | `shell` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 5 scripts) |
| `repos/qubes-vhost-frontend` | yes | `rust,manifest` | `rust-boundary` | rust IN (12 .rs, 1 Cargo.lock); manifest IN (1 files) |
| `repos/qubes-video-companion` | yes | `shell,manifest` | `service-qube/qrexec` | shell IN (service-qube/qrexec, 10 scripts); manifest IN (2 files) |
| `repos/qubes-virtgpu-host` | yes | `rust,manifest` | `rust-boundary` | rust IN (6 .rs, 1 Cargo.lock); manifest IN (1 files) |
| `repos/qubes-vmm-xen` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.22.0) checked in vendored/packaged version sweep |
| `repos/qubes-vmm-xen-guest` | no | `none` | `out-of-scope` | shell OUT: Debian packaging version-transform helper only |
| `repos/qubes-vmm-xen-stubdom-legacy` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.13.0) checked in vendored/packaged version sweep |
| `repos/qubes-vmm-xen-stubdom-linux` | yes | `shell` | `stubdomain` | shell IN (stubdomain, 8 scripts) |
| `repos/qubes-vmm-xen-unified` | yes | `shell` | `dom0` | shell IN (dom0, 2 scripts) |
| `repos/qubes-vmm-xen-win-pvdrivers-xenbus` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/qubes-vmm-xen-win-pvdrivers-xeniface` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/qubes-vmm-xen-windows-pvdrivers` | yes | `manifest` | `manifest-only` | manifest IN (1 files) |
| `repos/qubes-whonix` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 15 scripts) |
| `repos/qubes-windows-tools-cross` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.1.70) checked in vendored/packaged version sweep |
| `repos/qubes-windows-utils` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.2.2) checked in vendored/packaged version sweep |
| `repos/qubes-xdotool` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=3.20210804.2) checked in vendored/packaged version sweep |
| `repos/qubes-xfce4-screensaver` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.18.4) checked in vendored/packaged version sweep |
| `repos/qubes-xfdesktop` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=4.18.1) checked in vendored/packaged version sweep |
| `repos/qubes-xorg-x11-drv-amdgpu` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=22.0.0) checked in vendored/packaged version sweep |
| `repos/qubes-xorg-x11-drv-intel` | no | `none` | `out-of-scope` | shell OUT: Git snapshot packaging script only |
| `repos/qubes-xorg-x11-drv-libinput` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.5.0) checked in vendored/packaged version sweep |
| `repos/qubes-xorg-x11-server` | no | `none` | `out-of-scope` | shell OUT: Upstream Xorg packaging/ABI helper scripts only |
| `repos/qubes-xscreensaver` | yes | `shell` | `dom0` | shell IN (dom0, 3 scripts) |
| `repos/qubes-zfs` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=2.4.5) checked in vendored/packaged version sweep |
| `repos/qubes-zfs-dkms` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=2.4.5) checked in vendored/packaged version sweep |
| `repos/qubes-zlib` | no | `none` | `out-of-scope` | no shell/Rust code; packaging/version repo (version=1.2.13) checked in vendored/packaged version sweep |
| `repos/qvm-create-windows-qube` | yes | `shell` | `dom0` | shell IN (dom0, 7 scripts) |
| `repos/rads` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 2 scripts) |
| `repos/ram-wipe` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 5 scripts) |
| `repos/repository-dist` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 6 scripts) |
| `repos/ro-mode-init` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 2 scripts) |
| `repos/rust-vmm` | yes | `rust` | `rust-boundary` | shell OUT: Dev/CI binding generation scripts only (Rust code is IN scope); rust IN (340 .rs, 0 Cargo.lock) |
| `repos/rust-vmm-xen` | yes | `rust` | `rust-boundary` | shell OUT: Dev/binding build script only (Rust code is IN scope); rust IN (52 .rs, 0 Cargo.lock) |
| `repos/sandbox-app-launcher` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/sdwdate` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 18 scripts) |
| `repos/sdwdate-gui` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 7 scripts) |
| `repos/securedrop-workstation-keyring` | yes | `shell` | `build-update-template` | shell IN (build-update-template, 1 scripts) |
| `repos/security-misc` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 58 scripts) |
| `repos/serial-console-enable` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 1 scripts) |
| `repos/setup-dist` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 9 scripts) |
| `repos/setup-wizard-dist` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 2 scripts) |
| `repos/swap-file-creator` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 2 scripts) |
| `repos/sysmaint-panel` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 5 scripts) |
| `repos/systemcheck` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 75 scripts) |
| `repos/tb-default-browser` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 5 scripts) |
| `repos/tb-starter` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 8 scripts) |
| `repos/tb-updater` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 15 scripts) |
| `repos/tests-hw-setup` | no | `none` | `out-of-scope` | shell OUT: External hardware testbed automation scripts, not shipped in Qubes |
| `repos/timesanitycheck` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 3 scripts) |
| `repos/tirdad` | no | `none` | `out-of-scope` | shell OUT: Build/CI helper scripts only (kernel module covered by C sweep) |
| `repos/tor-control-panel` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 2 scripts) |
| `repos/tor-ctrl` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 5 scripts) |
| `repos/usability-misc` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 34 scripts) |
| `repos/user-sysmaint-split` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 20 scripts) |
| `repos/uwt` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 26 scripts) |
| `repos/vhost` | yes | `rust` | `rust-boundary` | rust IN (31 .rs, 0 Cargo.lock) |
| `repos/vm-config-dist` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 11 scripts) |
| `repos/whonix-base-files` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 6 scripts) |
| `repos/whonix-firewall` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 14 scripts) |
| `repos/whonix-gw-network-conf` | no | `none` | `out-of-scope` | shell OUT: Debian build helper override only (make-helper-overrides.bsh) |
| `repos/whonix-welcome-page` | yes | `shell` | `whonix-kicksecure` | shell IN (whonix-kicksecure, 3 scripts) |
| `repos/whonix-ws-network-conf` | no | `none` | `out-of-scope` | no shell scripts, no Rust code, and no dependency lockfiles/requirements in this repo |
| `repos/xen` | yes | `shell,manifest` | `dom0` | shell IN (dom0, 118 scripts); manifest IN (1 files) |
| `forks/linux-next` | no | `none` | `out-of-scope` | explicitly skipped per task instructions |

</details>

## Model Record

| Step | Model |
|---|---|
| Scope inventory, tool setup on `aws`, static-analysis runs (`shellcheck`, `semgrep`, `cargo audit`, `cargo clippy`, `osv-scanner`, `pip-audit`, vendored checks) | `ai-gateway/gemini/gemini-4-neon:xhigh` |
| Source-code boundary triage, advisory/lead deduplication, `triage.tsv`, defensive `leads/*.md`, and `SUMMARY.md` | `ai-gateway/gemini/gemini-4-neon:xhigh` |
| Fix code / submitted prose written | None (defensive analysis and internal lane leads only; zero refusal fallbacks) |

## Deliverables

- `SUMMARY.md`: this report
- `triage.tsv`: 808 boundary-hit triage decisions (`tool`, `file:line`, `rule`, `decision`, `reason`)
- `leads/`: 9 defensive audit leads ranked above
- `raw/`: raw tool outputs (`shellcheck/`, `semgrep-bash/`, `semgrep-rust/`, `cargo-audit/`, `cargo-clippy/`, `osv-scanner/`, `pip-audit/`, `custom-shell-audit/`, `repo-scope.tsv`, `repo-inventory-full.json`, `packaged-versions.json`, `tool-versions.json`, `known-findings-index.json`, `triage-stats.json`, `raw-totals.json`)
- `STATUS`: one-line completion status (`done`)
