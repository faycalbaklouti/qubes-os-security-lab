# Opposite-Family (`gemini-4-carbon`) Final Wave-1 Verification of `verify-fable-upstream-prs/proposed/`

Independent opposite-family verification of the two Wave-1 `proposed/` patches and upstream issue/PR texts produced by `claude-fable-5-2` in `/srv/qubes-lab/runs/expansion-20261209/verify-fable-upstream-prs/proposed/`, cross-checked against `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-upstream-prs/review.md` and live GitHub `QubesOS/*` refs. All clones, builds, containers, and tests ran strictly inside `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-wave1-final/`.

---

## 1. Sign-Off Verdict & Verified Tree SHAs (`HEAD^{tree}`)

### Overall Verdict
- **BOTH PATCHES (`0001-arch-chroot-lite-keep-pacman-master-key-out-of-the-image.patch` and `A-0001-gui-daemon-keep-WM-managed-windows-non-override-redirect.patch`): APPROVED FOR SIGNING & SUBMISSION.** Both improvements introduced by `claude-fable-5-2` (moving `chattr -R -i` cleanup to `prepare-chroot-base`'s `exit_prepare` trap in `qubes-builder-archlinux`, and trimming the separate `XWithdrawWindow()` hunk from `qubes-gui-daemon` into the 123-insertion Variant A) are **verified superior** to the earlier candidate branches.
- **ISSUE / PR DRAFT TEXTS: 1 APPROVED AS-IS (`item2/issue.md`, 30 lines); 3 REQUIRE MINOR LINE-BUDGET TRIMMING BEFORE POSTING** (`item1/issue.md` is **33 lines** vs `<= 30`; `item1/pr-body.md` is **10 lines** vs `<= 8`; `item2/pr-body.md` is **10 lines** vs `<= 8`). Drop-in trimmed replacements preserving every factual point are staged in `trimmed-texts/`.
- **PRE-PUSH SIGNING GATE:** PGP-sign each commit (`git commit -S --amend --no-edit`) and assert `git rev-parse HEAD^{tree}` still equals the exact verified tree SHA below before pushing to a fork topic branch.

### Exact Verified Git Commit & Tree SHAs

| Component / Variant | Base Ref (`origin/main` / `release4.3`) | Base `HEAD^{tree}` | Patch Applied (`git am --whitespace=error`) | Verified `HEAD^{tree}` |
|---|---|---|---|---|
| `qubes-builder-archlinux` | `02f6d3b47785f9bb79a0ccab7f2cb507cc016f39` | `d433f3e0fab8ab2498062b2d999fc35b3b368c03` | `0001-arch-chroot-lite-keep-pacman-master-key-out-of-the-image.patch` (`+15/-3`) | **`c851f2e5ed42b5483ebac5f05ed0b2f59171114c`** |
| `qubes-gui-daemon` **Variant A** (recommended) | `4d8c2519ec7037d4cf7199404505418d343e401d` | `9db9178073e7d4878beebf8da3e91ecb3ec904c8` | `A-0001-gui-daemon-keep-WM-managed-windows-non-override-redirect.patch` (`+123/-7`) | **`636c6ec514c15f26c4bcded34e4314947be695a1`** |
| `qubes-gui-daemon` **Variant A** on `origin/release4.3` | `0542143e1bafbab52230feb8bed8433d86672ff2` | `7237705285b359ca75838d157d13d9224fbcb585` | `git cherry-pick` of Variant A (`rc=0`, clean) | **`7fc9e6ae681bd184c2f8fd61d594da73e9e883c5`** |
| `qubes-gui-daemon` Variant B (fallback cross-check) | `4d8c2519ec7037d4cf7199404505418d343e401d` | `9db9178073e7d4878beebf8da3e91ecb3ec904c8` | `B-0001-smallest-variant-...patch` (`+68/-2`) | `1fc79b865872bd202fb4e1871d4b918d7e83eda0` |

*(Both `origin/main` commits match live `git ls-remote https://github.com/QubesOS/<repo>.git HEAD` as of 2026-12-09, and all three `HEAD^{tree}` hashes match `verify-fable-upstream-prs/item{1,2}/repo` bit-for-bit.)*

---

## 2. Item 1 Verification: `qubes-builder-archlinux` (`HEAD^{tree}` = `c851f2e5ed42b5483ebac5f05ed0b2f59171114c`)

### 2.1 Patch Application & Static Analysis (`logs/arch-shellcheck.log`)
- Applied cleanly onto a fresh `git clone --no-hardlinks` of `origin/main` (`02f6d3b47785`) via `git am --whitespace=error` (`rc=0`, `3 files changed, 15 insertions(+), 3 deletions(-)`).
- `bash -n prepare-chroot-base template_archlinux/00_prepare.sh template_archlinux/04_install_qubes.sh template_archlinux/arch-chroot-lite`: **`rc=0`**.
- `shellcheck -s bash`: **`0` new warnings or notes**. `prepare-chroot-base` has `0` warnings; `04_install_qubes.sh` retains only the 3 untouched pre-existing `SC2016` info notes (lines 53, 65, 70); `arch-chroot-lite` **eliminates** pre-existing `SC2120` and `SC2119` (retaining only the 2 untouched `SC2174` `mkdir -p -m` warnings).

### 2.2 Real `ext4` + Real `chattr +i` + Real `ramfs` End-to-End Verification (`logs/arch-e2e.log`)
Executed inside a privileged rootful Fedora 44 container with `/work/cache` and `/work/install{1,2,3}` bind-mounted directly on real host `ext4` (`findmnt -no FSTYPE` = `ext4`), using real `/usr/bin/chattr`, `/usr/bin/lsattr`, and `/usr/bin/mount` (zero stubs) on the exact exported tree `c851f2e5ed42b5483ebac5f05ed0b2f59171114c`:

1. **First Full Template Build (`00_prepare.sh` -> `01_install_core.sh` -> `02_install_groups.sh` -> `04_install_qubes.sh` -> `09_cleanup.sh`, `RELEASE=4.3`, `USE_QUBES_REPO_VERSION=4.3`, `USE_QUBES_REPO_TESTING=1`):**
   - Every stage exited **`rc=0`** (**581 packages** installed). During `01_install_core.sh` (`pacstrap /mnt base`), `archlinux-keyring`'s post-install scriptlet emitted `There is no secret key available to sign with` exactly **`1`** time as disclosed in `pr-body.md`.
   - **Host `/etc/pacman.d/gnupg/private-keys-v1.d`:** **`ABSENT`** before and after build (zero build-host pollution).
   - **Secret keys left on disk:** **`0`** in `$INSTALL_DIR/etc/pacman.d/gnupg`, **`0`** in `$CACHE_DIR/bootstrap/etc/pacman.d/gnupg`, and **`0`** raw GnuPG `private-key` S-expression hits.
   - **Immutable flags after Build 1:**
     - `$CACHE_DIR/bootstrap/etc/pacman.d/gnupg/private-keys-v1.d` and `README`: **`--------------e-------`** (`+i` cleared by `prepare-chroot-base`'s `exit_prepare` trap).
     - `$INSTALL_DIR/etc/pacman.d/gnupg/private-keys-v1.d` and `README`: **`----i---------e-------`** (`+i` preserved on the template rootfs).
   - **Booted-template view (read-only lower `$INSTALL_DIR` + throwaway overlay + empty `ramfs` on `/etc/pacman.d/gnupg/private-keys-v1.d` matching `/etc/fstab`):**
     - Qubes R4.3 signing key (`F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0`): **`uid [  full  ] Qubes OS 4.3 Archlinux Packages Signing Key`**; `0` secret keys visible to `gpg`.
     - `pacman -Sy`: **`rc=0`**.
     - Official Arch package (`nano`) PGP verification (`pacman -Sw`) and install (`pacman -S`): **`rc=0`** / **`rc=0`**.
     - Official Qubes R4.3 package (`qubes-vm-qrexec`) PGP verification (`pacman -Sw`) and reinstall (`pacman -S`): **`rc=0`** / **`rc=0`**.
     - Negative control (attacker-signed package in a `SigLevel = Required DatabaseOptional` repo): **rejected (`rc=1`, `installed=NO`)**.
2. **Cached Rebuild (reusing `$CACHE_DIR` into fresh `$INSTALL_DIR_2`):**
   - `00_prepare.sh` (`Bootstrap tarball not newer than bootstrap directory, will use existing!`, `rc=0`) -> `01_install_core.sh` (`rc=0`) -> `02_install_groups.sh` (`rc=0`) -> `04_install_qubes.sh` (`Locally signed 1 key`, `rc=0`) -> `09_cleanup.sh` (`rc=0`).
   - Confirmed `0` secret keys on disk, `$INSTALL_DIR_2/.../private-keys-v1.d` = **`----i---------e-------`**, `$CACHE_DIR/bootstrap/.../private-keys-v1.d` = **`--------------e-------`**.
3. **Bootstrap Refresh (backdated `bootstrap/.extracted` -> unmodified `00_prepare.sh`):**
   - Unmodified `00_prepare.sh` ran `rm -rf "${CACHE_DIR}/bootstrap/"` and re-extracted the bootstrap tarball with **`rc=0`** (`Extracting bootstrap tarball (nuking previous directory)...`), followed by `01_install_core.sh` **`rc=0`**.
4. **Non-Root / Builder Cache Cleanup vs `$INSTALL_DIR` `+i` Retention:**
   - Attempting `rm -rf` on `$INSTALL_DIR/etc/pacman.d/gnupg/private-keys-v1.d` (even as `root`) failed as expected (`rc=1`, `rm: cannot remove '.../README': Operation not permitted`), leaving `----i---------e-------` intact.
   - Unprivileged non-root `builder` (`uid=1000`, **no `sudo`**) `rm -rf` on a `builder`-owned copy of `$CACHE_DIR/bootstrap/etc/pacman.d` succeeded (`rc=0`, `exists=NO`).
   - On the root-extracted `$CACHE_DIR`, raw `rm -rf` without `sudo` encountered only normal `Permission denied` on root-owned files (`'Operation not permitted' count: 0`, identical to `origin/main`), and `qubes-builderv2`'s real `LocalExecutor.cleanup()` run as non-root `builder` (`uid=1000`, `shutil.rmtree` -> `sudo --non-interactive rm -rf -- "$CACHE_DIR"`) **succeeded (`rc=0`, `exists=False`)** — directly fixing the `LocalExecutor.cleanup()` failure present in the earlier `00_prepare.sh`-only hunk while `$INSTALL_DIR/etc/pacman.d/gnupg/private-keys-v1.d` kept `----i---------e-------`.

### 2.3 Commit, Issue & PR Hygiene Check (`proposed/item1-qubes-builder-archlinux/`)
- **Commit subject:** `arch-chroot-lite: keep pacman master key out of the image` — **57 chars** (`<= 60`) -> **PASS**.
- **Commit trailer:** `Related to QubesOS/qubes-issues#XXXXX` + `Co-authored-by:` — **PASS** (`Related to` is preferable to `Fixes` per `qubes-maintainer-review` §0b.6 because merging the builder fix does not replace the already-published R4.3/R4.2 template packages).
- **`issue.md`:**
  - Names R4.3 `templates-community-testing` (`qubes-template-archlinux-4.3.0-202608190001`) and R4.2 `templates-community` (`qubes-template-archlinux-4.2.0-202309141139`): **PASS**.
  - Ends with `Written with AI assistance.`: **PASS**.
  - **Line budget (`<= 30` lines): FAIL (`33` lines; `wc -l = 33`)** -> tightened **29-line** drop-in copy saved at `trimmed-texts/item1-qubes-builder-archlinux/issue.md`.
- **`pr-body.md`:**
  - Ends with `Written with AI assistance.`: **PASS**.
  - **Line budget (`<= 8` lines): FAIL (`10` lines; `wc -l = 10`)** -> tightened **8-line** drop-in copy saved at `trimmed-texts/item1-qubes-builder-archlinux/pr-body.md`.

---

## 3. Item 2 Verification: `qubes-gui-daemon` Variant A (`HEAD^{tree}` = `636c6ec514c15f26c4bcded34e4314947be695a1`)

### 3.1 Patch Application, `-Wall -Wextra -Werror` Builds, 3-Way Merges & `release4.3` Cherry-Pick
- Applied cleanly onto a fresh `git clone --no-hardlinks` of `origin/main` (`4d8c2519ec70`) via `git am --whitespace=error` (`rc=0`, `2 files changed, 123 insertions(+), 7 deletions(-)`).
- **GCC 14.3.1 builds with upstream `Makefile` flags (`-Wall -Wextra -Werror -Werror=missing-prototypes`, `logs/gui-build.log`):**
  - `varA-asan` (`-O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined`): **`rc=0`, `0` warnings**.
  - `varA-o2plain` (`-O2 -g`): **`rc=0`, `0` warnings**.
  - `varA-o2` (Fedora `%{optflags}` `-O2 -D_FORTIFY_SOURCE=3 ...`): **`rc=0`, `0` warnings**.
  - `r43A-asan` & `r43A-o2` (cherry-picked `origin/release4.3` tree `7fc9e6ae681bd184c2f8fd61d594da73e9e883c5`): **`rc=0`, `0` warnings**.
- **3-way merges with active open PRs (`logs/gui-3way-and-r43.log`):**
  - `#190` (`f148728547`), `#191` (`c61820dec9`, touches `xside.c`), `#187` (`78b9fb8662`, touches `xside.c` & `xside.h`), `#182` (`8616ef1c2d`), `#181` (`4c427bd5d9`, touches `xside.c`): **ALL 5 CLEAN** (`git merge-tree --write-tree` exit `0`, real `git apply --3way` in detached worktree `rc=0`, `0` unmerged paths, `0` conflict markers).
- **Cherry-pick onto `origin/release4.3` (`0542143e1baf`):** **CLEAN (`rc=0`)**, `HEAD^{tree}` = **`7fc9e6ae681bd184c2f8fd61d594da73e9e883c5`**.

### 3.2 `Xvfb` + `xfwm4` + `xfwm4-qubes` + `awesome` Test Matrix (`logs/gui-matrix-summary.log`)
Ran 26 isolated container runs (real `qubes-guid` + private `Xvfb :98` + real WM). Across all 23 post-fix runs (Variant A on `main` and on `release4.3`), **`qubes-guid` stayed `running`, `SANITIZER_REPORTS=0`, and `0` violations occurred**:

| Scenario | `xfwm4` 4.18 (`pre` -> `Variant A`) | `xfwm4-qubes` (`pre` -> `Variant A`) | `awesome` 4.3 (`pre` -> `Variant A`) |
|---|---|---|---|
| `s03_map_unmap_or_race.py` (30 trials) | `25/30` -> **`0/30`** (ASan, `-O2`, `r43A`) | `15/30` -> **`0/30`** | **`0/30`** (`unassisted`: **`0/30`**) |
| `s09_iconic.py` (`5 0` & `5 1`, **no `XWithdrawWindow()`**) | `5/5` -> **`0/5`** (`pause=0`, `pause=1`, `r43A`) | **`0/5`** | `5/5` -> **`0/5`** |
| `s05_regression.py` (normal, rapid map/unmap, OR border, transient) | **`6/6` passed** | **`6/6` passed** | **`6/6` passed** |
| `s07_or_after_unmap.py` (managed -> completed unmap -> OR popup) | **`6/6` passed** | **`6/6` passed** | **`6/6` passed** |
| `s08_stale_mapnotify.py` (`5 40` XCB serial padding) | **`0/5`** (`D1=0`) | – | – |
| `s10_reparent_guard.py` (`process_xevent_reparent` guard) | **`PASS`** | – | – |
| `s01_baseline_or_border.py` / `forced-toctou` (10) / `proper-unmap` (10) | **`PASS`** / **`0/10`** / **`0/10`** | – | – |

*Why Variant A works cleanly without `XWithdrawWindow()` on `s09_iconic.py`:* when a minimized window receives `MSG_UNMAP`, `XUnmapWindow()` leaves it framed in `IconicState` (`withdrawn_after_unmap=0`), so `vm_window->local_frame_winid != None` remains true; the following `MSG_MAP(override_redirect=1)` hits `handle_map()`'s `vm_window->map_request_pending || vm_window->local_frame_winid != None` guard and remaps it strictly as a managed non-OR window (`D1=0/5`), avoiding an unrelated `MSG_UNMAP` behavior change in this PR.

### 3.3 Commit, Issue & PR Hygiene Check (`proposed/item2-qubes-gui-daemon/`)
- **Commit subject:** `gui-daemon: keep WM-managed windows non-override-redirect` — **57 chars** (`<= 60`) -> **PASS**.
- **Commit message body:** **29 total lines** (`git log -1 --format=%B`: 1 subject + 1 blank + 27 body/trailer lines; max line width 74 chars; crisp protocol invariant explanation, `Fixes QubesOS/qubes-issues#XXXXX` + `Co-authored-by:`) -> **PASS**. *(Note: `verify-fable-upstream-prs/review.md` informally referred to it as "28 lines"; `wc -l commit-message.txt` is 29.)*
- **`issue.md`:** **30 lines** (`<= 30`), ends with `Written with AI assistance.`, public reproducer link (`https://github.com/faycalbaklouti/qubes-os-security-lab/tree/main/reproducers/trace42-gui-p401`) verified **HTTP 200** -> **PASS AS-IS**.
- **`pr-body.md`:**
  - Ends with `Written with AI assistance.`: **PASS**.
  - **Line budget (`<= 8` lines): FAIL (`10` lines; `wc -l = 10`)** -> tightened **8-line** drop-in copy saved at `trimmed-texts/item2-qubes-gui-daemon/pr-body.md`.

---

## 4. Cross-Check Synthesis vs `verify-carbon-upstream-prs/review.md`

1. **Both code refinements in `verify-fable-upstream-prs/proposed/` improve on the earlier candidate commits** (`4817110f5332` and `6292767e332b`) audited in `verify-carbon-upstream-prs/review.md`: adopt `c851f2e5ed42b5483ebac5f05ed0b2f59171114c` (`qubes-builder-archlinux`) and `636c6ec514c15f26c4bcded34e4314947be695a1` (`qubes-gui-daemon` Variant A).
2. **Channel alignment:** As noted in `verify-fable-upstream-prs/review.md` §4 and confirmed via live HTTP 200 check, Item 2's advisory and reproducer are already public on `qubes-os-security-lab`, and Item 1's key has been inside public community template RPMs since 2023; filing the public `qubes-issues` tickets + PRs directly (with a short courtesy note to `security@qubes-os.org` referencing the tickets, and posting the tested Arch template re-keying commands from `verify-carbon-upstream-prs/proposed/archlinux-pacman-master-key/security-report.md` as the first comment on Item 1's issue once verified on a booted Arch template) is consistent and avoids delaying fixes.

Written with AI assistance.
