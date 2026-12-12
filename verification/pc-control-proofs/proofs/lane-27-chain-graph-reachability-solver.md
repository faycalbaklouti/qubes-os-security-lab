# Lane 27 — Hand-Labeled 76-Advisory Multi-Hop Boundary Consistency & Cut-Set Check

> **12 December 2026:** the solver now models 83 advisories (15 + 65 + 3) with 98 typed edges and 23 domain states. Advisories 63 to 65 were added with edges that end in non-PC primitives: supply-chain and testbed policy drift, a `liteqube` firewall bypass, a user-assisted `qubes-os-helper` file write into dom0 (modeled as process launch, not PC control), intra-VM Kicksecure fixes, dom0 error-path hygiene, and GRUB and TrouSerS bounds bugs that end in a new pre-OS `pre_os_bootloader` state with no outgoing edges. The Whonix Windows installer item runs on a Windows host and has no Qubes edge. `run_test.py --require-lab` on 12 December 2026 printed `Lab Cross-Check: VERIFIED 83/83 advisories`, still 5 pre-fix Class D chains, 0 post-fix paths, 3 chains with at least 2 independent cut-sets, and 5 of 5 pytest proofs passed.
>
> **11 December 2026:** the solver modeled 80 advisories (15 + 62 + 3). Advisories 59 to 62 were added with edges that cannot extend a chain toward PC control (the Heads edge ends in a pre-OS state with no outgoing edges), plus two pre-OS states (`untrusted_boot_media`, `heads_firmware`) for the Heads report. The re-run still finds 5 pre-fix Class D chains and 0 post-fix paths. The numbers below are from the earlier 76-advisory run.

With all verified patches applied across the 76 advisories in this repository, a systematic 1-to-8-hop graph search finds zero multi-hop cross-boundary Program Counter (`PC` / `RIP` / `EIP`) control paths between any pair of Qubes OS 4.3.2 domains. Before patching, the modeled graph contains five multi-hop cross-boundary `Class D` chains, and zero unassisted guest-to-`dom0` `PC`-control chains without either XSA-543 or a Stage-1 stubdomain and lab page-placement precondition.

---

## Scope & Evidence Tier

- **What this proves:** Multi-hop primitive composition and reachability (`1..8` hops) **strictly within the modeled 76-advisory primitive graph** (`15` in folder `01`, `58` in folder `02`, and `3` in folder `03`), cross-checked by a zero-indirect-call C state-machine verifier (`pc_guard.h` + `elf_cfg_check.py`).
- **What this does not claim:** This solver is **not** a formal verification of all 30M+ lines of unmodeled Linux, Xen, QEMU, or Windows source code outside the 75 audited advisories.
- **Evidence tier & traces:** Standalone Python BFS / transitive-closure solver (`test_chain_graph_solver.py`) and native/ASan+UBSan C bitmatrix verifier (`test_chain_primitive_algebra.c`) run on the build host; no new live Qubes OS VM test was executed in this lane. Companion single-hop and obscure-mechanism baseline: **`Trace 46`** (`traces/46-pc-register-control-absence-and-boundary-proofs.txt`); multi-hop chain composition verification run: **`Trace 47`**.

---

> **Model scope & single-label limit:** Each advisory edge in `test_chain_graph_solver.py` carries a hand-assigned primitive label, and the `1..8`-hop BFS tracks one active label at a time. It serves as a consistency and cut-set check over the 75 advisory classifications — it cannot automatically combine two sub-execution primitives inside one domain (such as an info leak plus a bounded counter write), which are instead analyzed directly in Lanes 19–26.

## 1. Graph Model Coverage (76 Advisories, 20 States, 13 Required Primitives)

Every advisory Markdown file across folders `01`, `02`, and `03` is encoded as one or more typed transition edges (`84` edges total across `76` advisories):

