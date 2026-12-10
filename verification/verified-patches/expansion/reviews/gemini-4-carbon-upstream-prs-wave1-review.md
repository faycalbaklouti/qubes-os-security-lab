# Independent Qubes OS Maintainer Audit of `upstream-prs/`

Perspective: strict upstream Qubes OS maintainer review (`@marmarek`, `@HW42`, `@fepitre`) against `qubes-maintainer-review` (§0–6), fresh GitHub `main` / `release4.3` / `stable-6.18` refs, and independent container builds & behavioral harnesses executed strictly inside `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-upstream-prs/`.

---

## 1. Executive Verdict & Candidate Matrix

**Overall Wave-1 Verdict:** **TECHNICAL CODE APPROVED; HOLD SUBMISSION UNTIL 5 HYGIENE/TEXT FIXES IN `proposed/` + PGP COMMIT SIGNING ARE APPLIED (AND SEND ITEMS 1 & 2 TO `security@qubes-os.org` FIRST).**

The technical fixes in all three Wave-1 branches are minimal, well-scoped, single-purpose, and passed independent end-to-end verification (including a full unmodified real-ext4 container build of the exact `pr/archlinux-pacman-master-key` commit `4817110f5332` and a second cached `chattr +i` refresh build, removing the last pre-Wave-1 technical gate noted in `PLAN_AND_TRIAGE_MATRIX.md`). However, several strict `qubes-maintainer-review` hygiene gates and one conflict-script bug (`threeway.sh`) need correction before anything goes out:

