# EXP-U1b: Audited Surfaces That Held Up Cleanly

Installed package versions verified read-only on Qubes OS 4.3.2 `dom0` (`boot_id` `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, 12 Dec 2026):
- `qubes-rpm-oxide-0.2.9-1.fc41.x86_64` (`7d453a288966`)
- `rpm-4.20.1-1.fc41.x86_64` / `rpm-libs-4.20.1-1.fc41.x86_64` (`c8dc5ea575a2`)
- `rpm-sequoia-1.7.0-5.fc41.x86_64` (`0667e04ae7fb`)
- `qubes-core-dom0-linux-4.3.26-1.fc41.x86_64` (`261db2ec539d`)
- `qubes-core-admin-client-4.3.36-1.fc41.noarch` (`57a4b6c6baff`)
- `qubes-core-dom0-4.3.53-1.fc41.noarch`
- `qubes-desktop-linux-common-4.3.1-1.fc41.noarch`
- `qubes-mgmt-salt-dom0-update-4.3.5-1.fc41.noarch` (`0d17a8385d43`)
- `drpm-0.5.2-6.fc41.x86_64`

---

## 1. `librpm` 4.20.1 Pre-Signature Parsing (`lib/rpmlead.c`, `lib/header.c`, `lib/rpmchecksig.c`, `lib/package.c`, `lib/rpmvs.c`)

Audited by line-by-line source review AND compiled with `-DENABLE_ASAN=ON -DENABLE_UBSAN=ON -DWITH_SEQUOIA=ON` in a Fedora 41 container (`work/test_rpm_presig_asan.c`, `work/asan-presig-harness.log`, 40,000 in-process iterations across Qubes-signed, Fedora-signed, and test RPMs plus explicit boundary headers: 0 ASAN errors, 0 UBSAN errors).

- `rpmLeadRead()` (`lib/rpmlead.c:96-130`): reads a fixed 96-byte stack struct and checks the 4-byte lead magic (`ed ab ee db`). No heap allocation or trust in lead fields.
- `hdrblobRead()` and `hdrblobVerifyLengths()` (`lib/header.c:1961-2043`):
  - Signature header (`RPMTAG_HEADERSIGNATURES`): caps `il <= 32` and `dl <= 64 MiB` (`header.c:1965-1968`) before `xmalloc(uc)` (`2010`), preventing integer overflow in `nb = il * 16 + dl` and unbounded allocation.
  - Main header (`RPMTAG_HEADERIMMUTABLE`): caps `il <= 0xFFFF` (65,535 tags) and `dl <= 0x0FFFFFFF` (256 MiB - 1) (`header.c:133, 165, 1963-1964`), and `rpmpkgRead()` passes `exact_size = 1` (`lib/rpmchecksig.c:169`), requiring `blob->il == blob->ril && blob->dl == blob->rdl` (`header.c:1932`) so unsigned dribble entries outside the signed immutable region are rejected.
- Unsigned promotion in `hdrblobVerifyRegion()` (`lib/header.c:1893`) and `hdrblobVerifyInfo()` (`lib/header.c:351`) — checked analytically and under ASAN/UBSAN:
  - At `header.c:1893`, `hdrchkRange(blob->dl, einfo.offset + REGION_TAG_COUNT)` adds signed `int32_t einfo.offset` to `size_t REGION_TAG_COUNT` (`16UL`). For `einfo.offset` in `[-16, -1]`, 64-bit unsigned addition wraps to `0..15`, passing `hdrchkRange`. At `1902`, `regionEnd = blob->dataStart + einfo.offset` points 1..16 bytes before `dataStart`, which lies inside `blob->pe[blob->il - 1]` of the same `blob->ei` allocation (`8 + il * 16 + dl >= 24` bytes). Only `einfo.offset == -16` with `il == 1` can match `trailer.tag == regionTag` (`62`), yielding `blob->ril = 1, blob->rdl = 0`; `hdrblobImport()` (`1029-1031`) then requires `blob->dl == 16`, so `blob->ei` is 40 bytes and every subsequent `copyTdEntry()` / `doExport()` `memcpy` stays in bounds (verified under ASAN/UBSAN in `test_header_edge_cases()`).
  - At `header.c:1909`, `einfo.offset = -einfo.offset` on `INT32_MIN` and `rpmvs.c:218` `signid[4] << 24` execute under RPM's default `-fno-strict-overflow` compiler flag (`CMakeLists.txt:418`), making two's-complement wraparound well-defined. For any positive on-disk `trailer.offset` or `INT32_MIN`, `(uint32_t)((size_t)einfo.offset / 16UL)` produces `0xF8000000..0xFFFFFFFF > blob->il`, which `hdrchkRange(blob->il, blob->ril)` at `1924` deterministically rejects.
- `hdrblobVerifyInfo()` and `dataLength()` (`lib/header.c:303-364, 450-535`): enforces monotonically non-overlapping offsets (`end > info.offset`), alignment, array count `<= 0x000FFFFF` for non-`BIN` types (`157-158`), and bounded `memchr` (`strtaglen` with `end = ds + blob->dl`) for `STRING`, `STRING_ARRAY`, and `I18NSTRING`.
- `rpmvsVerify()` (`lib/rpmvs.c:414-480`): with `--define=_pkgverify_level all --define=_pkgverify_flags 0x0`, requires cryptographic signature verification over `RPMSIG_HEADER`, promotes `RPMTAG_PAYLOADDIGEST` inside the verified main header to `RPMSIG_SIGNATURE_TYPE` (`428-431`), hashes the entire payload to EOF (`lib/rpmchecksig.c:180-191`), and rejects partially signed or tampered packages.
- `drpm` (`0.5.2-6.fc41`): installed in `dom0` as a library dependency, but `20-qubes-dom0.conf` + `qubes-cached.repo` only use local `file:///var/lib/qubes/updates` after `qubes-receive-updates` rejects non-`.rpm` filenames and runs `rpmcanon` (which rejects delta RPMs at `read_lead()` / `load_immutable()`), and `vmupdate`'s `disable_deltarpm.py` sets `deltarpm=False` in RedHat VMs. `drpm` never parses untrusted UpdateVM bytes in `dom0`.

---

## 2. `rpm-sequoia` 1.7.0 (`librpm_sequoia.so`) & `qubes-rpm-oxide` 0.2.9 (`rpmcanon`)

Audited by line-by-line reading of all files in both repositories plus running `cargo test --workspace --all-features` (59 tests) and `rpmcanon --allow-old-pkgs` preloaded with ASAN/UBSAN `librpm` (`work/rpm-oxide-with-asan-librpm.log`). Existing findings `QRO-01..05` (advisory 35), `P5-09` (advisory 50), and `S5B` were not duplicated.

- `rpm-sequoia` decompression disabled (`Cargo.toml:43-45`): `sequoia-openpgp = { version = "1.21.1", default-features = false }` explicitly compiles out compression support, eliminating OpenPGP `CompressedData` zip-bomb attack surface.
- `rpm-sequoia` FFI panic & slice guards (`src/ffi.rs:195-242`, `src/lib.rs:1375-1508`): every `extern "C"` symbol is wrapped in `std::panic::catch_unwind` -> `libc::abort()` (no UB unwind across C FFI). `pgp_prt_params()` with `PGPTAG_SIGNATURE` (`2`) requires a single bare `Packet::Signature` and rejects trailing packets (`1404-1409`).
- `qubes-rpm-oxide` (`openpgp-parser`, `rpm-parser`, `rpm-writer`):
  - `openpgp-parser` (`#![forbid(unsafe_code)]`) validates packet framing, version (`3` or `4`), binary signature type (`0`), allowed public-key and hash algorithms, subpacket structure, and exact MPI bit lengths before passing signature bytes to `qubes_rpm_pgpPrtParams` (`rpm-crypto/src/signatures.rs:17-35`). Because `hashed_subpackets` is `u16` (`<= 65535`), unhashed subpackets are `<= 12` bytes, and at most 2 MPIs of `u16` bits are allowed, no signature packet larger than ~82 KiB can reach `librpm` through `rpmcanon`.
  - `verify_package()` (`rpm-parser/src/verify/mod.rs:82-186`): verifies the OpenPGP signature over raw `main_header_bytes` (`113`) before parsing `main_header` with `load_immutable()` (`135`), extracts `RPMTAG_PAYLOADDIGEST` (`5092`/`5093`) from the signed main header (never allowing weak payload hashes, `immutable.rs:138`), and hashes the entire payload stream to EOF (`179-185`).
  - `emit_header()` (`rpm-writer/src/lib.rs:218-267`) and `rpmcanon.rs` (`125, 203`): synthesizes a brand-new 96-byte lead and signature header from scratch (stripping any unknown tags or padding from the untrusted input's lead and signature header) into an unlinked Linux `O_TMPFILE` and links it to the destination path only after both header signature and payload digest verification succeed.
  - `--allow-old-pkgs` in `qubes-receive-updates:105`: when `RPMTAG_PAYLOADDIGEST` is absent, `verify_package()` (`verify/mod.rs:147-159`) requires *both* a valid `header_signature` AND a valid `header_payload_signature` (`RPMSIGTAG_PGP`/`GPG` covering `main_header + payload`) plus `RPMSIGTAG_MD5`, so an attacker still cannot modify payload bytes without a trusted signing key.

---

## 3. `qubesd` Volume Import & Appmenus Post-Processing Sinks in `dom0`

- `admin.vm.volume.ImportWithSize` (`/etc/qubes-rpc/admin.vm.volume.ImportWithSize:70-91`, `qubes/api/internal.py:180-225`):
  - `qubesd` validates `requested_size` via `validate_size()` and checks `self.dest.is_halted()` (`internal.py:208-213`).
  - `dd bs=128K of="$path" count="$size" iflag=count_bytes,fullblock conv=sparse,notrunc,nocreat,fdatasync` writes at most `$size` bytes, verifies `bytes_copied == size` ("not enough data"), and reads 1 extra byte from stdin to reject trailing bytes ("too much data") before calling `internal.vm.volume.ImportEnd` (`ok` vs `fail`, which discards the temporary import volume on failure).
- `qvm-appmenus` whitelist handling (`qubesappmenus/__init__.py:357-383`):
  - `import_appmenus()` writes `default-menu-items`, `menu-items`, and `netvm-menu-items` features; `appmenus_create()` filters `self.get_available_filenames(vm)` by `os.path.basename(x) in whitelist` (`361`), so whitelist entries with `../` cannot select files outside the VM's own `apps.templates` directory (the separate `appicons_create` `/` issue is already tracked in advisory `21-LOW` / `qubes-desktop-linux-common#84`).
- `qvm_template_postprocess.py:364-405` (`import_template_config`):
  - Only allow-listed boolean features (`no-monitor-layout`, `pci-e820-host`, `linux-stubdom`, `gui`, `selinux`, `gui-emulated`, `qrexec`) with value `'1'`, `net.fake-{ip,gateway,netmask}`, `virt-mode` (`pvh`/`hvm`, or `pv` only when `--allow-pv` is explicitly passed on the CLI), and `kernel=''` are applied. Privileged properties (`autostart`, `provides_network`, `template_for_dispvms`, `management_dispvm`, PCI device assignments, tags) cannot be set via `template.conf`.

---

## 4. `qubes.repos.*`, UpdateVM Scripts, Updates Proxy, and `qubes-mgmt-salt-dom0-update`

- `qubes.repos.{List,Enable,Disable}` (`qubes-core-admin-linux/qubes-rpc/qubes.repos.*`, `/etc/qubes/policy.d/90-default-linux.policy:5-7`):
  - Denied by default qrexec policy to all non-`dom0` VMs (only invoked locally by `dom0`'s `qubes-global-config` `RepoHandler` or an explicitly configured GuiVM).
  - `Enable` and `Disable` look up `reponame = sys.argv[1]` via exact dictionary indexing `repo = base.repos[reponame]` across `/etc/yum.repos.d` and `/etc/qubes/repo-templates` (qrexec additionally restricts `+arg` characters to `[A-Za-z0-9._+-]`) and write only `{'enabled': '1'}` or `{'enabled': '0'}`. No arbitrary config keys, file paths, or options can be injected.
- `qubes-dom0-update` (`dom0-updates/qubes-dom0-update`) & UpdateVM `qubes-download-dom0-updates*.sh` (`qubes-core-agent-linux/package-managers/`):
  - `dom0` holds an exclusive `flock` on `/var/run/qubes/qubes-dom0-update.lock` (`188-193`).
  - `dom0` copies only public rpmdb metadata, `/etc/yum.repos.d`, `/etc/dnf/dnf.conf`, and public GPG keys to `$UPDATEVM:/var/lib/qubes/dom0-updates` (`307`), single-quote escapes all forwarded CLI arguments (`318`), filters terminal escape sequences with `qvm-run --filter-escape-chars` (`320`), and runs `dnf` in `dom0` strictly against `/etc/yum.real.repos.d/qubes-cached.repo` (`gpgcheck=1`, `20-qubes-dom0.conf`) after `qubes-receive-updates` completes.
- `qvm-template-repo-query` (`qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query`):
  - Runs as unprivileged user inside UpdateVM, parses options before `---` against an explicit `--enablerepo=*|--disablerepo=*|--repoid=*|--releasever=*|--refresh` allow-list (`11-18`), extracts GPG keys into a private `mktemp -d` directory cleaned up on `EXIT`, and passes `--setopt=reposdir=${repodir}`.
- Updates proxy (`network/tinyproxy-updates.conf`, `vm-init.d/qubes-updates-proxy-forwarder`, `50-config-updates.policy`):
  - `50-config-updates.policy` enforces `@tag:whonix-updatevm -> sys-whonix` and denies fallback to non-Whonix proxies (`qubes.UpdatesProxy * @tag:whonix-updatevm @anyvm deny`).
  - `tinyproxy-updates.conf` restricts `ConnectPort` to `443` and `873`, replaces `StatFile` with `tinyproxy-neutral.html` (no version/stats leak), disables `Via` headers, and applies `/etc/tinyproxy/updates-blacklist`.
- `qubes-mgmt-salt-dom0-update` 4.3.5 (`_modules/qubes_dom0_update.py`, `update/*.sls`):
  - `_call_yum()` (`203-226`) executes `qubes-dom0-update` or `dnf5` with `"python_shell": False` (argv list, no shell interpolation), truncates output to 3,000 bytes, and replaces non-printable characters (`_sanitize_output`, `186-200`). `_yum_pkginfo()` (`228-280`) validates every parsed `name`, `version`, and `repoid` with `re.fullmatch` before constructing `pkginfo`.