- **Qubes runtime, storage, and build privilege states (`18` required states + `2` build-staging states):** `pvh_appvm`, `hvm_guest`, `qemu_stubdom`, `sys_net`, `sys_firewall`, `sys_usb`, `sys_whonix`, `whonix_ws_user`, `whonix_ws_root`, `win_qwt_user`, `win_qwt_system`, `split_gpg_vault`, `disp_converter`, `xen_ring_minus1`, `dom0_kernel`, `dom0_userspace`, `build_host`, and `remote_backup_storage`, plus `untrusted_repo` and `fetch_cage` for package-builder `fetch`-cage staging.
- **Typed security primitives (`13` required primitives + explicit control-plane and retracted markers):** `INFO_LEAK_ONE_SHOT_STACK`, `FIREWALL_PACKET_BYPASS`, `UI_FRAME_SPOOF`, `CLIPBOARD_INJECT`, `HOST_OR_NETVM_DOS_TRAP`, `BOUNDED_COUNTER_UAF_NO_FPTR`, `INTRA_DOMAIN_EXEC`, `STALE_FOREIGN_PAGE_RW`, `CROSS_DOMAIN_PROCESS_LAUNCH`, `BUILD_HOST_GIT_CONFIG_EXEC`, `ARCHIVE_PLAINTEXT_SWAP`, `SYMLINK_FIXED_FILE_READ`, and `TARGET_PC_CONTROL` (plus `CONTROL_PLANE_POLICY_OR_RESOURCE_DRIFT` and `RETRACTED_INTENDED_BEHAVIOR` for closed `#11323`).
- **Disk bijection check (`--require-lab`):** Verifies that all `76` modeled advisory files (`15 + 58 + 3`) and `21` key verified patch files exist on disk under `/srv/qubes-lab`, failing closed (`rc = 2`) when `/srv/qubes-lab` is absent or masked.

---

## 2. Three Automated Multi-Hop Graph Proofs (`1..8` Hops)

### Proof 1 — Pre-Fix Multi-Hop Reachability Census

| Chain ID | Pre-Fix Domain Path (`Hops`) | Composed Primitives | Advisories & Required Preconditions | Post-Fix Reachable |
|---|---|---|---|---|
| **Chain 1** | `hvm_guest` -> `qemu_stubdom` -> `xen_ring_minus1` -> `dom0_userspace` (`3` hops) | `INTRA_DOMAIN_EXEC` -> `STALE_FOREIGN_PAGE_RW` -> `TARGET_PC_CONTROL` | `01/00b` (`30`/`38`/`46` modeled Stage-1 stubdomain precondition) + `01/00a` (`#11325` `ioreq` `P2M` UAF + lab-assisted MFN reuse in `Trace 23`; `!SEPARATE_XENHEAP` reuse not tested) | **No (`0`)** |
| **Chain 2** | `pvh_appvm` -> `xen_ring_minus1` -> `dom0_kernel` (`2` hops) | `STALE_FOREIGN_PAGE_RW` -> `TARGET_PC_CONTROL` | `01/00c` (`#11327-01` / upstream XSA-543 / QSB-126 modeled stale writable EPT/IOMMU grant mapping; not live-tested in this lab) | **No (`0`)** |
| **Chain 3** | `sys_net` -> `xen_ring_minus1` -> `win_qwt_system` (`2` hops) | `STALE_FOREIGN_PAGE_RW` -> `TARGET_PC_CONTROL` | `02/40-MEDIUM-OPTIN` (`PV-F2` `xenbus` `Attempt == 101` unrevoked grant + unpulled `xenvbd`, modeled NT page reuse; opt-in QWT, no live Windows qube run) | **No (`0`)** |
| **Chain 4** | `pvh_appvm` -> `win_qwt_user` -> `win_qwt_system` (`2` hops) | `CROSS_DOMAIN_PROCESS_LAUNCH` -> `TARGET_PC_CONTROL` | `02/40-MEDIUM-OPTIN` (`F2` `OpenURL` / `F8` `OpenInVM` mock `ShellExecuteExW` -> `F1` everyone-writable `SYSTEM` pipe; opt-in QWT, UTF-16 harness) | **No (`0`)** |
| **Chain 5** | `untrusted_repo` -> `fetch_cage` -> `build_host` (`2` hops) | `BUILD_HOST_GIT_CONFIG_EXEC` -> `TARGET_PC_CONTROL` | `02/53-HIGH-OPTIN` (`qubes-builderv2` / `qubes-builderv2-github` host `git` on untrusted `.git/config` `core.fsmonitor`; build infrastructure outside end-user R4.3 TCB) | **No (`0`)** |

- **Raw vs. canonical trajectory accounting:** Across all 20 starting states, pre-fix BFS finds `7` raw cross-boundary trajectories (`5` canonical maximal chains above plus `2` proper mid-chain suffixes starting directly inside `qemu_stubdom` or `fetch_cage`) and `1` intra-qube `Class B` trajectory (`win_qwt_user` -> `win_qwt_system` via `F1` within the same Windows qube).
- **Zero unassisted guest-to-`dom0` chains:** Excluding XSA-543 (`#11327-01`) and the Stage-1 stubdomain / lab page-placement preconditions on `#11325`, `0` paths of any hop length reach `dom0_kernel` or `dom0_userspace` with `TARGET_PC_CONTROL`.
- **Fixpoint convergence:** Transitive closure converges by hop `3`; hops `4..8` add `0` new `TARGET_PC_CONTROL` domain pairs.

### Proof 2 — Post-Fix All-Lengths (`1..8` Hops) Closure

With all `77` modeled patch groups from `patches/verified/` active:

