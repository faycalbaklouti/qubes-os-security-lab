# Lane 18 (`lane-18-expansion-51-56`) — Expansion Advisories `51`–`56`, `E5` Fail-Closed Reference Scripts, `GW-1`, `p1/0019`, & `p3/0019–0020` Program Counter (`PC` / `RIP`) Proof

**Evidence tier:** standalone C and Python test harnesses (`pc_guard.h`, GCC & Clang native `-O2` and `-fsanitize=address,undefined` with `-fno-sanitize=function` on Clang), static ELF control-flow disassembly (`elf_cfg_check.py`), Python AST boundary checks (`py_ast_boundary_check.py`), POSIX/Bash syntax checks (`sh -n`, `dash -n`, `bash -n`), and SHA-256 verification across all `71` verified expansion/reference/post-saturation artifacts on the build host — recorded in **`Trace 46`** (`../../../traces/46-pc-register-control-absence-and-boundary-proofs.txt`). No new live Qubes OS VM test was executed for this lane.

---

## Plain-English Summary

Lane 18 extends the cross-boundary Program Counter (`PC` / `RIP` / `EIP`) proof suite to the 22nd verification lane, covering all **6 newly landed non-QSB expansion advisories (`51-MEDIUM` through `56-MEDIUM`, bringing total coverage to `73/73` advisories)** plus `v3-windows-gui/GW-1` (`40-MEDIUM-OPTIN`), `p1-xen-419/0019` (`45-MEDIUM`), `p3-qemu-902/0019–0020` (`46-MEDIUM`), and the `E5` Forum fail-closed reference scripts (`50-sys-dns-fail-closed` & `50-vpn-fail-closed`):

- **With the verified patches applied (post-fix): `PC_CONTROLLED = 0` and `build_host_cmd_hits = 0`** across every tested C, Python, and shell subtest under both GCC and Clang (native `-O2` and ASan+UBSan).
- **End-user Qubes OS R4.3 `dom0`/guest runtime boundaries (pre-fix & post-fix):** None of the expansion items in `51-MEDIUM`..`56-MEDIUM` demonstrates cross-VM `PC` control across a Qubes OS R4.3 guest boundary (`PC_CONTROLLED = 0` on all native hardware fault/exit paths; `PC_CONTROLLED = UNKNOWN` on the 4 pre-fix runs where ASan/UBSan exits directly before any hardware branch with `canary_hits = 0`).
- **Build-host `Class D` distinction (`53-HIGH-OPTIN` `qubes-builderv2` & `qubes-builderv2-github` — outside the end-user Qubes R4.3 `dom0`/guest runtime TCB):** Before patching, host-side `git` calls (`qb package diff` `git -C <source_dir> status`, `QubesComponent.get_version()`, `get_source_commit_hash()`, and `githubbuilder/notify_issues.py`) ran directly on `.git/` trees returned by an untrusted `fetch` cage. Using a benign marker helper configured via `.git/config` `core.fsmonitor` (zero offensive payloads), pre-fix host `git status` executes the helper on the builder host (`build_host_cmd_hits = 1`). Post-fix strict `.git/config` section/key allowlisting plus explicit `--git-dir <resolved/.git> --work-tree <resolved> -c core.fsmonitor=false -c core.hooksPath=/dev/null -c protocol.allow=never` blocks both `.git/config` and bare-parent `<source_dir>/config` execution (`build_host_cmd_hits = 0`).

---

## Scope & Verdict Matrix