| # | Wave | Candidate (`pr/<slug>`) | Code / Test Verdict | Policy & Hygiene Findings | Proposed Fix in `proposed/<slug>/` |
|---|---|---|---|---|---|
| 1 | **1** | `qubes-builder-archlinux` / `archlinux-pacman-master-key` (`4817110f5332`) | **PASS** (full real container build + cached `chattr +i` rebuilds; note legacy `prepare-chroot-builder` caveat below) | **BLOCKERS:** (a) Commit subject is **61 chars** (`> 60` limit); (b) `issue.md` is **31 lines** (`> 30` limit); (c) `pr-body.md` is **9 lines** (`> 8` limit) and omits R4.3/R4.2 applicability; (d) `#69` is already stale vs `main` (`ci-check.log` masked this); (e) **Embargo:** email `security@qubes-os.org` before opening public issue/PR. | `0001-*.patch` (53-char subject, identical tree), `issue.md` (29L), `pr-body.md` (8L), `security-report.md` (with tested user remediation) |
| 2 | **1** | `qubes-gui-daemon` / `icccm-withdraw-override-redirect` (`6292767e332b`) | **PASS** (`-Wall -Wextra -Werror` prod + ASan/UBSan; `Xvfb`+`xfwm4`/`awesome` matrix 17/30->0/30 & 5/5->0/5; 0 sanitizer reports) | **FIX BEFORE SUBMIT:** (a) `pr-body.md` is **9 lines** (`> 8` limit); (b) 67-line commit message reads like a development log and should be tightened to ~26 lines of crisp X11 invariants; (c) `#171`/`#159`/`#158` are stale vs `main` (`#190`/`#191`/`#187`/`#181`/`#182`/`#152` merge cleanly); (d) **Embargo:** email `security@qubes-os.org` first. | `0001-*.patch` (26-line body, identical tree), `issue.md` (29L), `pr-body.md` (8L) |
| 3 | **1** | `qubes-core-admin-linux` / `pciback-repeated-hide-pci` (`568e7a91db59`) | **PASS** (11/11 real `dracut-103` cases pass vs 6/11 pre-fix; `#233` & `#166` merge cleanly; `release4.3` clean) | **FIX BEFORE SUBMIT:** `issue.md` line 24 writes bare `#233`, which on `QubesOS/qubes-issues` autolinks to `qubes-issues#233` instead of `QubesOS/qubes-core-admin-linux#233`. | `0001-*.patch` (`Fixes:` trailer, identical tree), `issue.md` (28L, full repo ref), `pr-body.md` (7L) |
| 4 | 2 | `qubes-core-admin` / `pci-option-false-string` (`452b1e8f5164`) | **PASS with minor test gap** (`templates/libvirt/devices/pci.xml` is sole site in repo; `release4.3` clean) | (a) `issue.md` is **31 lines** (`> 30` limit); (b) `issue.md` & commit message claim `"yes"` and `"on"` are tested, but `test_600_libvirt_xml_hvm_pcidev_options` omitted `"yes"` and `"on"`. | `0001-*.patch` (adds `"yes"`/`"on"`, 10/10 pass, `pylint`/`black` clean), `issue.md` (29L), `pr-body.md` (7L) |
| 5 | 2 | `qubes-linux-kernel` / `kernel-xen-netback-mcast` (`f82d5ffaa5d5`) | **PASS** (RCU + `spin_lock_bh` sound; builds `CONFIG_WERROR=y` on 7.3.7 & 6.18.66; `stable-6.18` clean) | `kernel.spec.in` inserts `Patch71:` between `Patch27:` and `Patch30:`, breaking ascending numerical order (`%autopatch -p1` applies by number, not file line). Numbering it `Patch28:` keeps ascending order and 0 conflicts with `#1304`/`#1161`/`#1102`. Needs real-name `Signed-off-by:` for `netdev`/`xen-devel`. | `0001-*.patch` (`Patch28:` in `kernel.spec.in`) |
| 6 | 2 | `qubes-notification-proxy` / `notification-category-panic` (`1cb9af63c269`) | **PASS** (matches sibling `DBusError` arm; `-D warnings` & D-Bus harness pass; `release4.3` clean) | (a) `issue.md` is **32 lines** (`> 30` limit); (b) `pr-body.md` notes `release4.3` cherry-pick without explicitly stating `R4.3 is affected`. | `issue.md` (28L), `pr-body.md` (7L) |
| 7 | 3 | `qubes-linux-kernel` / `kernel-xen-blkback-uaf` (`d73a9409a1a0`) | **PASS** (`get_device`/`put_device` balanced across probe fail, delayed RCU IRQ free, and `rebind_evtchn_irq`; `stable-6.18` clean) | Same `kernel.spec.in` ordering issue: `Patch70:` is placed between `Patch5:` and `Patch12:`. Renumbering to `Patch6:` preserves ascending order and 0 conflicts. Touching core `drivers/xen/events/events_base.c` warrants `xen-devel` review first (with real-name `Signed-off-by:`). | `0001-*.patch` (`Patch6:` in `kernel.spec.in`) |
| 8 | 3 | `qubes-vmm-xen` / `xen-ioreq-legacy-gfn-uaf` (`577308f2dd06`) | **PASS** (`get_gfn_query` + recursive `gfn_lock` in `p2m_remove_page` + `p2m_removed` tracking verified on Xen 4.22.0) | **EMBARGO GATE:** Hypervisor memory-safety bug reachable from a device-model stubdomain (`sys-usb-dm`). Send to **`security@xenproject.org`** (not public `xen-devel`, and **do not** open a public GitHub draft PR on `QubesOS/qubes-vmm-xen` until Xen's security team responds / embargo lifts). | Existing `issue.md` / `pr-body.md` pass line budgets (7L / 7L) |
| 9 | 3 | `qubes-fwupd` / `fwupd-heads-whonix` (`134c0059d193`) | **PASS** (patch 0012 applies cleanly to fwupd 2.0.16; pre-fail/post-pass unit test; `release4.3` clean) | `pr-body.md` (7L) omits R4.3 applicability and `release4.3` cherry-pick status. Rightly deferred to Wave 3 since LVFS publishes no Heads updates today. | `pr-body.md` (7L with R4.3 statement) |

**Mandatory pre-push step for all 9 branches:** None of the commits is PGP-signed yet (`%G? = N`). Every commit pushed to a `QubesOS/*` PR must be signed (`git commit -S --amend --no-edit`) with an OpenPGP key uploaded to `hkps://keyserver.ubuntu.com` and GitHub (`policy/qubesos/code-signing`), and `git diff <tested-tree> HEAD` verified empty before pushing to a fork topic branch (never fork `main`).

---

## 2. Deep Audit: Wave-1 Item 1 (`qubes-builder-archlinux` / `pr/archlinux-pacman-master-key`)

### 2.1 Independent Real Container Build of Exact Commit `4817110f5332c8861663c5bc77f0aaedf7ffb768`

`PLAN_AND_TRIAGE_MATRIX.md` noted that the earlier end-to-end build had used a larger lane patch rather than the exact 16-insertion/3-deletion candidate branch. We executed a **100% real privileged Fedora 44 container build** on real `ext4` (real kernel `chattr +i` / `chattr -R -i` and real kernel `ramfs` mounts — zero stubbed `mount` or `chattr` binaries) using the **exact unmodified scripts** of commit `4817110f5332c8861663c5bc77f0aaedf7ffb768` (`arch-work/logs/real-container-e2e-complete.log`, `arch-work/logs/real-container-e2e-part2.log`, `arch-work/logs/real-chattr-refresh-and-pkg-sig.log`):

1. **Full End-to-End Template Build (Build 1):**
   - `template_archlinux/00_prepare.sh`: `rc=0` (verified `archlinux-bootstrap-2026.12.01-x86_64.tar.zst` PGP signature against `keys/archlinux-master-keys.asc` and extracted bootstrap).
   - `template_archlinux/01_install_core.sh` -> `prepare-chroot-base`: `rc=0` (initialized ephemeral bootstrap keyring in `ramfs`, ran `pacstrap /mnt base` installing 137 Arch packages).
     - Build host `/etc/pacman.d`: **absent** (`NO-CLEAN`; pre-fix `origin/main` created `/etc/pacman.d/gnupg/private-keys-v1.d` on the build host).
     - `lsattr -d` on `$CACHE_DIR/bootstrap/etc/pacman.d/gnupg/private-keys-v1.d`: `----i---------e-------` (real `ext4` immutable flag).
     - Secret keys on disk in `$CACHE_DIR/bootstrap` and `$INSTALL_DIR`: **`0`**.
   - **Entire unmodified `template_archlinux/04_install_qubes.sh`** (`USE_QUBES_REPO_VERSION=4.3`): `rc=0`!
     - Single-call `arch-chroot-lite` `pacman-key --init && pacman-key --add /proc/self/fd/0 && pacman-key --lsign-key "$1"` succeeded (`Locally signed 1 key`).
     - Downloaded, PGP-verified, and installed all **284 packages** across `qubes-vm-dependencies` (`4.3.9-1`), `qubes-notification-agent` (`1.1.2-1`), `qubes-vm-recommended` (`4.3.9-1`), and `qubes-vm-repo` (`4.3.9-1`), including `qubes-vm-core 4.3.48-1`, `qubes-vm-gui 4.3.21-1`, and `qubes-vm-qrexec 4.3.15-1`, generated `/etc/fstab` (with the `ramfs` entry for `private-keys-v1.d`), and ran `locale-gen`.
   - **Entire unmodified `template_archlinux/09_cleanup.sh`**: `rc=0`.
2. **Post-Build Cryptographic & On-Disk Verification on Finished `$INSTALL_DIR`:**
   - **Secret keys left on disk:** **`0`** (`INSTALL_DIR=0`, `BOOTSTRAP=0`, `HOST=0`). `$INSTALL_DIR/etc/pacman.d/gnupg/private-keys-v1.d` contains only `README` (1668 bytes) and carries real `ext4` attribute `----i---------e-------`.
   - **Qubes R4.3 repository key trust:**
     ```text
     pub   ed25519 2024-04-17 [SC]
           F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0
     uid           [  full  ] Qubes OS 4.3 Archlinux Packages Signing Key
     ```
   - **Package PGP verification (`SigLevel = Required DatabaseOptional`):**
     - Official Arch package (`which-2.25-1-x86_64.pkg.tar.zst`) download + PGP check + install: **`rc=0`**.
     - Official Qubes R4.3 package (`qubes-vm-qrexec-4.3.15-1-x86_64.pkg.tar.zst`) download + PGP check + reinstall: **`rc=0`**.
     - Forged package (`rogue-pkg-1.0-1-any.pkg.tar.zst`) signed by an attacker Ed25519 key in a local repo (`SigLevel = Required DatabaseOptional`): **rejected (`rc=1`, `error: required key missing from keyring`, marker file not installed)**.
3. **Second Cached Builds (`chattr +i` Handling on Real `ext4`):**
   - **Build 2A (second template build reusing cached `+i` `$CACHE_DIR/bootstrap` when tarball is unchanged):** `00_prepare.sh` (`will use existing!`) + `01_install_core.sh` into a second `$INSTALL_DIR` succeeded with **`rc=0`** and **`0`** secret keys on disk.
   - **Build 2B (cached build when a newer bootstrap tarball arrives while `$CACHE_DIR/bootstrap/.../private-keys-v1.d` has real `ext4` `chattr +i`):**
     - Pre-fix `origin/main` `00_prepare.sh`: **FAILED (`rc=1`)** with `rm: cannot remove '.../bootstrap/etc/pacman.d/gnupg/private-keys-v1.d/README': Operation not permitted`.
     - Candidate `00_prepare.sh`: **PASSED (`rc=0`)** — cleared `chattr -R -i -- "$old_key_dir"`, removed old `bootstrap/`, and extracted a clean bootstrap directory.

### 2.2 Technical Caveats & 3-Way Merge vs `#69`

1. **3-way merge vs `QubesOS/qubes-builder-archlinux#69` (`ce2e5fffb9`, opened June 2023):**
   - `ci-check.log` and `PLAN_AND_TRIAGE_MATRIX.md` state `#69 merges cleanly`, which is slightly inaccurate: `#69` **already conflicts with `origin/main`** (`git merge-tree --write-tree origin/main pr69` exits `rc=1` due to 2024–2025 changes in lines 24–65 of `04_install_qubes.sh`). `threeway.sh` missed this because `git apply --3way --check` exits `0` even when writing conflict markers, and an earlier run lost `git merge-tree`'s exit status in a pipe.
   - Importantly, `#69`'s hunks in `04_install_qubes.sh` (lines 24–61) are **completely disjoint** from our hunk (lines 95–103). Once `#69` is rebased onto `origin/main`, our commit applies cleanly with zero conflict.
2. **`shellcheck -s bash` & `bash -n`:**
   - `bash -n`: **OK** on all three touched scripts (`00_prepare.sh`, `04_install_qubes.sh`, `arch-chroot-lite`).
   - `shellcheck -s bash`: **0 new warnings or notes.** `00_prepare.sh` has 0 warnings; `04_install_qubes.sh` retains only the 3 pre-existing untouched `SC2016` notes (lines 53, 65, 70); `arch-chroot-lite` **eliminates** `SC2120` (`setup_volatile_secret_key_dir references arguments, but none are ever passed`) and `SC2119` (retaining only the 2 pre-existing `SC2174` `mkdir -p -m` warnings).
3. **Minor non-blocking maintainer observations:**
   - **Legacy `prepare-chroot-builder` (`qubes-builder` v1 only, not used by R4.2/R4.3 `qubes-builderv2`):** In `qubes-builderv2`, Arch package builds use `chroot_archlinux` (`devtools`), so `$CACHE_DIR/bootstrap` is only used by template builds. In legacy `qubes-builder` v1 (`Makefile.archlinux`), if a template build runs first (setting `chattr +i` and `mode 0000` on `$CACHE_DIR/bootstrap/etc/pacman.d/gnupg/private-keys-v1.d` with 0 keys on disk) and `prepare-chroot-builder` (`SKIP_VOLATILE_SECRET_KEY_DIR=true`) subsequently shares the same `$CACHE_DIR`, `pacman-key --init` fails with `gpg: agent_genkey failed: Operation not permitted` (`rc=1`). Not a blocker for R4.2/R4.3, since `qubes-builder` v1 is EOL; if desired later, `setup_volatile_secret_key_dir()` could `chattr -R -i` and `chmod 0700` when `SKIP_VOLATILE_SECRET_KEY_DIR=true`.
   - **Harmless `pacstrap` post-install message:** During `prepare-chroot-base`'s `pacstrap /mnt base`, `archlinux-keyring`'s post-install scriptlet logs `==> ERROR: There is no secret key available to sign with.` because `/mnt` has no secret key during `pacstrap`. `pacstrap` already copied `BOOTSTRAP_DIR`'s populated `pubring.gpg`/`trustdb.gpg` and exits `0`, and `04_install_qubes.sh` subsequently runs `pacman-key --init` + `--add` + `--lsign-key` in `ramfs`.

### 2.3 Required Fixes Before Submission (Saved in `proposed/archlinux-pacman-master-key/`)

- Shorten commit subject from **61 chars** to **53 chars**: `arch-chroot-lite: keep pacman master key out of image`.
- Use `proposed/archlinux-pacman-master-key/security-report.md` when contacting **`security@qubes-os.org` first** (includes the tested `mount --bind / /mnt/r` check and tested `shred` + `pacman-key --populate archlinux qubesos-vm` remediation for already-installed R4.3/R4.2 templates).
- When authorized to open the public issue & PR, use `proposed/archlinux-pacman-master-key/issue.md` (**29 lines**, down from 31) and `proposed/archlinux-pacman-master-key/pr-body.md` (**8 lines**, down from 9, explicitly stating that both R4.3 and R4.2 templates build from `main` and are affected, and reporting the exact-branch container build).

---

## 3. Deep Audit: Wave-1 Item 2 (`qubes-gui-daemon` / `pr/icccm-withdraw-override-redirect`)

### 3.1 Build, Sanitizer & `Xvfb` + `xfwm4` / `awesome` Matrix Verification

Independently built `origin/main` (`4d8c2519ec70`) and `pr/icccm-withdraw-override-redirect` (`6292767e332b`) on Fedora 41 (`gcc 14.3.1`) with upstream `Makefile` flags (`-Wall -Wextra -Werror -Werror=missing-prototypes`) in both hardened production (`-O2 -D_FORTIFY_SOURCE=3`) and sanitizer (`-O1 -g -fsanitize=address,undefined`) configurations:

- **Compiler warnings / errors:** **`0`** across all 4 builds (`pre-prod`, `pre-asan`, `post-prod`, `post-asan`).
- **Independent `Xvfb` + real `qubes-guid` test matrix (`gui-work/logs/`):**
  - `s03_map_unmap_or_race.py` (30 trials, `xfwm4 4.18.0`): **17/30 decoration-cover violations pre-fix -> 0/30 post-fix (ASan+UBSan) and 0/30 post-fix (prod)**; `SANITIZER_REPORTS=0`.
  - `s09_iconic.py` (5 trials, `IconicState` minimize -> `MSG_UNMAP` -> `MSG_MAP(OR=1)`): **5/5 violations (`withdrawn_after_unmap=0`) pre-fix -> 0/5 violations (`withdrawn_after_unmap=5`) post-fix** on both `xfwm4 4.18.0` and `awesome 4.3`; `SANITIZER_REPORTS=0`.
  - `s05_regression.py` (`xfwm4`, normal managed map, rapid unmap/map, OR popup border `784/784`, managed->OR after completed unmap, `WM_TRANSIENT_FOR`, race+`MAP(OR=0)`+`UNMAP`): **6/6 PASS** pre and post; `SANITIZER_REPORTS=0`.
  - `s07_or_after_unmap.py` (legitimate managed -> unmap -> OR reuse across 0/20 cycles and 0.4s/1.0s/2.0s waits): **6/6 PASS** on both `xfwm4` and `awesome`; `SANITIZER_REPORTS=0`.
  - `s08_stale_mapnotify.py` (XCB request serial padding + stale `MapNotify` filtering): **5/5 PASS (`D1=0`)**; `SANITIZER_REPORTS=0`.
  - `s10_reparent_guard.py` (`process_xevent_reparent` defense-in-depth clearing `override_redirect` when reparented into a WM frame): **PASS** (`before=1 -> after_reparent_into_frame=0`); `SANITIZER_REPORTS=0`.

### 3.2 3-Way Merge Audit & C State-Machine Review

- **Open PR 3-way merges:**
  - `#190` (`f148728547`), `#191` (`c61820dec9`), `#187` (`78b9fb8662`), `#181` (`4c427bd5d9`), `#182` (`8616ef1c2d`), and `#152` (`5c6b39e06e`): **100% CLEAN** (`pr_into_main_rc=0`, `merge_tree_rc=0`, `apply_3way_rc=0`).
  - Older open PRs `#171`, `#159`, and `#158` already conflict with `origin/main` on their own (`pr_into_main_rc=1`); `PLAN_AND_TRIAGE_MATRIX.md` should not claim those three stale PRs merge cleanly.
  - **`origin/release4.3` (`0542143e1b`) cherry-pick:** **CLEAN (`rc=0`)**.
- **C code & X11 invariant review (`gui-daemon/xside.c`, `gui-daemon/xside.h`):**
  - `XNextRequest(g->display)` (rather than the `NextRequest` macro) accurately tracks sequence numbers across mixed Xlib and XCB (`xcb_shm_put_image`) calls, and `(long)(ev->serial - vm_window->map_request_serial) >= 0` handles 32-bit/64-bit serial wrap-around cleanly.
  - Updating `vm_window->map_request_serial = attr_serial` (recorded immediately before `XGetWindowAttributes()` observed `IsUnmapped`) prevents `map_request_pending` from wedging if the WM maps the window for an earlier `MapRequest` between `XGetWindowAttributes()` and `XMapWindow()`.
  - Whenever `vm_window->map_request_pending || vm_window->local_frame_winid != None` holds at `handle_map()`, `vm_window->override_redirect` is provably `0` (`process_xevent_reparent` clears `override_redirect` whenever `local_frame_winid` becomes non-zero, and `map_vm_window` sets `map_request_pending` only when `!vm_window->override_redirect`).
  - `window_parent_is_root()` fails closed (`false`) if `XQueryTree()` fails, frees `children` whenever non-NULL, and `x11_error_handler()` ignores `BadWindow` for `X_QueryTree` on non-root windows identically to `X_GetWindowAttributes`.

### 3.3 Required Fixes Before Submission (Saved in `proposed/icccm-withdraw-override-redirect/`)

- **Embargo:** Because GUI window-identity spoofing falls within the Qubes OS security threat model, report to **`security@qubes-os.org` first** (attaching the patch and offering the `Xvfb` scenarios) before filing a public issue or PR.
- Replace `pr-body.md` (**9 lines** -> **8 lines**) with `proposed/icccm-withdraw-override-redirect/pr-body.md`.
- Replace the 67-line commit message body (which narrates intermediate debugging history) with the crisp 26-line protocol summary in `proposed/icccm-withdraw-override-redirect/0001-gui-daemon-keep-WM-managed-windows-non-override-redi.patch` (tree verified identical to `6292767e332b`).

---

## 4. Deep Audit: Wave-1 Item 3 (`qubes-core-admin-linux` / `pr/pciback-repeated-hide-pci`)

### 4.1 3-Way Merge, `dracut-103` Behavioral Matrix & `shellcheck`

- **Open PR 3-way merges & `release4.3` cherry-pick:**
  - `#233` (`fbf89b6c31`, `dracut: quarantine PCI devices hidden from dom0`) and `#166` (`8d9e5729ed`): **100% CLEAN** (`pr_into_main_rc=0`, `merge_tree_rc=0`, `apply_3way_rc=0`, `bash -n` OK, 0 new `shellcheck` messages on merged result). `#79`, `#203`, `#236` also merge cleanly (`#90` on `qubes-dom0-update` is stale vs `origin/main`, while `git apply --3way` of our patch onto `#90` succeeds with `rc=0`).
  - **`origin/release4.3` (`261db2ec53`) cherry-pick:** **CLEAN (`rc=0`)**.
- **Expanded 11-case real `dracut-103` (`dracut-lib.sh` + `dracut-getarg`/`dracut-getargs`, sourced like `source_hook cmdline`) test matrix (`pciback-work/matrix-*.log`):**
  - Pre-fix (`origin/main`): **6/11 PASS** — fails on two `rd.qubes.hide_pci=` args, three mixed single/comma-separated args, 4-digit segment SBDF + underscore path across two args, valued `rd.qubes.hide_pci=03:00.0` followed by bare `rd.qubes.hide_pci`, and zero auto-hidden NICs + two `rd.qubes.hide_pci=` args.
  - Post-fix (`pr/pciback-repeated-hide-pci`): **11/11 PASS** — all repeated, comma-separated, 4-digit segment (`0000:03:00.0` + `0000_04_00.0`), bare flag (`rd.qubes.hide_pci`), empty value (`rd.qubes.hide_pci=`), and zero-NIC cases succeed with `exit=0`.
  - Note on `dracut-103` C helper quirk: in dracut 103's `src/util/util.c`, even `dracut-getargs rd.qubes.hide_pci=` prints `rd.qubes.hide_pci` when a bare `rd.qubes.hide_pci` flag is on `/proc/cmdline` (`*search_value = 0` mutates `argv[1]`). Piping `getargs rd.qubes.hide_pci | grep -vxF rd.qubes.hide_pci` handles both dracut 103 and older pure-shell dracut (`inst grep` is already in `module-setup.sh` line 13).
  - **5-digit Intel VMD segments rightly excluded:** In Linux 7.3.7 / 6.18.66 `drivers/xen/xen-pciback/pci_stub.c:1168`, `pcistub_device_id_add()` explicitly rejects `domain < 0 || domain > 0xffff` with `-EINVAL`. Leave 5-digit VMD segments out.
- **`bash -n` & `shellcheck -s bash`:** `bash -n` OK; `shellcheck` reports only the single pre-existing `SC1091` info on `. /lib/dracut-lib.sh`.

### 4.2 Required Fix Before Submission (Saved in `proposed/pciback-repeated-hide-pci/`)

- In `candidates/pciback-repeated-hide-pci/issue.md` line 24, bare `#233` will autolink on `QubesOS/qubes-issues` to `QubesOS/qubes-issues#233` instead of `QubesOS/qubes-core-admin-linux#233`. Use `proposed/pciback-repeated-hide-pci/issue.md` (**28 lines**), which spells out `QubesOS/qubes-core-admin-linux#233`.

---

## 5. Policy & Hygiene Gate (`qubes-maintainer-review` §0–6) & Tooling Audit

### 5.1 Hygiene Checklist Across All 9 Candidates

- **Freshness:** All 9 branches are based on the current `HEAD` of `QubesOS/<repo>` `main` (re-verified live via `git ls-remote`).
- **Secrets, AWS IPs/IDs, lab paths & internal audit IDs:** **0 hits** across all 9 `issue.md`, `pr-body.md`, commit messages, diffs, and `PLAN_AND_TRIAGE_MATRIX.md`.
- **Mandatory AI disclosure (`Written with AI assistance.`):** Present as the final line of all 9 `issue.md` and all 9 `pr-body.md` drafts.
- **Violations caught and corrected in `proposed/`:**
  1. **Commit subject > 60 chars:** `archlinux-pacman-master-key` was **61 chars** -> fixed to **53 chars**. (All other 8 subjects are 45–58 chars.)
  2. **`issue.md` > 30 lines:** `archlinux-pacman-master-key` (31L -> 29L), `pci-option-false-string` (31L -> 29L), `notification-category-panic` (32L -> 28L).
  3. **`issue.md` cross-repo bare `#NNN` autolink bug:** `pciback-repeated-hide-pci` (`#233` -> `QubesOS/qubes-core-admin-linux#233`). (In `kernel-xen-blkback-uaf`, `kernel-xen-netback-mcast`, and `xen-ioreq-legacy-gfn-uaf`, `issue.md` is an operator note + 1-paragraph comment draft for `qubes-issues#11315`/`#11328`/`#11325`; post only lines 5–7 as the comment.)
  4. **`pr-body.md` > 8 lines:** `archlinux-pacman-master-key` (9L -> 8L) and `icccm-withdraw-override-redirect` (9L -> 8L).
  5. **`pr-body.md` missing R4.3 applicability / cherry-pick status:** Added to `archlinux-pacman-master-key/pr-body.md`, `fwupd-heads-whonix/pr-body.md`, and `notification-category-panic/pr-body.md`.
  6. **Commit `Fixes` trailer:** Existing commits write `Fixes QubesOS/qubes-issues#...` (no colon, which `@marmarek` also uses and GitHub parses); all patches in `proposed/` standardize on `Fixes: QubesOS/qubes-issues#...` in commit trailers and `Fixes QubesOS/qubes-issues#...` in `pr-body.md`.

### 5.2 Bug in `upstream-prs/threeway.sh`

`threeway.sh` contains two bugs that caused `ci-check.log` and `PLAN_AND_TRIAGE_MATRIX.md` to label stale upstream PRs (`qubes-builder-archlinux#69`, `qubes-gui-daemon#171`/`#159`/`#158`, `qubes-core-admin-linux#90`) as `merge-tree CLEAN`:
1. When invoked under `/bin/sh` (or before `PIPESTATUS[0]` was added), `t1=$(git merge-tree --write-tree "$base" "$r" 2>/dev/null | head -1)` masked `git merge-tree`'s exit code `1` while capturing the conflicted tree hash printed on stdout line 1.
2. `git apply --3way --check` returns `0` even when a 3-way fallback produces conflict markers (`Applied patch to '...' with conflicts.`). Always check `git merge-tree --write-tree` exit status without a pipe (or under `bash` with `set -o pipefail` without `head -1`) and check `git diff --diff-filter=U`.

---

## 6. Sanity Check of Queued Wave-2 / Wave-3 Candidates & `PLAN_AND_TRIAGE_MATRIX.md`

- **Pacing & Wave ordering (`qubes-maintainer-review` §0b.2):** Sound. With 15 open PRs and 10 open `qubes-issues` already awaiting maintainer review, capping Wave 1 at 3 items (2 private `security@qubes-os.org` reports + 1 small public PR in `qubes-core-admin-linux` where 0 PRs are open from this account) and deferring `qubes-fwupd` to Wave 3 respects maintainer capacity.
- **Section 4 ("Deliberately not prepared"):** Every exclusion (`qubes-manager` firewall dialog edge cases, `pdf-converter` `--password`, `qubes-builderv2` unused quorum>=2, `double-buffer.c` zero-length `memcpy`, notification vendor-category policy, 5-digit VMD retraction, and third-party source-only findings) aligns with `@marmarek` and `@HW42` review history.
- **Wave-2 / Wave-3 branch-specific notes:**
  - **Item 4 (`pci-option-false-string`):** `templates/libvirt/devices/pci.xml` is the sole place in `qubes-core-admin` evaluating `no-strict-reset` / `permissive`. Use `proposed/pci-option-false-string/` so `"yes"` and `"on"` are actually covered in `test_600_libvirt_xml_hvm_pcidev_options` (verified: 10/10 pass, `pylint` `rc=0`, `black -l 80` clean). Note for a separate future ticket: `qubes-mgmt-salt-dom0-qvm/_modules/ext_module_qvm.py` lines 888 & 959 also evaluate `assignment.options.get('no-strict-reset', False)` for Python truthiness.
  - **Item 5 (`kernel-xen-netback-mcast`) & Item 7 (`kernel-xen-blkback-uaf`):** Both patches build cleanly with `CONFIG_WERROR=y` (0 new `W=1` warnings) on Linux 7.3.7 + Qubes `main` patches and Linux 6.18.66 + Qubes `stable-6.18` patches, and cherry-pick cleanly onto `origin/stable-6.18`. Use `proposed/kernel-xen-netback-mcast/` (`Patch28:`) and `proposed/kernel-xen-blkback-uaf/` (`Patch6:`) so `kernel.spec.in` stays in ascending numerical order matching `%autopatch -p1`. Add a real-name `Signed-off-by:` inside the inner `.patch` before sending to `netdev` / `xen-devel` / `linux-block`.
  - **Item 6 (`notification-category-panic`):** `src/bin/notification-proxy-client.rs` matches the sibling `ReplyMessage::DBusError` arm verbatim and cherry-picks cleanly onto `origin/release4.3`. Use `proposed/notification-category-panic/{issue.md,pr-body.md}`.
  - **Item 8 (`xen-ioreq-legacy-gfn-uaf`):** Locking and page-state checks in `0520-x86-hvm-ioreq-do-not-re-insert-a-freed-legacy-ioreq-page.patch` are sound on Xen 4.22.0 and 4.19.6 (`gfn_lock` is recursive in x86 `p2m.c`, `iorp->p2m_removed` prevents re-inserting pages that were never removed, and `!s->enabled` blocks late legacy GFN mapping). **Critical disclosure rule:** contact **`security@xenproject.org`** first; do **not** send to public `xen-devel` or open a public draft PR on `QubesOS/qubes-vmm-xen` until the Xen Security Team determines XSA embargo handling. As noted in `pr-body.md`, `release4.3` (`xen.spec.in`) requires a manual context adjustment rather than a verbatim `git cherry-pick`.
  - **Item 9 (`fwupd-heads-whonix`):** Code and unit test are clean and cherry-pick cleanly onto `origin/release4.3`; use `proposed/fwupd-heads-whonix/pr-body.md` so R4.3 applicability is stated explicitly.

---

## 7. Files Written in `verify-carbon-upstream-prs/`

- `review.md` — this maintainer audit report
- `proposed/archlinux-pacman-master-key/{0001-arch-chroot-lite-keep-pacman-master-key-out-of-image.patch,issue.md,pr-body.md,security-report.md}`
- `proposed/icccm-withdraw-override-redirect/{0001-gui-daemon-keep-WM-managed-windows-non-override-redi.patch,issue.md,pr-body.md}`
- `proposed/pciback-repeated-hide-pci/{0001-dracut-honour-repeated-rd.qubes.hide_pci-options.patch,issue.md,pr-body.md}`
- `proposed/pci-option-false-string/{0001-pci-do-not-enable-no-strict-reset-permissive-for-Fal.patch,issue.md,pr-body.md}`
- `proposed/kernel-xen-netback-mcast/0001-xen-netback-serialize-multicast-list-updates.patch`
- `proposed/notification-category-panic/{issue.md,pr-body.md}`
- `proposed/kernel-xen-blkback-uaf/0001-xen-blkback-keep-xenbus-device-until-IRQs-are-unboun.patch`
- `proposed/fwupd-heads-whonix/pr-body.md`
- `arch-work/logs/`, `gui-work/logs/`, `pciback-work/matrix-*.log` — verbatim verification logs
