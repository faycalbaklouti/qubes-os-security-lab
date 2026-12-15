# EXP-U13 Audited Clean Surfaces & Refuted Hypotheses

Shipped Qubes OS 4.3.2 package versions verified read-only on `aws4-lab-dom0` (`boot_id` `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`):
- `dom0`: `qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch`, `qubes-img-converter-dom0-1.2.19-1.fc41.noarch`
- `sys-net` (`fedora-44-xfce`): `qubes-img-converter-1.2.19-1.fc44.noarch`, `python3-qubesimgconverter-4.3.19-1.fc44.x86_64`, `qubes-core-agent-4.3.48-1.fc44.x86_64`
- `sys-whonix` (`whonix-gateway-18`): `qubes-whonix 1:25.0-1`, `whonix-firewall 3:18.9-1`

Repository mapping notes:
- `QubesOS/qubes-builder-v2` (HTTP 404) -> canonical repo `QubesOS/qubes-builderv2` (`12fc331b832e7384ceeba902a2af6978464857cc`).
- `QubesOS/qubes-app-linux-split-dm-crypt` (HTTP 404 on `QubesOS` and `QubesOS-contrib`) -> canonical repo `rustybird/qubes-split-dm-crypt` (`cd18d4232742de016c8f4bd89a6171192b247479`).

---

## 1. `QubesOS/qubes-core-admin-addon-whonix` (`cc2b3689c8e0b1f7776dd377043887e4b9302dff`, shipped `4.3.7-1.fc41`)

All files audited (`qubeswhonix/__init__.py` lines 1-162, `setup.py`, `rpm_spec/qubes-core-admin-addon-whonix.spec.in`): **0 new vulnerabilities** (after excluding pre-existing tracker items Advisory 03/15 `qubes-core-admin-addon-whonix.patch` and PR `#32` / `#11308` `anon-timezone`).

- **Refuted hypothesis — `on_features_request` (`qubeswhonix/__init__.py:121-150`) untrusted VM requesting `whonix-gw` / `whonix-ws`:**
  - Verified read-only on `sys-whonix` (`/etc/qubes/post-install.d/30-whonix-gw.sh` and `30-whonix-ws.sh`) that Whonix templates intentionally advertise `qvm-features-request whonix-gw=1` / `whonix-ws=1` during post-install, and `qubeswhonix/__init__.py:126-135` immediately enforces `if vm.klass != 'TemplateVM': return`, preventing any AppVM, StandaloneVM, or DisposableVM (`sys-net`, `sys-usb`, `work`) from activating `whonix-gw` or `whonix-ws` on itself.
  - Also verified `qubes/features.py:193-200` (`check_with_template(..., active_template=True)`) on `dom0`: switching a running VM's template at runtime reads features from the active pre-switch template until shutdown, preventing mid-run `whonix-ws` feature confusion.
- **Tag/feature/DispVM hooks (`qubeswhonix/__init__.py:42-119, 152-162`):**
  - `on_domain_add` / `on_property_set_template` apply `anon-vm`, `anon-gateway`, `sdwdate-gui-client`, default `netvm` (`sys-whonix`), and `default_dispvm` (`whonix-ws-*-dvm`) strictly from `dom0`-controlled template features (`check_with_template('whonix-ws', False)` / `'whonix-gw'`), with no untrusted QubesDB or guest-controlled string interpolation into commands or XML.

---

## 2. `QubesOS/qubes-app-linux-snapd-helper` (`98932848c9be0715fe88155e8173bea1fadf5484`)

All 12 files in the repository audited: **0 new vulnerabilities** (after excluding pre-existing `S6-11` patch on `qubes-snapd-mount` filename validation).