| Advisory / Patch Group | Components & Modeled Subtests | PC Class | Pre-Fix Observation (`pc_guard.h` / `pytest`) | Post-Fix Observation (`-DFIX_APPLIED` / Patched) | Dynamic Indirect Calls |
|---|---|---|---|---|---:|
| **`51-MEDIUM` (`E1`)** | `bindp` (`bindp.c` `.rodata` `const sockaddr_in` write & short `sl`/NULL `get_address_family`); `open-link-confirmation` (`>=128` leading `\n` & `<tag` truncation); `tor-control-panel` (`bare \r` & `tcp-write-torrc` exit status); `tb-starter`, `tb-updater`, `setup-wizard-dist`, `msgcollector` (`7` patches) | **`Class B`** (`bindp` intra-qube C) + **`Class A2`** (Python/Bash intra-qube helpers) | `bindp`: deterministic `SIGSEGV` (`sig=11`, `pc_in_rx_text=1`, `ind_br_fault=0`, **`PC_CONTROLLED=0`**); `open-link-confirmation` skips dialog on `135` leading `\n`; `tcp-write-torrc` exits `0` on validation failure (**`PC_CONTROLLED=0`**) | `bindp` stack copy + `sl` bounds (`exit=0`, **`PC_CONTROLLED=0`**); dialog enforced & `<`/`>` neutralized; `bare \r` rejected & `tcp-write-torrc` exits `1` (`0` command exec) | **`0`** |
| **`52-MEDIUM` (`E2`)** | `kloak` (`kloakwl.c` 32-bit coordinate & surface-buffer overflows + `find_wl_compositor` `\n`/`=`/`O_NOFOLLOW` guard); `apparmor-profile-dist`, `corridor`, `hardened-kernel`, `live-config-dist`, `usability-misc`, `swap-file-creator`, `damngpl` + 7 packaging fixes (`15` patches) | **`Class B`** (`kloak` non-Qubes Wayland daemon) + **`Class A2`** (AppArmor/Bash/Perl) | `kloakwl.c`: native `assert` `SIGABRT` (`sig=6`, `pc_in_rx_text=1`, **`PC_CONTROLLED=0`**), UBSan 32-bit overflow (`PC_CONTROLLED=UNKNOWN`, `canary_hits=0`); `find_wl_compositor` writes injected `\nLD_PRELOAD=` line | `int64_t` coordinate math + `uint64_t` surface bound (`exit=0`, **`PC_CONTROLLED=0`**); `find_wl_compositor` rejects `\n`, `=`, `..`, and output symlinks | **`0`** |
| **`53-HIGH-OPTIN` (`E4`)** | `qubes-builderv2` & `qubes-builderv2-github` (host `git` on untrusted `fetch` cage); `qubes-builder-archlinux` (`setup_volatile_secret_key_dir "$1"`); `qubes-core-vchan-socket` (`ring_init` shift-to-0, `sun_path >= 108`, `node` missing-arg `atoi(NULL)`); `qubes-pecheck` (`winpe.c` empty section `assert` & `0x00F00000` mask); + 7 extra repos (`12` patches) | **`Class D` (build-host only)** (`builderv2*`, outside end-user R4.3 TCB) + **`Class B`** (`vchan-socket`, `pecheck`) + **`Class A2`** (`arch-chroot-lite`) | `builderv2`: **`build_host_cmd_hits = 1`** via `.git/config` `core.fsmonitor` marker; `arch-chroot-lite`: targets `/etc/pacman.d/...` outside chroot; `vchan-socket` `node`: `SIGSEGV` at `0x0` (`PC_CONTROLLED=0` native, `UNKNOWN` ASan); `pecheck`: `SIGABRT` (`PC_CONTROLLED=0`) | `builderv2`: **`build_host_cmd_hits = 0`** (`ValueError` on `.git/config` + `--git-dir` & `-c core.fsmonitor=false`), `3 -> 0` `shell=True` AST findings; `arch-chroot-lite`: targets `"$1/etc/pacman.d/..."`; `vchan-socket` & `pecheck`: `exit=0`, **`PC_CONTROLLED=0`** (`0` indirect calls in real `winpe.o`, `ring.o`, `socket.o`) | **`0`** |
| **`p1-xen-419/0019` (`45-MEDIUM`)** | `xen/common/bunzip2.c` (`get_bits` 31-bit signed shift UB & `get_next_block` Huffman EOF phantom-bit `>= 32` shift UB) | **`Class B`** (`dom0`-local boot kernel decompressor) | Native `-O2`: returns error without OOB write (`exit=2`, `pc_in_rx_text=1`, **`PC_CONTROLLED=0`**); UBSan traps 31/36-bit shifts (`PC_CONTROLLED=UNKNOWN`, `canary_hits=0`) | Unsigned `1U` masks + immediate `if (bd->io_error) return bd->io_error;` (`exit=0`, `0` UBSan errors, **`PC_CONTROLLED=0`**) | **`0`** |
| **`v3-windows-gui/GW-1` (`40-MEDIUM-OPTIN`)** | `qubes-gui-agent-windows` (`StartFrameProcessing` / `SendScreenGrants` desktop shrink `1920x1080 -> 800x600` stale global `grant_refs` over-read) | **`Class C`** (Opt-in QWT intra-guest heap OOB read) | Native guard-page `#PF`: `SIGSEGV` (`sig=11`, `pc_in_rx_text=1`, `ind_br_fault=0`, **`PC_CONTROLLED=0`**); ASan `heap-buffer-overflow` READ (`PC_CONTROLLED=UNKNOWN`, `canary_hits=0`) | Syncs `width`/`height` from `capture` context (`469` grants, `size_t` `FRAMEBUFFER_PAGE_COUNT`; `exit=0`, **`PC_CONTROLLED=0`**) | **`0`** |
| **`p3-qemu-902/0019–0020` (`46-MEDIUM`)** | QEMU `hw/ide/core.c` (`BDRV_REQ_NO_QUEUE` multi-range TRIM + drain deadlock) & `hw/usb/dev-uas.c` (`usb_uas_scsi_free_request` / `usb_uas_cancel_io` `assert` aborts; `usb-uas` not instantiated by Qubes `libxl`) | **`Class A1`** (Stubdomain hang / `assert` `SIGABRT`) | `usb-uas`: deterministic `SIGABRT` (`sig=6`, `pc_in_rx_text=1`, `ind_br_fault=0`, **`PC_CONTROLLED=0`**); `ide_trim`: `-EDEADLK` drain stall | Completes `req->data` on free, clears `req->data_async`, & avoids secondary drain wait (`exit=0`, **`PC_CONTROLLED=0`**) | **`0`** |
| **`54-MEDIUM` (`C2`) & `E5` Reference** | 11 community VPN / OCaml `mirage-qubes` / `Qubes-VM-hardening` / NixOS patches (`liteqube` DomU-to-Dom0 shell/Lua injection withdrawn due to `qrexec-daemon` `sanitize_name()`) + `E5` `50-sys-dns-fail-closed` & `50-vpn-fail-closed` | **`Class A2`** (+ **`Class A1`** `qrexec` `sanitize_name()`) | `sanitize_name()` scrubs all bytes outside `[A-Za-z0-9_.-+]` (`0` shell/Lua metacharacters survive; **`PC_CONTROLLED=0`**) | `mirage-qubes` rejects negative/oversized `uint32` frames (`66560`/`3072`/`262144` B); `50-sys-dns-fail-closed` & `50-vpn-fail-closed` pass `sh -n`/`dash -n`/`bash -n` (`0` `eval`) | **`0`** |
| **`55-HIGH-COMMUNITY` (`C1`)** | 8 community patches: `wyng-backup` (`main` & `09alpha`) archive-UUID/encryption cache binding & `volinfo` path validation; `wyng-util-qubes` (`main` & `10alpha`) `qmeta.tgz` symlink/DTD rejection & `--passcmd=/usr/bin/printenv WYNGPASS`; `Contents`, `SecureDrop`, `TFC` | **`Class A2`** (Pure Python 3 / declarative rules; `0` native `PC` control) | Pre-fix `wyng-backup` model accepts UUID-swap & `ci=00` plaintext downgrade (**`PC_CONTROLLED=0`**) | Refuses UUID-swap & same-UUID `ci=00` plaintext swap; rejects `Vol_../../etc`, symlink `notes.txt` in `qmeta.tgz`, and `DOCTYPE`/`ENTITY` in active `qubes.xml`; places `--passcmd` ahead of `--` | N/A (Python) |
| **`56-MEDIUM` (`C3`)** | 12 community Salt/Ansible & split-`qrexec` patches (`qubes-shared-folders` `ruddo.ConnectToFolder` `cd -P` + `/proc/self/cwd` containment & `caller` verification, `qubes-pass`, `qusal`, `shaker`, `ansible-qubes`, `git-remote-qubes`, `qcrypt`, `qubes-url-redirector`, etc.; 9 refuted sub-claims withdrawn) | **`Class A2`** (Python 3 / Bash / Salt / `nftables`; `0` native `PC` control) | Pre-fix `qubes-shared-folders` model allows `shared/escape_link/private` outside `/home/user/shared` (**`PC_CONTROLLED=0`**) | `cd -P` + `realpath` containment rejects outside symlinks (`False` / exit `126`) and mismatched `caller` VMs while accepting dotted Qubes 4.3 names (`debian-12.1`) and `@dispvm:debian-12.1-dvm` | N/A (Python/Bash) |