- **Cross-boundary `TARGET_PC_CONTROL` paths (`1..8` hops):** **`0`** across all `20 x 20` domain pairs and all `76` advisories.
- **Intra-domain `TARGET_PC_CONTROL` paths (`1..8` hops):** **`0`** (`F1` named-pipe impersonation and DACL check also closes intra-Windows `win_qwt_user` -> `win_qwt_system`).

### Proof 3 — Single-Patch Failure & Cut-Set Defense-in-Depth Analysis

| Canonical Multi-Hop Chain | Minimal Patch Cut-Sets | Independent Cut-Sets | Single-Patch Omission Behavior |
|---|---|---:|---|
| `hvm_guest` -> `qemu_stubdom` -> `xen_ring_minus1` -> `dom0_userspace` | `{PATCH_QEMU_STUBDOM_11326_P3}`, `{PATCH_XEN_11325_IOREQ}` | **`2`** | Severed independently by QEMU stubdomain patches **and** by Xen `#11325` (`11325` remains essential if `qemu_stubdom` is compromised by an unmodeled bug). |
| `pvh_appvm` -> `win_qwt_user` -> `win_qwt_system` | `{PATCH_QWT_F2_F8_OPENURL_OPENINVM}`, `{PATCH_QWT_F1_PIPE_IMPERSONATION_DACL}` | **`2`** | Cross-qube `SYSTEM` `PC` control severed independently by `F2/F8` URL/extension filtering **and** by `F1` pipe impersonation/DACL (`F2/F8` is still required to block `win_qwt_user` process launch). |
| `untrusted_repo` -> `fetch_cage` -> `build_host` | `{PATCH_BUILDERV2_GIT_CONFIG_ALLOWLIST}`, `{PATCH_BUILDERV2_GIT_CLI_FSMONITOR_FALSE}` | **`2`** | Severed independently by `.git/config` section/key allowlisting **and** by `--git-dir` / `--work-tree` / `-c core.fsmonitor=false` (including bare-parent `config` fallback). |
| `pvh_appvm` -> `xen_ring_minus1` -> `dom0_kernel` | `{PATCH_XEN_11327_01_XSA543}` | **`1`** | Direct guest `GNTTABOP_unmap_and_replace` hypercall; depends directly on Xen `replace_grant_p2m_mapping` P2M grant-type enforcement (XSA-543 / QSB-126). |
| `sys_net` -> `xen_ring_minus1` -> `win_qwt_system` | `{PATCH_WIN_PV_F2_XENBUS, PATCH_WIN_PV_F2_XENVBD}` *(coupled `AND`)* | **`1`** | Coupled 2-component cut-set: `pvdrivers-xenbus.patch` (`Attempt < 100`) **and** `xenvbd` (`4c4192bc` + `21196dd5`) must both be present so callers do not release active SRB pages on revocation failure. |

---

## 3. Why Candidate Broken Chains Terminate (`0` `PC` Control)