- **Trust boundary check:** All units and scripts (`30_snapd.preset`, `qubes-snapd-AppVM.service`, `qubes-snapd-TemplateVM.service`, `qubes-snapd-setup-AppVM`, `qubes-snapd-refresh`, `qubes-snapd-unmount`, `qubes-snapd-var-setup`, `qubes-snapd.sh`, `25-snapd.conf`) run entirely inside a single VM (`AppVM` or `TemplateVM`) with zero qrexec services, zero dom0 components, and zero cross-VM inputs.
- **`25-snapd.conf` (`bind-dirs.d`) and `qubes-snapd-var-setup`:** Mounts `/rw/bind-dirs/var/lib/snapd` and `/rw/snap` at boot before unprivileged user login; intra-VM root/user share the standard Qubes passwordless-root VM trust domain.
- **`qubes-snapd-unmount` (lines 1-9):** Iterates `/proc/mounts` filtering `$2 ~ "^/var/lib/snapd/snaps/"` or `"^/snap/"` and passes each mountpoint cleanly as a single argument (`umount "$d"`) without `eval` or shell word-splitting on untrusted cross-VM data.

---

## 3. `QubesOS/qubes-app-linux-img-converter` (`a2a93245a43cbee90ba76a6fe933cb1c7beb18ca`) & `qubes-linux-utils/imgconverter` (`3272160ced6a`)

Audited clean surfaces (outside `EXP-U13-02` and pre-existing `S6-17` / Advisory 33):
- **`qubes.GetImageRGBA` (`qubes.GetImageRGBA:1-58`) & `qubesimgconverter/__init__.py:40-265`:**
  - Inside the DisposableVM, `gm identify` and `gm convert` parse the untrusted image entirely inside the throwaway `@dispvm`.
  - On the client side (`Image.load_from_stream`, `qubesimgconverter/__init__.py:141-190`), `MAX_IMAGE_EDGE = 32768` bounds `width` and `height` (`1 <= width <= MAX_IMAGE_EDGE`, `1 <= height <= MAX_IMAGE_EDGE`) using arbitrary-precision Python `int` before reading `width * height * 4` raw RGBA bytes (`<= 4 GiB`, matching exact byte count `len(data) != rgba_len` -> `ValueError`), and passes only raw `rgba:-` pixels with explicit `-depth 8 -size WxH` into the client's `gm convert`, eliminating parser exploits in the client VM.
- **`qvm-get-image` & `qvm-get-tinted-image` (`dom0` wrappers) argument & tint safety:**
  - `qubesimgconverter.parse_color()` validates `color` against strict `#RRGGBB` / named hex syntax before invoking `Image.tint()`, and `get_through_vm()` passes `['--']` / explicit argv arrays (`subprocess.Popen(..., shell=False)`) without shell injection.

---

## 4. `rustybird/qubes-split-dm-crypt` (`cd18d4232742de016c8f4bd89a6171192b247479`)

Audited clean surfaces in `vm/` and `dom0/` (outside `EXP-U13-03`):
- **Device content non-parsing (`vm/usr/lib/udev/rules.d/00-blockdev-parsing-disabled.rules`, `vm/etc/qubes-rpc/split-dm-crypt.CheckDeviceUnparsed`, `dom0/bin/qvm-block-split:99`):**
  - Sets `/sys/module/block/parameters/no_part_scan` to `Y` BEFORE `qvm-block attach --option frontend-dev=xvds`, suppresses blkid/udisks probing via `00-blockdev-parsing-disabled.rules`, and verifies `! grep -E '^E:ID_FS_(TYPE|USAGE)=' </run/udev/data/b"$mm"` after `udevadm settle`.
- **Strict dm-crypt table allow-list (`vm/etc/qubes-rpc/split-dm-crypt.Map:11-26`):**
  - Compromised `HEADER_DISP` (attacked via a malicious LUKS2 header) can only return `head -c 200 | grep -m 1 -Ex "(aes-xts-plain64 [0-9a-f]{64}{1,2}|xchacha(12|20),aes-adiantum-plain64 [0-9a-f]{64}) ${DATA_OFFSET_512B[$1]}( sector_size:4096)?"`, blocking arbitrary `dmsetup` targets, kernel module autoloading, or offset manipulation.