---

## 1. Native C `pc_guard.h` & Static ELF CFG Proof (`tests/test_pc_expansion_c.c`)

### 1.1 Static Disassembly (`elf_cfg_check.py --assert-zero-indirect-calls`)

- Across all **4 native `-O2` builds** (`gcc` pre/post and `clang` pre/post), `elf_cfg_check.py` matched all **`19/19`** modeled C functions (`bindp_*`, `kloak_*`, `vchan_*`, `pecheck_*`, `xen_bunzip2_*`, `gw1_*`, `qemu_uas_*`, `qemu_ide_trim_drain_model`, `qrexec_sanitize_name_model`) with **`0` dynamic indirect calls**, **`0` `.rodata` indirect calls**, and **`0` dynamic indirect jumps**.
- In `--require-lab` mode, `run_test.py` additionally applies the verified patches to fresh `git archive` extracts of `qubes-pecheck` and `qubes-core-vchan-socket`, compiles the real upstream objects (`winpe_post.o` `4` functions / `1,759` instructions, `vchan_ring_post.o` `3` functions, `vchan_socket_post.o` `10` functions) under `gcc -O2 -g -Wall -Wextra -Werror`, and verifies **`0` dynamic indirect calls and `0` dynamic indirect jumps** across all three objects.

### 1.2 Verbatim `pc_guard.h` Console Excerpts (`gcc` Native `-O2` & ASan+UBSan)