| Broken-Chain ID | Candidate Multi-Hop Composition | Architectural Barrier Terminating the Chain |
|---|---|---|
| `BROKEN-01` | `#11322` (`02/18-MEDIUM`) QubesDB stack leak + `dom0` daemons (`#11315`, `xenstored`, `qrexec-daemon`, `qubes-guid`) | One-shot `qubesdb-write` runs in a separate `execve()` ASLR address space from long-lived `dom0` daemons (`0` KASLR pointers), and `dom0` cross-boundary handlers expose `0` guest-corruptible indirect branches (`#11315` `+960`/`+964` is disjoint from SLUB `+512` `freeptr_t`; `xenstored` soft-reset is blocked on Qubes R4.3 by `libxl` `0612`/`1003`/`0618`). |
| `BROKEN-02` | `#11317` (`01/03-HIGH`) paranoid restore drift + `#11324` (`02/21-MEDIUM`) `appicons_create` `/` traversal | Pillow decodes pixels, applies HSV tinting, and re-encodes a fixed PNG header (`\x89PNG\r\n\x1a\n`) to an existing `.png` path; zero ELF, `#!` script, or `.bashrc` payload bytes survive rasterization. |
| `BROKEN-03` | `55-HIGH-COMMUNITY` Wyng archive plaintext downgrade + `wyng-util-qubes` `qmeta.tgz` symlink | Composes `2` hops pre-fix to copy a root-readable file into `/var/lib/qubes/appvms/<vm>/notes.txt` (**file exfiltration** on the next backup), not `dom0` `PC` control (`Core3Qubes` runs in CPython 3 with `0` code/shell execution on `notes.txt`); both hops are closed post-fix. |
| `BROKEN-04` | `51-MEDIUM` / `52-MEDIUM` Whonix Workstation root + `34-MEDIUM` / `49-MEDIUM` `onion-grater` & `sdwdate` | `onion-grater` and `sdwdate` in `sys-whonix` run in pure Python 3 (`100%` `yaml.safe_load`, `0` `ctypes`, `0` `eval`/`shell=True`) and `sclockadj.c` has `0` dynamic indirect calls across all `4` functions. |
| `BROKEN-05` | `39-MEDIUM` / `48-MEDIUM` `sys-usb` USB/IP UAF & DMA flags + IOMMU / `input-proxy` / `qrexec-daemon` | Hardware VT-d / AMD-Vi IOMMU per-domain page tables (`remove_xen_ranges`) confine `sys-usb` DMA away from Xen, `dom0`, and sibling qubes, while `input-proxy-receiver.o` (`19` functions) and `qrexec-daemon` (`sanitize_name`) have `0` guest-corruptible indirect calls. |
| `BROKEN-06` | `01/02-HIGH` & `01/08-MEDIUM` GUI frame spoof + `02/04-MEDIUM` clipboard injection + `02/07-LOW` Split-GPG | `qubes-guid` X11 border/clipboard logic has `0` guest-controlled indirect calls, and `split-gpg` `multiplex.c` traps inside Fedora `-fstack-protector-strong` / `_FORTIFY_SOURCE=3` (`__stack_chk_fail` `SIGABRT` before `ret`). |
| `BROKEN-07` | `01/04..07`, `02/05,24,49,54`, `03/01..03` firewall/VPN bypass + `01/00d-CRITICAL` `#11328` `xen-netback` | Declarative `nf_tables` verdicts forward packets without granting execution in `sys-firewall`/`sys-net`, and `xen-netback` `#11328` traps on `CONFIG_LIST_HARDENED=y` `ud2` (`0` indirect calls). |
| `BROKEN-08` | `02/33-MEDIUM-OPTIN` converters + `02/41,42,50` `unpack.c` / `qfile-dom0-unpacker.c` | `unpack.c` enforces `O_CREAT \| O_EXCL \| O_NOFOLLOW` with `0` dynamic indirect calls across `20` functions, and patched `qubesimgconverter` blocks GraphicsMagick `msl:`/`ephemeral:` delegates. |

---

## 4. Companion C `pc_guard.h` & Zero-Indirect-Call ELF Verification

`tests/test_chain_primitive_algebra.c` implements an independent 20-domain, 8-hop C state-machine and bitmatrix fixpoint verifier compiled across **8 builds** (`gcc` 13.3.0 and `clang` 18.1.3, native `-O2 -g -Wall -Wextra -Werror` and `-fsanitize=address,undefined` with `-fno-sanitize=function` on Clang, pre-fix and `-DFIX_APPLIED`):

- **Static CFG (`elf_cfg_check.py --assert-zero-indirect-calls`):** Matched all `12/12` modeled C verifier functions across all `4` native binaries (`gcc`/`clang` pre & post) with **`0` dynamic indirect calls**, **`0` `.rodata` indirect calls**, and **`0` dynamic indirect jumps**.
- **Python AST (`py_ast_boundary_check.py --assert-clean`):** `0` findings across `tests/run_test.py` and `tests/test_chain_graph_solver.py`.
- **Dynamic `pc_guard.h` telemetry:** All `8/8` forked subtests across all `8` compiler/sanitizer builds report `exit=0`, `pc_in_rx_text=1`, `ind_br_fault=0`, `canary_hits=0`, and `PC_CONTROLLED=0`:

```text
LANE27_ALGEBRA_C_SUMMARY [PRE-FIX]: total=8 observed_PC_CONTROLLED_0=8 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 canary_hits=0 canonical_classD_chains=5 raw_cross_boundary_pc_paths=7 intra_domain_pc_paths=1 unassisted_guest_to_dom0=0 chains_with_ge2_cutsets=3
LANE27_ALGEBRA_C_SUMMARY [POST-FIX]: total=8 observed_PC_CONTROLLED_0=8 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 canary_hits=0 canonical_classD_chains=0 raw_cross_boundary_pc_paths=0 intra_domain_pc_paths=0 unassisted_guest_to_dom0=0 chains_with_ge2_cutsets=3
```

---

## 5. Reproduction Commands

```bash
# 1. Full lab cross-check mode (verifies 73/76 advisories & 21 patch files on disk + 8 C builds + AST + pytest):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-27-chain-graph-reachability-solver/tests/run_test.py --require-lab

# 2. Clean-clone standalone mode (zero /srv/qubes-lab dependency):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-27-chain-graph-reachability-solver/tests/run_test.py

# 3. Standalone CLI JSON report:
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-27-chain-graph-reachability-solver/tests/test_chain_graph_solver.py --json
```
