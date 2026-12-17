# LHF-SWEEP-C-20261217 Summary: C/C++ Static-Analysis Sweep and Boundary Triage

Mechanical static analysis and packaging-patch review across all 294 audited repositories on `aws` (plus `forks/linux-next`, skipped) found no remaining high-severity low-hanging fruit in the default Qubes OS 4.3 Linux C boundary components (`qrexec`, `QubesDB`, `libvchan`, `qubes-gui-daemon`, `qubes-linux-utils`, `input-proxy`, `split-gpg`, Linux stubdomain). The sweep surfaced 7 new leads in opt-in, legacy, Windows, and library C code, led by a guest-to-stubdomain out-of-bounds stack read and 4-byte stack leak in the newly cloned `qubes-vmm-xen-stubdom-legacy` DHCP server, and independently re-detected 36 already-known defects across tracker advisories and open issues.

## Environment and provenance

- Host: `ip-10-77-1-179` (`boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, 32 vCPUs, 123 GiB RAM)
- Completed: `2026-12-17T01:09:52Z`
- Skills loaded: `clear-human-communication, qubes-description-quality 2026-12-17T00:44Z`
- Scope manifest: `scope.tsv` (295 rows covering every repository in `/srv/qubes-lab/repos`, `/srv/qubes-lab/community-repos`, and `/srv/qubes-lab/forks/linux-next`)
- Triage table: `triage.tsv` (456 triaged boundary and patch-review entries)
- Leads directory: `leads/` (7 files)
- Raw outputs: `raw/semgrep/`, `raw/semgrep-rc/`, `raw/flawfinder/`, `raw/cppcheck/`, `raw/gcc-fanalyzer/`, `raw/patches/`, `raw/scan-counts.json`

## Model record

- Scope inventory, tool installation, static-analysis execution, `gcc -fanalyzer` builds, packaging patch review, hit triage, lead drafting, and summary writing: `ai-gateway/gemini/gemini-4-neon` (`xhigh`), with no refusal fallbacks.
- No submitted patches, PRs, issues, mails, or user-facing tracker docs were written in this lane (internal analysis and leads only).

## Tools and versions

All non-system tools were installed under `/srv/qubes-lab/tools/` without modifying system Python or system packages.

| Tool | Location | Version | Invocation / Notes | Raw hit count |
|---|---|---|---|---:|
| `semgrep` (`p/c` + `p/security-audit`) | `/srv/qubes-lab/tools/c-venv/bin/semgrep` | `1.189.0` | Cached `p-c.yaml` + `p-security-audit.yaml`, `--include *.c/*.h/*.cc/*.cpp/*.hpp` | 76 |
| `semgrep` (`r/c` C-only supplement) | `/srv/qubes-lab/tools/c-venv/bin/semgrep` | `1.189.0` | Cached C/C++ rules from `r/c` (`r-c-only.yaml`), 154 extra hits beyond `p/c+p/security-audit` | 230 (154 extra) |
| `flawfinder` | `/srv/qubes-lab/tools/c-venv/bin/flawfinder` | `2.0.20` | `--csv --dataonly --columns --context` (6 L5, 131 L4, 119 L3, 710 L2, 459 L1) | 1425 |
| `cppcheck` (default pass) | `/srv/qubes-lab/tools/cppcheck-bin` | `Cppcheck 2.13.0` | `--enable=warning,portability --library=posix --library=gnu` | 217 |
| `cppcheck` (Windows WDK-defined pass) | `/srv/qubes-lab/tools/cppcheck-bin` | `Cppcheck 2.13.0` | Re-run on 7 Windows C repos with MSVC/WDK macro defines and `--library=windows` | 36 non-syntax |
| `gcc` (`-Wall -Wextra -fanalyzer`) | `/usr/bin/gcc` | `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0` | `-O1 -c -Wall -Wextra -fanalyzer` using header-only sysroot `/srv/qubes-lab/tools/c-sysroot` | 171 (70 `-Wanalyzer-*`) |
| Patch C-hunk scan + manual read | `raw/patches/patch-scan.tsv` | n/a | Read Qubes-authored C patches and hunk context across 29 patch-bearing repos | 435 pattern hits; 9 triaged review items |

## Repository scope summary

Of 295 total repositories (261 in `/srv/qubes-lab/repos`, 34 in `/srv/qubes-lab/community-repos`, plus `/srv/qubes-lab/forks/linux-next`):

- `IN-C` (direct C/C++ scan): 34 repositories
- `IN-C+PATCHES` (direct C/C++ scan + C patch review): 3 repositories (`qubes-vmm-xen-stubdom-linux`, `qubes-vmm-xen-stubdom-legacy`, `qubes-windows-tools-cross`)
- `IN-PATCHES` (C packaging patches reviewed): 26 repositories
- `OUT` (out of scope): 232 repositories (226 repos with zero C/C++ files and zero C patches, 5 non-boundary C-containing repos listed below, and `forks/linux-next` skipped per brief)

Notes on scoped subtrees:
- `qubes-gui-agent-linux`: scanned all 29 Qubes C/H files across `gui-agent/`, `include/`, `pipewire/`, `pulse/module-vchan-sink.c`, `xf86-input-mfndev/`, `xf86-qubes-common/`, and `xf86-video-dummy/`; excluded the 3,453 vendored upstream PulseAudio header snapshots under `pulse/pulsecore-*`.
- `xen` (`QubesOS/xen`, `dev-qubes` branch): scanned the Qubes-modified C/H files plus `tools/xenstore`, `tools/console`, `tools/libs/vchan`, and `tools/helpers`, complementing the full patch-file review of `qubes-vmm-xen`.
- `qubes-app-u2f` contains only Python (no C files); its legacy C HID backing library `qubes-python-hid` (`hidapi/linux/hid.c`, `hidapi/libusb/hid.c`) was scanned in scope.
- `qubes-vmm-xen-win-pvdrivers-xenbus` (`d45a3f96`, 2015) and `qubes-vmm-xen-win-pvdrivers-xeniface` (`43032f16`, 2016) are archived forks superseded by `qubes-vmm-xen-windows-pvdrivers` (`b3a10ee8`, v4.2.1, Dec 2026).

### Out-of-scope C-containing repositories (plus skipped `linux-next`)

| Repository | C/H files | C patches | Reason out of scope |
|---|---:|---:|---|
| `repos/debug-misc` | 1 | 0 | Only 5-line segfault.c intentional crash test binary; no boundary parsing |
| `repos/grub-upstream` | 1521 | 33 | Upstream GNU GRUB mirror with no Qubes patches (Qubes deltas live in qubes-grub2 and qubes-linux-pvgrub2) |
| `forks/linux-next` | 0 | 0 | Explicitly excluded by lane brief |
| `repos/rust-vmm` | 6 | 0 | Only 6 doc ELF test fixture generator .cpp files; not shipped C/C++ runtime code |
| `repos/rust-vmm-xen` | 3 | 0 | Only 3 tiny C header wrappers (31 lines) for Rust bindgen FFI; no C implementation |
| `repos/tests-hw-setup` | 0 | 1 | External hardware test-rig ustreamer patch; never runs on Qubes OS |

Full per-repository scope decisions for all 295 repositories are recorded in `scope.tsv`.

## Per-repository scan counts (37 direct C/C++ repos)

`gcc -fanalyzer` column shows `compiled/attempted (analyzer_warnings A / total_warnings W)`.

| Repository | `semgrep (p/c+sa)` | `semgrep (r/c)` | `flawfinder` | `cppcheck` | `gcc -fanalyzer` |
|---|---:|---:|---:|---:|---|
| `bindp` | 0 | 0 | 8 | 0 | 1/1 (0A/1W) |
| `kloak` | 1 | 1 | 41 | 5 | 0/1 (0A/1W) |
| `qubes-app-linux-gpg-sign` | 0 | 0 | 5 | 0 | 1/1 (0A/0W) |
| `qubes-app-linux-input-proxy` | 0 | 2 | 9 | 4 | 3/3 (0A/0W) |
| `qubes-app-linux-split-gpg` | 1 | 5 | 27 | 5 | 5/5 (3A/6W) |
| `qubes-core-admin-linux` | 0 | 1 | 11 | 2 | 2/2 (0A/2W) |
| `qubes-core-agent-linux` | 8 | 9 | 93 | 10 | 8/8 (1A/6W) |
| `qubes-core-agent-windows` | 0 | 0 | 84 | 6 (+10 win-def) | - |
| `qubes-core-qrexec` | 10 | 13 | 137 | 6 | 20/20 (17A/17W) |
| `qubes-core-qubesdb` | 7 | 18 | 80 | 2 | 7/7 (2A/20W) |
| `qubes-core-vchan-socket` | 4 | 27 | 42 | 6 | 8/8 (0A/7W) |
| `qubes-core-vchan-xen` | 0 | 5 | 31 | 0 | 2/2 (2A/2W) |
| `qubes-dummy-backlight` | 0 | 1 | 0 | 0 | - |
| `qubes-dummy-psu` | 12 | 12 | 33 | 0 | 1/1 (3A/3W) |
| `qubes-gnome-software-plugin` | 0 | 0 | 0 | 1 | - |
| `qubes-gui-agent-linux` | 6 | 20 | 87 | 8 | 11/13 (20A/67W) |
| `qubes-gui-agent-wayland` | 2 | 5 | 21 | 3 | - |
| `qubes-gui-agent-windows` | 0 | 1 | 15 | 2 (+7 win-def) | - |
| `qubes-gui-agent-xen-hvm-stubdom` | 1 | 1 | 7 | 1 | 2/2 (0A/0W) |
| `qubes-gui-common` | 0 | 0 | 5 | 0 | - |
| `qubes-gui-daemon` | 1 | 2 | 151 | 28 | 11/11 (8A/9W) |
| `qubes-installer-qubes-os-windows-tools` | 0 | 0 | 2 | 0 (+0 win-def) | - |
| `qubes-linux-utils` | 0 | 9 | 74 | 7 | 11/11 (2A/5W) |
| `qubes-pecheck` | 0 | 1 | 11 | 13 | 2/2 (0A/0W) |
| `qubes-python-hid` | 1 | 2 | 13 | 1 | 2/2 (12A/20W) |
| `qubes-rpm-oxide` | 0 | 0 | 0 | 1 | 1/1 (0A/0W) |
| `qubes-tpm-extra` | 0 | 1 | 3 | 0 | 1/1 (0A/0W) |
| `qubes-vmm-xen-stubdom-legacy` | 0 | 0 | 5 | 1 | - |
| `qubes-vmm-xen-stubdom-linux` | 3 | 4 | 18 | 4 | 2/2 (0A/4W) |
| `qubes-vmm-xen-win-pvdrivers-xenbus` | 2 | 5 | 69 | 34 (+0 win-def) | - |
| `qubes-vmm-xen-win-pvdrivers-xeniface` | 5 | 6 | 46 | 12 (+3 win-def) | - |
| `qubes-vmm-xen-windows-pvdrivers` | 0 | 5 | 20 | 0 (+1 win-def) | - |
| `qubes-windows-tools-cross` | 0 | 0 | 0 | 0 | - |
| `qubes-windows-utils` | 0 | 0 | 32 | 1 (+15 win-def) | - |
| `sdwdate` | 0 | 0 | 0 | 0 | 1/1 (0A/1W) |
| `tirdad` | 4 | 6 | 12 | 1 | - |
| `xen` | 8 | 68 | 281 | 53 | - |

Note: `qubes-gui-agent-linux` failed to compile only 2 Xorg DDX files (`xf86-video-dummy/src/dummy_*.c`); `kloak` (`kloakwl.c`) lacked generated `wlr-virtual-pointer.h`; Windows-only, kernel-module, and MiniOS C repos were analyzed with `semgrep`, `flawfinder`, and `cppcheck` (including the WDK-defined `cppcheck` pass for all 7 Windows repos).

### Packaging repositories reviewed for C patches (29 total)

| Repository | HEAD | C patches | Scope reason |
|---|---|---:|---|
| `CertainLach__nixos-qubes` | `d50ecf2185ed` | 3 | 3 C patches carried by community NixOS Qubes packaging for qrexec/qubesdb |
| `qubes-alsa-lib` | `8e477284d0c5` | 1 | 1 C patch for dom0/VM alsa-lib |
| `qubes-builder-windows` | `ebbf89cc0808` | 3 | 3 C patches for Windows cross-build toolchain |
| `qubes-core-libvirt` | `7f449469129c` | 19 | 20 C patches (incl. libvirt-external-driver.patch.in) for dom0 libvirt libxl driver |
| `qubes-desktop-linux-i3` | `40bb085eec2b` | 1 | 1 C patch for dom0 i3 colored qube borders |
| `qubes-desktop-linux-i3-gaps` | `96782d77aada` | 2 | 2 C patches for dom0 i3-gaps colored qube borders |
| `qubes-desktop-linux-xfce4-xfwm4` | `4ff19c6e6061` | 9 | 9 C patches for dom0 xfwm4 colored borders, titles, and GuiVM window prefix |
| `qubes-grub2` | `a5cc7a29b574` | 183 | 1 C test file + 183 patches (review Qubes-specific deltas) |
| `qubes-libdnf` | `3419064f55b3` | 8 | 8 C patches for libdnf package manager in update/template chain |
| `qubes-libsolv` | `ea7cffc5dbc5` | 3 | 3 C patches for libsolv rpmdb solver in update/template chain |
| `qubes-libwnck3` | `3e03c72f13b0` | 8 | 8 C patches for dom0 tasklist/panel rendering qube window icons |
| `qubes-linux-kernel` | `869282ab7274` | 11 | 11 C patches for dom0/VM Xen pciback/pcifront, block no_part_scan, removable xenstore, PCI reset |
| `qubes-linux-pvgrub2` | `b39598f0530e` | 219 | 219 patches for PVH/PV guest pvgrub2 (review Qubes-specific deltas) |
| `qubes-nautilus` | `862b5bce2474` | 2 | 2 C patches for VM file manager UI |
| `qubes-openssh` | `0a813e44b3b6` | 60 | 60 Fedora-imported OpenSSH patches (verify no Qubes-introduced C defects) |
| `qubes-plymouth` | `6d714f2b1f42` | 9 | 9 C patches for dom0 early-boot LUKS/display prompt |
| `qubes-rpm` | `9b89ed4c5a54` | 24 | 24 C patches for RPM header/signature parsing in dom0 update chain |
| `qubes-sbsigntools` | `44dcde72db4b` | 3 | 3 C patches for UEFI image signing tool in build chain |
| `qubes-seabios` | `be587ae88f86` | 2 | 2 C patches for HVM SeaBIOS firmware |
| `qubes-vmm-xen` | `9b0525df4bcc` | 53 | 53 C patches for Xen hypervisor, libxl, vchan-socket-proxy, xenconsole, EFI, ACPI, grant tables |
| `qubes-vmm-xen-stubdom-legacy` | `63ae2dadc418` | 15 | Legacy MiniOS stubdomain DHCP/lwIP C glue plus 15 MiniOS/Xen/QEMU C patches |
| `qubes-vmm-xen-stubdom-linux` | `33cfacfd50a1` | 21 | Linux stubdomain helpers (vchan-socket-proxy, add-fd) plus 21 QEMU/Linux/PulseAudio C patches |
| `qubes-windows-tools-cross` | `9190f5fc5129` | 1 | Windows Tools cross-build assembly header and C patch |
| `qubes-xfce4-screensaver` | `adabecf721d9` | 3 | 3 C patches for dom0 lock screen grab and overlay window |
| `qubes-xorg-x11-drv-amdgpu` | `f986a077e646` | 6 | 6 C patches for dom0 amdgpu Xorg driver |
| `qubes-xorg-x11-drv-intel` | `3e695b4d5761` | 2 | 2 C patches for dom0 intel Xorg driver |
| `qubes-xorg-x11-drv-libinput` | `1f442e1baaee` | 1 | 1 C patch for dom0 libinput Xorg driver |
| `qubes-xorg-x11-server` | `4578e5786206` | 7 | 7 C patches for dom0 Xorg server and suid wrapper |
| `qubes-xscreensaver` | `e34e81348ea6` | 16 | 16 C patches for dom0 xscreensaver lock screen and image parsing |

## Triage counts (`triage.tsv`)

Pure style-only warnings (such as `memset` zeroing structs, `void*` pointer arithmetic, `getpwnam`/`readdir`/`strtok` thread-safety notes in single-threaded tools, signedness `printf` format notes, `getopt`/`InitializeCriticalSection`/`srand` in tests, and WDK parser macro errors) and dom0-admin-only CLI hits were skipped per brief. All 456 remaining boundary and patch-review hits are triaged in `triage.tsv`:

| Decision | Count |
|---|---:|
| `false positive` | 183 |
| `not reachable from another qube` | 205 |
| `known` | 36 |
| `possible issue` | 32 (grouped into 7 leads) |
| **Total triaged** | **456** |

By tool: `semgrep(p/c+sa)` 76, `semgrep(r/c)` 49, `cppcheck` 38, `cppcheck(win-def)` 23, `gcc-fanalyzer` 59, `flawfinder` 195, `static+review` 7, `patch-review` 9.

## Ranked leads (`leads/`)

| Rank | Plausible severity | Lead file | Repository & location | Boundary / summary |
|---:|---|---|---|---|
| 1 | MEDIUM (opt-in legacy stubdom) | `leads/qubes-vmm-xen-stubdom-legacy-dhcpserver-oob-stack-leak.md` | `qubes-vmm-xen-stubdom-legacy`: `stubdom-dhcp/dhcpserver.c:190,212,237,245,305-359`, `net_lwip.c:115-128` | HVM guest -> legacy MiniOS stubdomain: `dhcp_get_option_ptr()` omits remaining-length checks; `DHCP_OPTION_REQUESTED_IP` at end of `options[96]` reads 4 OOB stack bytes into `msg->ciaddr` and returns them to the guest in `DHCP_OFFER`. Also runt Ethernet frame `<14 B` OOB read in `lwip_receive()`. |
| 2 | LOW-MEDIUM (opt-in) | `leads/qubes-dummy-psu-client-untrusted-json-and-ioctl.md` | `qubes-dummy-psu`: `receiver/qubes-psu-client.c:41-42,73-90,101-121,160-185,208-218` | Remote `qubes.PowerSupply` qube -> receiving qube root daemon + `/dev/dummy_psu`: unchecked `json_tokener_parse`/`json_object_get_string` NULL derefs, unterminated `strncpy` on uninitialized stack buffers into kernel ioctls, short heap `key` passed to 256-byte `IOCTL_PSU_ADD_PSP` `copy_from_user`, `jobj` leak, `close(0)` loop, and unescaped `argv[1]` in `popen()`. |
| 3 | LOW (opt-in QWT) | `leads/qubes-core-agent-windows-file-receiver-unpack-overflow.md` | `qubes-core-agent-windows`: `src/qubes-rpc-services/file-receiver/unpack.c:45,237-238,282,299-314` | Sending qube -> Windows qube (`qubes.Filecopy`): signed `INT64 g_totalBytesReceived += uint64_t filelen` overflows negative bypassing `g_bytesLimit` (after `CreateFile` already ran); unchecked `_wcsdup()` and mismatched `MAX_PATH_LONG` size to `PathCchRemoveFileSpec()`; DOS device names (`CON`, `NUL`) unfiltered. |
| 4 | LOW (opt-in QWT) | `leads/qubes-core-agent-windows-get-image-rgba-oob-read.md` | `qubes-core-agent-windows`: `src/qubes-rpc-services/get-image-rgba/get-image-rgba.c:52-120` | Caller of `qubes.GetImageRGBA` -> Windows qube: `valueName + strlen("xdgicon:")` reads 8 WCHARs past NUL terminator on `<8`-byte stdin without checking prefix/length; signed `char` passed to `isspace()` causes UB/UCRT crash on bytes `>= 0x80`. |
| 5 | LOW (reliability / API) | `leads/qubes-core-qrexec-ioall-double-close-and-legacy-free.md` | `qubes-core-qrexec`: `libqrexec/ioall.c:195,325,335`, `libqrexec/exec.c:510-518` | dom0 `libqrexec-utils`: `qubesd_call2()` double-closes `sock` on every call (once inside `qubes_read_all_to_malloc()`, again at `out:`); exported `load_service_config()` calls `free(user)` on the `char **user` out-parameter pointer (currently no in-tree callers). |
| 6 | LOW (leak behind prompt) | `leads/qubes-gui-daemon-handle-create-verify-leak.md` | `qubes-gui-daemon`: `gui-daemon/xside.c:88,3236-3251` | Qube -> dom0/GuiVM `qubes-guid`: `handle_create()` allocates `vm_window` before `VERIFY()` validates width/height, leaking `vm_window` when the user clicks "Ignore" (or `--dontagain` in KDE). |
| 7 | LOW (opt-in QWT) | `leads/qubes-windows-utils-getargument-oob-and-pipeserver-zero.md` | `qubes-windows-utils`: `src/exec.c:350-353`, `src/pipe-server.c:179,454-504` | QWT helper library: `GetArgument()` scans past NUL terminator of `GetCommandLineW()` when launched unquoted with no arguments (e.g. `file-receiver.exe` in a space-free path); `QpsDestroy()` zeroes `sizeof(PIPE_SERVER)` (8 B pointer) instead of `sizeof(*Server)`; `QpsAddClient()` leaks `client`/`param` on error paths. |

## Notable non-boundary bugs and re-detected known findings

Real bugs observed outside cross-qube reachability (recorded as `not reachable from another qube` in `triage.tsv`, no lead files created):
- `qubes-gui-agent-wayland/cbits/qubes_xwayland.c:367`: `parent->data` is dereferenced before `if (parent)` on line 369 (deterministic intra-VM NULL deref when an XWayland window unsets `WM_TRANSIENT_FOR`).
- `qubes-core-qubesdb/daemon/db-cmds.c:291`: `discard_data()` compares signed `int amount` against unsigned `sizeof(buf)`, so a local UNIX socket client sending `hdr.data_len >= 0x80000000` loops reading ~2 GiB (not reachable over vchan because `handle_vchan_data()` rejects `data_len >= QDB_MAX_DATA` in `verify_hdr()` before calling `discard_data()`).
- `qubes-plymouth/0002-Add-support-for-CSI-sequences.patch:66`: `ply-keyboard.c` loops forever when `csi_seq_size == 0` (early-boot dom0 local console only, before qubes exist).

Known defects independently re-detected during this sweep (recorded as `known` in `triage.tsv` and not re-filed as leads):
- `qubes-windows-utils/src/log.c:525,527` (`fwprintf(stderr, g_Buffer)` format string): tracker advisory `02/40` (`F3`, `qubes-windows-utils#11`).
- `qubes-vmm-xen/1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` (missing `break` before `case 'r'` in `xenconsole` and `xl_console`), `1017` (`fread() < 0` on `igd_host_opregion`), and `1200` (`get_mfn_from_pfn` lock leaks): tracker advisory `02/08` (`C-04`, item 6, `C-02`).
- `qubes-vmm-xen-stubdom-linux/qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch` (`1 << (reg->size * 8)` UB on 4-byte BAR write): `QubesOS/qubes-issues#11403`.
- `qubes-dummy-psu/module/dummy_psu.c` (`i <= pobj->num_properties`, `IS_ERR(kzalloc)`, non-NUL `copy_from_user`, `0777` mode, missing `.owner`/locking): tracker advisory `02/39` (`S3-04-D1..D6`).
- `qubes-core-vchan-socket` (`!mmap` vs `MAP_FAILED`, `sun_path`), `qubes-pecheck`, `qubes-python-hid`: tracker advisory `02/53` (items 7, 8, 10).
- `qubes-core-agent-linux/qubes-rpc/tar2qfile.c` and `vm-file-editor.c`: tracker advisory `02/12`.
- `qubes-core-qubesdb` uninitialized `qdb_hdr`: tracker advisory `02/18` (`qubes-core-qubesdb#86`).
- `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c`: tracker advisory `02/31`.