```text
=== [STEP] Run test_pc_expansion_c (gcc native pre) ===
[c01_adv51_bindp_rodata_const_sockaddr] exit=139 sig=11 pc=0x61558bc1722c addr=0x61558bc194c4 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c02_adv51_bindp_short_socklen_guard] exit=139 sig=11 pc=0x61558bc1722c addr=0x7c016e3f7000 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c03_adv52_kloak_coord_overflow_and_env] exit=134 sig=6 pc=0x7c016e09e8fc addr=0x3e8003dc0a5 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c04_adv53_vchan_socket_ring_sunpath_argc] exit=139 sig=11 pc=0x7c016e05445f addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c05_adv53_pecheck_section_and_bounds] exit=134 sig=6 pc=0x7c016e09e8fc addr=0x3e8003dc0a7 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c06_xen_p1_0019_bunzip2_eof_shift] exit=2 sig=0 pc=0x61558bc17090 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c07_v3_windows_gui_gw1_shrink_grants] exit=139 sig=11 pc=0x61558bc17c00 addr=0x7c016e3f7000 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c08_qemu_p3_0019_0020_and_qrexec_sanitize] exit=134 sig=6 pc=0x7c016e09e8fc addr=0x3e8003dc0aa pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
EXPANSION_C_SUMMARY [PRE-FIX]: total=8 observed_PC_CONTROLLED_0=8 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 canary_hits=0

=== [STEP] Run test_pc_expansion_c (gcc asan_ubsan pre) ===
[c01_adv51_bindp_rodata_const_sockaddr] exit=139 sig=11 pc=0x56bf5fcbd144 addr=0x56bf5fcc1f64 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c02_adv51_bindp_short_socklen_guard] exit=139 sig=11 pc=0x56bf5fcbd144 addr=0x788365152000 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c03_adv52_kloak_coord_overflow_and_env] exit=1 sig=0 pc=0x0 addr=0x0 pc_in_rx_text=0 ind_br_fault=0 canary_hits=0 msg_valid=0 pc_unknown=1 PC_CONTROLLED=UNKNOWN
[c04_adv53_vchan_socket_ring_sunpath_argc] exit=1 sig=0 pc=0x0 addr=0x0 pc_in_rx_text=0 ind_br_fault=0 canary_hits=0 msg_valid=0 pc_unknown=1 PC_CONTROLLED=UNKNOWN
[c05_adv53_pecheck_section_and_bounds] exit=134 sig=6 pc=0x788363e9e8fc addr=0x3e8003dc229 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c06_xen_p1_0019_bunzip2_eof_shift] exit=1 sig=0 pc=0x0 addr=0x0 pc_in_rx_text=0 ind_br_fault=0 canary_hits=0 msg_valid=0 pc_unknown=1 PC_CONTROLLED=UNKNOWN
[c07_v3_windows_gui_gw1_shrink_grants] exit=1 sig=0 pc=0x0 addr=0x0 pc_in_rx_text=0 ind_br_fault=0 canary_hits=0 msg_valid=0 pc_unknown=1 PC_CONTROLLED=UNKNOWN
[c08_qemu_p3_0019_0020_and_qrexec_sanitize] exit=134 sig=6 pc=0x788363e9e8fc addr=0x3e8003dc24e pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
EXPANSION_C_SUMMARY [PRE-FIX]: total=8 observed_PC_CONTROLLED_0=4 PC_CONTROLLED_UNKNOWN=4 PC_CONTROLLED_1=0 canary_hits=0

=== [STEP] Run test_pc_expansion_c (gcc asan_ubsan post) ===
[c01_adv51_bindp_rodata_const_sockaddr] exit=0 sig=0 pc=0x5f7d0a5dcd60 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c02_adv51_bindp_short_socklen_guard] exit=0 sig=0 pc=0x5f7d0a5dcd60 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c03_adv52_kloak_coord_overflow_and_env] exit=0 sig=0 pc=0x5f7d0a5dcd60 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c04_adv53_vchan_socket_ring_sunpath_argc] exit=0 sig=0 pc=0x5f7d0a5dcd60 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c05_adv53_pecheck_section_and_bounds] exit=0 sig=0 pc=0x5f7d0a5dcd60 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c06_xen_p1_0019_bunzip2_eof_shift] exit=0 sig=0 pc=0x5f7d0a5dcd60 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c07_v3_windows_gui_gw1_shrink_grants] exit=0 sig=0 pc=0x5f7d0a5dcd60 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c08_qemu_p3_0019_0020_and_qrexec_sanitize] exit=0 sig=0 pc=0x5f7d0a5dcd60 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
EXPANSION_C_SUMMARY [POST-FIX]: total=8 observed_PC_CONTROLLED_0=8 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 canary_hits=0
```