- **Header & keyfile bounded reads (`ReceiveHeader`, `ReceiveKeyfile`, `ReplaceHeader`):**
  - `ReceiveHeader` caps reads with `head -c "${MAX_HEADER_BYTES[$1]}"` (`16 MiB` for LUKS2, `2068480` bytes for LUKS1) into `/run/split-dm-crypt` tmpfs and enforces exact byte size before `truncate -s +10M`.
  - `ReplaceHeader` asserts `[[ ${MAX_HEADER_BYTES[$1]} -le $(( ${DATA_OFFSET_512B[$1]} * 512 )) ]]` before writing back with `conv=notrunc,nocreat,fdatasync`, preventing ciphertext overwrite beyond the LUKS data offset.
  - `dom0/bin/qvm-block-split:158-159` streams VM keyfiles safely via NUL-delimited `printf '%s\0' "$KEYFILE_PATH" | in_out "$KEYFILE_VM" "cd ~user && xargs -0 cat --"`.

---

## 5. `QubesOS/qubes-builderv2` (`12fc331b832e7384ceeba902a2af6978464857cc`)

Audited clean surfaces & experimentally refuted hypotheses (outside `EXP-U13-01`, `04`, `05` and pre-existing Advisory 53, Advisory 61, PR `#272`, PR `#273`):
- **Refuted hypothesis — `installer/scripts/iso-packages-anaconda` & `iso-packages-lorax` missing RPM GPG verification on `--downloadonly`:**
  - Tested live inside `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (`dnf-3` 4.23.0): built an unsigned RPM in a local `createrepo_c` repository with `gpgcheck=1` and ran `dnf-3 --downloadonly --destdir=... install unsigned-pkg`. Verified `dnf-3` performs full RPM GPG signature checks BEFORE finishing `--downloadonly` and exits `1` with `Error: GPG check FAILED`.
- **Refuted hypothesis — `chroot_archlinux/conf/pacman.conf.j2` `[qubes-r4.3-current*]` sections omitting explicit `SigLevel`:**
  - Tested live inside `docker.io/library/archlinux:latest` (`pacman` 7.1.0): configured `[options]` without a global `SigLevel` line and a custom `[qubes-test]` repo without `SigLevel`, matching `pacman.conf.j2` lines 38 and 95-99. Verified `pacman-conf --repo=qubes-test SigLevel` outputs `PackageRequired`, `PackageTrustedOnly`, `DatabaseOptional`, `DatabaseTrustedOnly` (compiled-in `libalpm` defaults require valid keyring signatures on all packages).
- **Qrexec VM command encoding & log sanitization (`qubesbuilder/executors/qubes.py:39-47`, `qubesbuilder/common.py:72-95`):**
  - `encode_for_vmexec()` percent-encodes all characters outside `[A-Za-z0-9._-]` (using `~` instead of `%` for qrexec argument compatibility), preventing shell/argument injection in `qubesbuilder.VmExec+...` and `qubesbuilder.FileCopyOut+...`.
  - `sanitize_line()` replaces bytes outside printable ASCII `[0x20..0x7e]` with `.`, blocking terminal escape injection in build logs from compromised DispVMs/containers.
- **Distfiles & git submodule verification (`qubesbuilder/plugins/fetch/__init__.py:293-430`, `verify-git-obj`, `qubesbuilder/self_upgrade.py`):**
  - `download_file()` verifies `sha256` / `sha512` hashes (from GPG-verified `.qubesbuilder` metadata) before moving distfiles into `distfiles_dir`.
  - `self_upgrade.py` disables git hooks (`core.hooksPath=/dev/null`), disables credential prompts (`GIT_TERMINAL_PROMPT=0`), requires a clean worktree, and verifies tag/commit GPG signatures against an isolated temporary keyring before fast-forwarding.