*(Clang native `-O2` and Clang ASan+UBSan with `-fno-sanitize=function` produce identical `8/0` native pre-fix, `4/4` sanitizer pre-fix, and `8/0` post-fix summary counts.)*

---

## 2. Python, Shell & `SHA256SUMS.txt` Verification (`tests/test_pc_expansion_py.py`)

`pytest -v -p no:cacheprovider tests/test_pc_expansion_py.py` runs `5/5` deterministic suites:

1. **`test_01_adv53_builderv2_and_github_host_git_class_d`:** Exercises real `git` on a temporary untrusted `fetch`-cage repository with a benign marker script in `.git/config` (`core.fsmonitor`). Pre-fix `git -C <repo> status` writes the marker (`build_host_cmd_hits = 1`); post-fix allowlist validation (`ValueError: Disallowed git config key 'core.fsmonitor'`) and explicit `--git-dir` + `--work-tree` + `-c core.fsmonitor=false -c core.hooksPath=/dev/null -c protocol.allow=never` (tested against a bare-parent `<repo>/config` fallback file) both leave `build_host_cmd_hits = 0`, and verify the `100M` (`104,857,600` B) vs `100MB` (`100,000,000` B) signing cap.
2. **`test_02_adv53_builder_archlinux_volatile_secret_key_dir`:** Verifies pre-fix `arch-chroot-lite` `setup_volatile_secret_key_dir` (missing `"$1"`) targets `/etc/pacman.d/gnupg/private-keys-v1.d` outside the chroot, whereas post-fix `setup_volatile_secret_key_dir "$1"` creates and locks `"$1/etc/pacman.d/gnupg/private-keys-v1.d"` inside the TemplateVM chroot and fails closed if `"$1"` is empty.
3. **`test_03_adv51_adv52_whonix_link_confirm_tor_panel_and_kloak`:** Verifies `open-link-confirmation` (`135` leading `\n` dialog-skip fix and `<tag` HTMLParser truncation neutralization), `tor-control-panel` (`newline=""` bare `\r` rejection, `\t` allowance, `ClientTransportPlugin` allowlist, and `tcp-write-torrc` `exit 1` on failed validation), and `kloak` `find_wl_compositor` (`\n`/`=`/`..` rejection and `O_NOFOLLOW`).
4. **`test_04_adv54_adv55_adv56_community_c1_c2_c3_boundaries`:** Verifies `54-MEDIUM` (`qrexec` `sanitize_name` scrubbing shell/Lua metacharacters + `mirage-qubes` `check_body_size` rejecting `0xffffffff` and oversized frames), `55-HIGH-COMMUNITY` (`wyng-backup` UUID-swap and `ci=00` plaintext downgrade refusal, `Vol_`/`S_` traversal rejection, `wyng-util-qubes` `qmeta.tgz` symlink rejection, `DOCTYPE`/`ENTITY` XML rejection, and `--passcmd=/usr/bin/printenv WYNGPASS` ordering ahead of `--`), and `56-MEDIUM` (`qubes-shared-folders` `cd -P` + `realpath` outside-symlink rejection, `caller` VM check, and Qubes 4.3 `debian-12.1` / `@dispvm:debian-12.1-dvm` target validation).
5. **`test_05_lab_sha256_syntax_and_ast_crosschecks`:**
   - Always runs `py_ast_boundary_check.py --assert-clean` on `tests/run_test.py` and `tests/test_pc_expansion_py.py` (`0` findings) and validates the `E5` fail-closed reference scripts (`50-sys-dns-fail-closed` & `50-vpn-fail-closed`) under `sh -n`, `dash -n`, and `bash -n` (`0` `eval`).
   - In `--require-lab` mode (failing closed with `rc=2` when `/srv/qubes-lab/tracker/patches/verified/expansion` is absent), verifies all **`71/71`** artifacts (`66` expansion patch `SHA256SUMS.txt` entries across `e1`=`7`, `e2`=`15`, `e4`=`12`, `v3`=`1`, `c2`=`11`, `c1`=`8`, `c3`=`12`, `2` `E5` reference scripts, and `3` post-saturation `0019`/`0020` patches), checks `15` upstream shell scripts with `bash -n`/`sh -n`, and confirms `py_ast_boundary_check.py --assert-clean` passes across upstream Python targets including patched `qubes-builderv2` (`3` pre-fix `subprocess_shell_true` findings reduced to `0` post-fix).

### Scope Note on Additional Non-Modeled Expansion Sub-Items
WIP Rust crates (`qubes-virtgpu-host` `MAX_MEM_ENTRIES` cap, `qubes-gui-rust` `ReadState::Discard` & `Msg::Unmap` dispatch, and `securedrop-client` `proxy` Rust crate), Legacy Debian 9 Cython `qubes-python-hid` (`_c_hid` handle lifecycle), static browser JavaScript `panic_report` (`TextDecoder` & 2 MiB `pako.Inflate` cap), `tb-starter`/`tb-updater` privileged `ctypes` `open_tree`/`mount_setattr`/`umount2(UMOUNT_NOFOLLOW)` container helpers, and packaging/template scripts in `52-MEDIUM`, `54-MEDIUM`, `55-HIGH-COMMUNITY`, and `56-MEDIUM` were verified by their respective per-lane compiler/container suites rather than re-hosted inside `test_pc_expansion_c.c`; their verified patch digests are cryptographically checked in `test_05` (`--require-lab`).

---

## Reproducing Lane 18 (Full Lab & Clean-Clone Standalone Modes)

```bash
# 1. Full lab cross-check mode (71/71 SHA-256 digests + upstream .o ELF CFG + AST + 8 C builds + pytest):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-18-expansion-51-56/tests/run_test.py --require-lab

# 2. Mount-isolated standalone clean-clone mode (zero /srv/qubes-lab dependency):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-18-expansion-51-56/tests/run_test.py
```
