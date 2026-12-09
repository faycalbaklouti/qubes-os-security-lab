# Round-2 review of lane E4 ("qubes-extra"): 12 patches, `SUMMARY.md` and the Arch template remediation

- Reviewer: anthropic/claude-fable-5-2 (software QA and regression review). Date: 2026-12-09.
- Reviewed, read-only: `/srv/qubes-lab/runs/expansion-20261209/lane-e4-round2/`. A copy is in `snapshot/`. All 62 entries of
  its `SHA256SUMS.txt` and all 12 entries of `patches/SHA256SUMS.txt` match, before and after my work.
- Compared with: my Round-1 review, `/srv/qubes-lab/runs/expansion-20261209/verify-fable-e4/review.md`.
- Work area: `/srv/qubes-lab/runs/expansion-20261209/verify-fable-e4-r2/`. Paths in this file are relative to it unless
  they start with `/`.
- Method for each patch: a fresh `git clone --no-hardlinks` of upstream's default branch from GitHub, `git am
  --whitespace=error`, the lane's tests on the upstream tree and on the patched tree, upstream's own linters and tests,
  then tests of my own that try to break the patch. Where a change is needed I applied it and tested that tree again.
- Three trees are named throughout: **pre** = upstream HEAD, **post** = upstream + lane patch, **alt** = post + the
  fixup given in this file.

## Result

| # | Patch | Round 1 | Round 2 | Round-1 defects fixed | Still needed |
|---|---|---|---|---|---|
| 1 | `qubes-builder-archlinux` | NEEDS-CHANGE | **PASS** | 3 of 3 | Nothing in the patch. The end-user remediation text in `SUMMARY.md` needs additions (section 1b). |
| 2 | `qubes-builderv2` | NEEDS-CHANGE | **NEEDS-CHANGE** | 3 of 3 | New in Round 2: host-side git protection has two gaps and one regression. 12 changed lines close them. |
| 3 | `qvm-create-windows-qube` | NEEDS-CHANGE | **PASS** | 3 of 3 | Nothing. |
| 4 | `qubes-builderv2-github` | NEEDS-CHANGE | **NEEDS-CHANGE** | 2 of 2 | New in Round 2: one gap in the host-side git protection. 4 added lines close it. |
| 5 | `qubes-virtgpu-host` | NEEDS-CHANGE | **PASS** | 1 of 1 | Nothing. |
| 6 | `qubes-gui-rust` | NEEDS-CHANGE | **PASS** | 1 of 1 | Nothing. |
| 7 | `qubes-core-vchan-socket` | NEEDS-CHANGE | **NEEDS-CHANGE** | 1 of 1 | The new code loses data in a case the lane did not test. 5 changed lines fix it. |
| 8 | `qubes-pecheck` | PASS | **PASS** | byte-identical patch | Nothing. |
| 9 | `qubes-linux-template-builder` | NEEDS-CHANGE | **PASS** | 2 of 2 | Nothing. |
| 10 | `qubes-python-hid` | NEEDS-CHANGE | **PASS** | 1 of 1 | Nothing. |
| 11 | `panic_report` | PASS | **PASS** | byte-identical patch | Nothing. |
| 12 | `qubes-mgmt-salt-base-overrides` | PASS | **PASS** | byte-identical patch | Nothing. |

**9 of 12 PASS. 3 of 12 NEEDS-CHANGE**, with 21 changed lines in total. No patch is refuted or has to be withdrawn.
Every Round-1 defect is fixed. The three open items are all in code that is new in Round 2.

The exact diffs are in sections 2, 4 and 7 and in `fixups/`. For the three patches I also assembled the lane commit and
the fixup into one commit: `combined/<repo>.patch` (same author, date, message and single `Co-authored-by` trailer; `git
am --whitespace=error` on a fresh clone gives exactly the tree I tested; see `logs/80-fixups-and-combined-patches.log`).

## Five things to know first

1. **The two fixups from `verify-fable-v3-unified` are not in `lane-e4-round2` and are needed there too.** I checked this
   three ways: the fixups do not reverse-apply to the lane-e4-round2 trees, they apply forward with their content
   unchanged (the github one 18 lines further down, see section 4), and my own test matrix shows the gaps on the
   lane-e4-round2 patches and shows them closed with the fixups (`logs/03-v3-fixups-vs-lane-e4-r2.log`, sections 2
   and 4).
2. **The vchan patch loses data again, in a different case.** When the other side closes while it still has unread data
   of its own, the patched library reports "disconnected" at once: 95,904 of 100,000 bytes are lost. Upstream delivers
   all of them. The lane's tests only cover a peer that has read everything (section 7).
3. **The Arch builder patch now works from start to finish as real root.** I ran upstream's and the patched build steps
   in a throw-away virtual machine with real `chattr`, real `mount` and a real ext4 image. Upstream: 1 secret key file
   in the packaged template image. Patched: 0, and every step exits 0 (section 1a).
4. **The end-user remediation steps work as written on the booted r4.3 template image.** Before: pacman installs a
   package signed with the key from the published image and runs its install script as root. After: the same package is
   refused, across two reboots and a full upgrade of 335 packages, and official Arch and Qubes packages still verify. This
   was a boot under plain KVM, not under Qubes (section 1b).
5. **The remediation text needs five additions.** It hides a failure of the one step that keeps a new key off the
   disk, and it does not say that later keyring upgrades print an error. In lab boots of the published 4.2 image (KVM,
   not Qubes) the RAM disk over the key directory was mounted in only 3 of 11 boots; I found the cause in the image's
   own files, but whether it happens under Qubes is not tested (section 1b, with replacement text).

## Formal checks, all 12 patches

| Check | Result | Log |
|---|---|---|
| Base of each patch equals upstream's default branch today (12 fresh GitHub clones) | 12 of 12 | `logs/01-clone-upstream.log` |
| `git am --whitespace=error` on a fresh `--no-hardlinks` clone of `origin/HEAD` | exit 0, 12 of 12 | `logs/02-git-am.log` |
| Exactly one commit per patch file, `git diff --check` clean | 12 of 12 | same |
| `Author: faycalbaklouti <faycalbaklouti@users.noreply.github.com>` | 12 of 12 | same |
| Exactly one `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` trailer, no other trailer | 12 of 12 | same |
| `SHA256SUMS.txt` (62 files) and `patches/SHA256SUMS.txt` (12 files) | all match | checked at start and at end |
| `qubes-pecheck`, `panic_report`, `qubes-mgmt-salt-base-overrides` byte-identical to Round 1 | yes | `logs/00-identical-to-round1.log` |

Distance between the tree I recommended in Round 1 (Round-1 lane patch + my Round-1 fixup) and the Round-2 tree
(`interdiff/`):

| Patch | Difference |
|---|---|
| `qubes-builder-archlinux`, `qubes-virtgpu-host`, `qubes-gui-rust`, `qubes-linux-template-builder`, `qubes-python-hid` | none: the Round-2 tree is exactly the Round-1 recommendation |
| `qvm-create-windows-qube` | only the three `--proto-redir =https` flags are gone again (the claim was refuted in Round 1) |
| `qubes-core-vchan-socket` | one file, a different solution than the one I proposed |
| `qubes-builderv2`, `qubes-builderv2-github` | new code: host-side git protection, multi-distribution upload |

One note on the ledger in `SUMMARY.md`: its "Post-`git am` SHA" column cannot be reproduced by a reader, because a commit
id depends on who applies the patch and when. The tree id does not. Tree ids after `git am` (`logs/81-post-sha-reproducibility.log`):
`qubes-builder-archlinux` `67006cee5e11`, `qubes-builderv2` `3322e4455486`, `qubes-virtgpu-host` `00ef4d93b5ca`,
`qubes-gui-rust` `8af184189317`, `qubes-builderv2-github` `d284c20215ec`, `qvm-create-windows-qube` `381a85d99616`,
`qubes-core-vchan-socket` `da677de8dfca`, `qubes-pecheck` `696ed1b47757`, `qubes-linux-template-builder` `a90de7a080de`,
`qubes-python-hid` `d7519a2494de`, `panic_report` `01e28b1febb3`, `qubes-mgmt-salt-base-overrides` `333cae191625`.

## Round-1 findings, one by one

| Patch | Round-1 defect | Round 2 | Evidence |
|---|---|---|---|
| 1 Arch builder | Build stops at `04_install_qubes.sh` (no key to sign with) | fixed: the whole script exits 0, Qubes key trusted | `logs/27-arch-builder-lifecycle-vm.post.log` |
| 1 | `00_prepare.sh` fails when the cache path is long | fixed: exit 0 with a 134-byte cache path | same |
| 1 | A reused cache breaks the next build (`rm -rf` on an immutable directory) | fixed: second run exits 0 with real `chattr` | same |
| 2 builderv2 | Fails upstream's `black` and `mypy` | fixed: `black` clean, `mypy` errors identical to upstream | `logs/41-builderv2-fc42-quick.log` |
| 2 | Removed upstream's 500-byte limit on the tag list | fixed: `.stdout.strip()[:500]` is back | same |
| 2 | Changed three `EXIT` traps without reason | fixed: the three lines equal upstream's | same |
| 3 Windows tool | `[ -f -- name ]` refuses every valid ISO and answer file | fixed: valid arguments reach `qvm-create` with bash, dash and busybox | `logs/50-qvm-create-windows-qube.log` |
| 3 | `\?` in the link pattern stops evaluation downloads | fixed: `[?]`; 1 link found on Microsoft's live Server 2022 page, as upstream | same |
| 3 | Dormant package check switched on | fixed: block identical to upstream | same |
| 4 builderv2-github | Fails `black` | fixed: 20 files clean | `logs/45-builderv2-github-fc42.log` |
| 4 | HTTP 500 instead of 403 for non-ASCII header or secret | fixed: all 35 decisions equal upstream's, no 500 | same |
| 5 virtgpu | Size check bypassed by naming the same memory many times | fixed: fixed limit of 16,384 entries; both large requests refused | `logs/62-virtgpu-reviewer-post.log` |
| 6 gui-rust | Added a compiler-warning suppression | fixed: 0 `allow(dead_code)`, no `#[allow(` line added, strict build passes | `logs/6x-rust-runs.stdout` |
| 7 vchan | Data lost when the peer closes with data still queued | fixed for the tested case, **but see section 7** | `logs/30-vchan-r2-peer-close.log` |
| 9 template builder | A missing list file no longer stops the build | fixed: only grep's exit status 1 ("no line matched") is tolerated | `logs/70-small-patches-lane-tests-pre-post.log` |
| 9 | Loose match left in the line that kills processes | fixed: `grep -F --` | same |
| 10 python-hid | `error()` throws after a failed open | fixed: returns `''` | same |

---

## 1. `qubes-builder-archlinux` — PASS (patch); remediation text needs additions

Threat-model class: `02-outside-threat-model-worth-fixing`. Scope: **opt-in community template** and **build
infrastructure**.

### 1a. The builder patch

The Round-2 tree is exactly the tree I recommended in Round 1 (0 lines of difference). What was still open in Round 1
was a run with real root rights: in Round 1 `chattr` was only logged, and only the key lines of step 04 were run.

**What I ran now** (`tests/vm/steps-build/lifecycle.sh`, `logs/27-arch-builder-lifecycle-vm.pre.log`,
`logs/27-arch-builder-lifecycle-vm.post.log`): the repository's own scripts, unmodified, as real root in a throw-away
KVM guest: `00_prepare.sh`, `01_install_core.sh` (pacstrap), `02_install_groups.sh` (minimal flavor),
the complete `04_install_qubes.sh` with `USE_QUBES_REPO_VERSION=4.3` (the setting of the official R4.3 community
template configuration) and `09_cleanup.sh`. The future template root is an ext4 image on a loop device, as in a real
build. Real `chattr`, real `mount`, real network. The only additions are two wrappers that write down the arguments of
the outer `mount` and `chattr` calls and then run the real tool.

| Observation | upstream (pre) | lane patch (post) |
|---|---|---|
| Exit status of steps 00, 01, 02, 04, 09 | 0, 0, 0, 0, 0 | 0, 0, 0, 0, 0 |
| Where the RAM disk for the secret key was mounted (steps 00 to 04) | 16 times on the **build host's own** `/etc/pacman.d/gnupg/private-keys-v1.d` | 2 times in the bootstrap chroot, 13 times in the template root |
| What `chattr -R +i` was applied to | the build host's own directory, 16 times | the two chroot directories, 2 + 13 times |
| Key directory in the template root after step 04 | `68A54BBD…4F69.key` (3,789 bytes), not immutable | only `README`, immutable |
| **Packaged image** (unmounted, read with `debugfs`): key files | **1** | **0** |
| Is that file the pacman master secret key | yes; it signs without a passphrase | no file |
| Qubes repository key in the template keyring | `[ full ]` | `[ full ]` |
| Arch package (`nano`) and Qubes package (`qubes-vm-qrexec`), download and signature check inside the template root | exit 0, exit 0 | exit 0, exit 0 |
| Qubes packages installed by step 04 | 16 | 16 |
| `fstab` line for the RAM disk in the template | present | present |
| Left behind on the build host | an immutable `/etc/pacman.d/gnupg/private-keys-v1.d` with a `README` | nothing |
| Second build on the same cache with a newer bootstrap tarball | not run | `00_prepare.sh` exit 0; before it, `rm` of the old `README` as root: "Operation not permitted" (the flag is really set) |
| Cache directory path length | 22 bytes | 134 bytes (longer than a socket path may be) |

Verbatim, patched tree:

```text
---- the template image as it would be packaged (unmounted, read with debugfs)
       image unmounted
       mode=40700 size=4096 .
       mode=40755 size=4096 ..
       mode=100644 size=1668 README
       directory flags in the image: Flags: 0x80010 (0x10 = immutable)
       key files in the packaged image: 0
SUMMARY post 00_prepare=0 01_install_core=0 02_install_groups=0 04_install_qubes=0 09_cleanup=0 second_00_prepare=0 KEY_FILES_IN_PACKAGED_TEMPLATE_IMAGE=0
```

Verbatim, upstream tree:

```text
---- a key file is in the template root: is it the pacman master SECRET key, and does it sign without a passphrase?
       sec rsa4096 2026-12-09 [SC]
       uid [ultimate] Pacman Keyring Master Key <pacman@localhost>
       signature made with it: yes (566 bytes), no passphrase asked
SUMMARY pre  00_prepare=0 01_install_core=0 02_install_groups=0 04_install_qubes=0 09_cleanup=0 second_00_prepare=not-run KEY_FILES_IN_PACKAGED_TEMPLATE_IMAGE=1
```

Other checks:

- The lane's script-level tests: 4 fail on upstream, 4 pass on the patched tree
  (`logs/70-small-patches-lane-tests-pre-post.log`).
- `bash -n` clean for all six changed files. shellcheck: the patch adds 2 notes (SC2086, intended word splitting) and
  removes upstream's 2 findings about the missing argument (SC2119, SC2120). Same as in Round 1.

Notes, no change requested:

- During pacstrap the `archlinux-keyring` package prints once "There is no secret key available to sign with", because
  no key exists at that moment. This was already so in Round 1. The finished keyring has 185 public keys and both test
  packages verify.
- In both trees pacman prints "command failed to execute correctly" three times in step 04. The step logs show the
  cause: the stock "Refreshing PackageKit" hook finds no D-Bus inside a chroot. It is the same with and without the patch.
- The immutable directory now sits in the builder's cache. The patch clears the flag when it re-extracts the bootstrap.
  An operator who deletes the cache by hand needs `chattr -R -i` first.

Not tested: a template build driven by qubes-builderv2 itself (I called the numbered scripts directly), and booting the
image built here.


### 1b. The end-user self-check and remediation in `SUMMARY.md`

**What the lane tested:** the files of the published r4.3 template inside an Arch container, with the mounts made by
hand. `chattr +i` does not work in that kind of container ("Operation not permitted", and a file can still be created
afterwards: `logs/33-chattr-in-rootless-container.log`), so that step was skipped silently. The one `mount` line of the
published text was replaced by a different command in the test (the lane's
`tests/test_archlinux_user_remediation.sh`). I ran the lane's test again with its paths pointed at my work area and it
passes again: before, pacman accepts the forged package (exit 0); after, it refuses it (exit 1); `which` and
`qubes-vm-qrexec` verify
(`logs/32-lane-user-remediation-test-rerun.log`).

**What I tested in addition:** the two published template images themselves, booted, with the three command blocks
copied out of `SUMMARY.md` byte for byte (`tests/vm/extract_summary_blocks.py`) and run as root with `bash -x`.

- Images: `qubes-template-archlinux-4.3.0-202608190001` (sha256 `f3445c1c…4ef6aa`, signature of key `b8d0b898` good) and
  `qubes-template-archlinux-4.2.0-202309141139` (sha256 `04c1a471…0f1781`, signature of key `6d5c71b3` good), keys from
  the public qubes-secpack repository (`logs/12-arch-template-verify-extract.log`).
- This is a boot under plain KVM, **not under Qubes**. Lab assists are listed at the end of this file. The published
  image is opened read-only; all writes go to a throw-away overlay.
- The "attacker" side: I copied the key file out of the published image on the host, signed a small test package with
  it in a stock Arch container, and offered it to the booted template through a local repository, using the template's
  own signature policy (`SigLevel = Required DatabaseOptional`) and its own keyring. A second package is signed with an
  unrelated new key (control). The copied key material was shredded afterwards.

#### r4.3 image (`logs/21-arch-remediation-r43-booted.reboot-then-upgrade.log`, `logs/22-arch-remediation-r43-booted.upgrade-then-reboot.log`)

| Step | Observation |
|---|---|
| As published, first boot | RAM disk mounted by `fstab`; the running system sees 0 files and 0 usable secret keys; on the disk underneath: `88F86644…6331.key`, 3,789 bytes |
| Block 1 ("Am I affected?") | lists that key file. Works as written |
| Package signed with the key from the image | pacman exit 0, **installed, its install script ran as uid 0**; `pacman -Qi` says "Validated By: SHA-256 Sum Signature" (`logs/25-arch-r43-boot-mount-probe.log`) |
| Control package (unrelated key) | refused, exit 1 |
| Block 2 (remediation) | runs through (14 commands, exit 0); result checked in the next row. Works as written |
| Right after | 0 key files on disk; directory underneath is mode 0 and immutable; new master key only in RAM; Qubes key `[ full ]` |
| Package signed with the key from the image | **refused**, exit 1, "required key missing from keyring", nothing installed |
| Official packages, template's unchanged configuration, real mirrors | 335 pending upgrades (80 `core`, 243 `extra`, 12 Qubes) downloaded and verified: exit 0 |
| After a real reboot | RAM disk empty, 0 secret keys, block 1 lists nothing, test package refused, `which` (Arch) and `qubes-vm-qrexec` (Qubes) verify |
| Full `pacman -Syu` after the reboot, then another reboot | exit 0, 335 packages, 0 signature errors; test package still refused |
| `pacman-key --init` with the RAM disk unmounted (fail-safe) | "Operation not permitted", 0 files written to disk |

The result lines before and after, copied from the log (same boot, same two packages; other lines left out):

```text
--- A3. Does this template install a package signed with the key file from the published image?
  RESULT package signed with an unrelated key (control): pacman exit status 1; package installed: no; its file on disk: no; its install script ran as uid: -
  RESULT package signed with the key file shipped in the published image: pacman exit status 0; package installed: YES; its file on disk: YES; its install script ran as uid: 0
--- C2. Same two test packages as in A3
  RESULT package signed with an unrelated key (control): pacman exit status 1; package installed: no; its file on disk: no; its install script ran as uid: -
  RESULT package signed with the key file shipped in the published image: pacman exit status 1; package installed: no; its file on disk: no; its install script ran as uid: -
       pacman: error: required key missing from keyring
```

This raises the evidence for the lane's rank-1 finding from "container with the template's files" to "the published
image, booted". It is still not a Qubes boot, and no package was delivered over a network: an attacker still needs a
way to hand the template a package, for example control of a mirror it uses. **No remote compromise was demonstrated.**

#### What the text does not say (r4.3)

After every reboot the template has no pacman master key. That is the design of this template and it is the same
before the remediation: on the untouched image `pacman-key --populate archlinux` already fails with "There is no secret
key available to sign with". The consequence shows when `archlinux-keyring` is upgraded:

| Order | The keyring package's own step during `pacman -Syu` | Public keys afterwards |
|---|---|---|
| Remediate, `pacman -Syu` in the same boot, then shut down | works ("Appending keys from archlinux.gpg") | 184 |
| Remediate, shut down, `pacman -Syu` in the next boot (the order the text suggests) | `==> ERROR: There is no secret key available to sign with.` | 183, new keys not added |

In both orders all 335 packages verified. In the second order a later `pacman-key --init` followed by `pacman-key
--populate archlinux qubesos-vm` adds the keys (185 afterwards). Each such `--init` leaves one more "Pacman Keyring
Master Key" in the public keyring.

#### r4.2 image (`logs/23-arch-remediation-r42-booted.log`)

The commands work with this image's older tools (pacman 6.0.2, GnuPG 2.2.41):

| Step | Observation |
|---|---|
| Block 1 | lists `B116DC32…4A1D.key`, 3,789 bytes |
| Package signed with the key from the image | before: installed, script ran as uid 0. After block 2: refused. After reboot: refused |
| Block 2 | runs through, exit 0; `Qubes OS 4.2 Archlinux Packages Signing Key` (`E5001C1D…3D90`) is `[ full ]` |
| `which` (Arch) and `qubes-vm-qrexec` (Qubes r4.2 repository) | verify, before and after updating `archlinux-keyring` (162 keys, then 185) |

**But in my lab the RAM disk was not reliably there on this image.** In 11 boots of the r4.2 image it was mounted in 3
and missing in 8 (9 first boots of the untouched image: 2 and 7; `logs/23-arch-remediation-r42-booted.log`,
`logs/24-arch-r42-boot-mount-probe.log`, `logs/26-arch-lab-boot-mount-state.log`, `logs/28-arch-r42-lab-boot-cause.log`,
`logs/29-arch-proposed-text-r42-booted.log`). The cause I found is in the image's own files: its `/etc/fstab` also
lists `/proc/xen`, and the mount unit for that path is masked in the same image
(`/etc/systemd/system/proc-xen.mount -> /dev/null`). systemd therefore refuses to start `local-fs.target`, the target
that pulls in the RAM disk:

```text
guest# systemctl start local-fs.target
  Failed to start local-fs.target: Unit proc-xen.mount is masked.
```

`local-fs.target` was inactive in all 6 boots where I looked at it. With that one `fstab` line removed in the overlay
and nothing else changed, it was active and the RAM disk was mounted (one boot). The r4.3 image has no such line;
there the RAM disk was mounted in every boot I checked.

**Whether this happens under Qubes is not tested, and I do not claim it.** My lab has no Xen, so `/proc/xen` does not
exist there, and other parts of the boot differ as well (no `qubes-db`). The two files are in the published image, which
is a reason to check on a real 4.2 system, not a result. What does not depend on the answer: the direct look is only as
reliable as that mount, and the bind-mount check is not affected.

What follows for the text (seen in the lab boots; the first point is the one that may differ under Qubes):

- Looking into `/etc/pacman.d/gnupg/private-keys-v1.d` directly may show the key file or an empty directory, depending
  on the boot. The bind-mount check of block 1 is right in both cases.
- After the remediation, in a boot without the RAM disk the system sees the empty immutable directory.
  `pacman-key --init` then fails with "Operation not permitted" and writes nothing to disk (seen in
  `logs/23-arch-remediation-r42-booted.log`, section F). That is the protection working.
  `mount /etc/pacman.d/gnupg/private-keys-v1.d` by hand brings the RAM disk back.
- This makes the `chattr +i` step essential wherever the RAM disk can be missing: without the flag, a later
  `pacman-key --init` in such a boot would write a new master key to the template's disk (from how the fail-safe test
  behaves; the case without the flag was not run). The published block hides a failure of exactly this step
  (`2>/dev/null || true`). In all my runs `chattr` succeeded.

#### Verdict on the text, and the replacement

The three blocks are correct and work as written on the booted r4.3 image and, with the note above, on the r4.2 image.
The text around them needs five additions:

1. Say that the direct look into the directory is not reliable (seen on the 4.2 image in the lab; not tested under
   Qubes), and that the bind-mount check is right either way.
2. Do not hide a failing `chattr +i`; show the flag with `lsattr`.
3. Tell the user to run `pacman -Syu` before shutting down, and what to do when a later keyring upgrade prints the
   "no secret key" error.
4. Say that clones and StandaloneVMs need the same steps (each has its own copy of the keyring; from how Qubes volumes
   work, not tested), and that the steps cannot tell whether such a package was installed earlier.
5. Say that `pacman-key --populate` prints `gpg: error reading key: No public key` (twice on 4.3, once on 4.2). Every
   run printed it and the keyring was correct each time; a user would otherwise take it for a failure.

Exact replacement: `fixups/SUMMARY.remediation-text.r2-fixup.diff` (14 lines added, 4 removed; applies to the lane's
`SUMMARY.md` with `patch -p1`). It words the 4.2 observation as what it is, a lab observation. The command lines it
changes or adds:

```diff
-chattr +i /etc/pacman.d/gnupg/private-keys-v1.d 2>/dev/null || true
+chattr +i /etc/pacman.d/gnupg/private-keys-v1.d
+lsattr -d /etc/pacman.d/gnupg/private-keys-v1.d    # must show an "i": nothing can then be written to this directory on disk
```

```bash
mountpoint -q /etc/pacman.d/gnupg/private-keys-v1.d || mount /etc/pacman.d/gnupg/private-keys-v1.d
pacman-key --init
pacman-key --populate archlinux qubesos-vm
```

I ran the changed block and the new block as written on both booted images
(`logs/29-arch-proposed-text-r43-booted.log`, `logs/29-arch-proposed-text-r42-booted.log`): `lsattr` prints
`----i---------e-------`, the later-boot block adds a second master key in RAM and the test package stays refused. In
those two boots the RAM disk happened to be mounted, so the `|| mount …` half did not run there; the same `mount`
command did run successfully on an r4.2 boot without the RAM disk in `logs/23-arch-remediation-r42-booted.log`
(block 2 and section G).

Not tested: any of this under Qubes (no dom0, no updates proxy, no AppVM based on the template); a template that was
kept up to date for years; the other published Arch template builds.

For the parent session: folder `02` stays correct under the written rule (community template, no remote compromise
shown). The remediation helps only users who run it; the published templates themselves need a rebuild with the fixed
builder, which is a reason to tell the template maintainers.

---

## 2. `qubes-builderv2` — NEEDS-CHANGE (12 changed lines)

Threat-model class: `02`. Scope: **build infrastructure** (the maintainers' build and signing machines; nothing here is
installed on a user's system).

**What is new in Round 2, in one sentence:** after the fetch step copies a source tree (with its `.git/`) out of the
disposable fetch environment, the builder runs `git` in that tree on the build host, and git runs commands named in
the tree's own configuration; the patch now checks `.git/config` against a list of allowed keys before every such call.

### Round-1 items: all fixed

| Item | Result | Log |
|---|---|---|
| `black -l 80 --check qubesbuilder` (upstream CI's lint job) | 63 files unchanged, on pre, post and alt | `logs/41-builderv2-fc42-quick.log` |
| `mypy qubesbuilder` | 5 errors, all in `qubesbuilder/executors/container.py`, identical on pre, post and alt (they come from the type stubs in my container); none in a touched file | same |
| `shellcheck -x -e SC1117` on the 64 shell scripts (upstream CI's command) | 0 findings on pre, post and alt | same |
| 500-byte limit on the tag list | `.stdout.strip()[:500]` present | same |
| The three `EXIT` traps | `trap "cleanup ${PAYLOAD_DIR}" EXIT`, three times, as upstream | same |
| Maintainer count (primary key fingerprint) and the 100 MiB signing limit | files unchanged since the Round-1 recommendation; the lane's 6 script tests fail on upstream and pass on post and alt | `logs/47-builderv2-lane-tests-per-file.log` |
| Upstream pytest, 11 files, Fedora 42 container | 316 passed, 12 failed, 6 skipped on pre, on post and on alt; the same 12 test ids each time (they need a container or Qubes executor) | `logs/42-builderv2-fc42-upstream-pytest.log` |

I could not reproduce the figure "211/211" of `SUMMARY.md`; the lane's log does not say which tests were selected. The
comparison that matters holds: no test that passes on upstream fails with the patch.

### What I tested for the new host-side git code

One script, `tests/builder/r2_bv1_matrix.py`, uses only entry points that also exist upstream
(`get_source_commit_hash()`, `get_version()`, `qb package diff`), so the same run gives before and after. Each hostile
row hands the builder a source tree as a compromised fetch environment could leave it. "YES" means a marker file was
created on the host by a command that came from the tree. Identical with git 2.43.0 (lab host) and git 2.54.0 (Fedora
42 container): `logs/40-builderv2-bv1-matrix-host-git243.log`, `logs/41-builderv2-fc42-quick.log`.

The lane's own 10 tests for this code pass on the patched tree and on the tree with the fixup, but they cannot show a
"before": their file imports the new helper, so on upstream it stops at the import and no test runs
(`logs/47-builderv2-lane-tests-per-file.log`).

| Hostile tree | Entry point | upstream | lane patch | lane patch + fixup |
|---|---|---|---|---|
| K1 `.git/config`: promisor remote, `HEAD` object missing | `get_source_commit_hash()` | **YES** | no | no |
| K2 `.git/config`: `core.fsmonitor` | `qb package diff` | **YES** | no | no |
| K2b `.git/config`: `filter.<name>.clean` | `qb package diff` | **YES** | no | no |
| K3 `.git` is an empty directory; repository and `config` sit in the source directory itself | `qb package diff` | **YES** | **YES** | no |
| K3h same layout, promisor remote in that `config` | `get_source_commit_hash()` | **YES** | no | no |
| K4 nested repository (`sub/.git` directory) with its own config | `qb package diff` | **YES** | **YES** | no |
| K4b nested repository whose `sub/.git` is only a pointer file | `qb package diff` | **YES** | **YES** | no |
| K5 `.git/hooks/post-index-change` | `qb package diff` | **YES** | no | no |
| K6 hostile key in `.git/modules/sub/config` of a real submodule | `qb package diff` | **YES** | no | no |
| **Rows where a command from the tree ran** | | **9 of 9** | **3 of 9** | **0 of 9** |

### Problem 1: two tree layouts still run a command on the host (K3, K4, K4b)

This is the finding of `verify-fable-v3-unified`, reproduced here on the lane-e4-round2 patch with a test of my own
(K4b is an extra variant of mine). The patch checks `<source>/.git/config` and `.git/modules/**/config`, then starts
`git -C <source> …`. Git does not have to use `<source>/.git`:

- If `<source>/.git` exists but is not a usable repository, git treats `<source>` itself as a bare repository and
  reads `<source>/config`, which nobody checked.
- `git status` and `git diff` start another `git` inside every nested repository named in the index. That repository
  has its own config, which nobody checked.

The open path is `qb package diff`, a command a person runs by hand. With the same layout I did **not** get
`get_source_commit_hash()` to run anything (row K3h), so I do not claim that the automatic fetch path is still open.

### Problem 2: one regression for an existing setup

The patch runs git with the operator's global configuration switched off. That also switches off the operator's
`safe.directory` setting, which is how git is told to work in a tree owned by another user
(`logs/43-builderv2-fc42-foreign-owner.log`, git 2.54.0, tree owned by another user, operator has `safe.directory = *`):

| Call | upstream | lane patch | lane patch + fixup |
|---|---|---|---|
| `get_source_commit_hash()` | ok | **fails**: "Cannot determine source commit hash" | ok |
| `get_version()` | ok | **fails**: "Cannot determine version" | ok |

The fixup below repairs this as a side effect: git does not apply its ownership check to a git directory that is named
explicitly. This cuts both ways and should be said in the commit message: with the fixup these calls also work in a
foreign-owned tree when the operator has **not** set `safe.directory`, where upstream's git refuses (same log, first
block). The allow-list is then the only gate for these calls; that is the intended design of the patch.

### Exact minimal change

This is `fixups/qubes-builderv2.review-fixup.diff`, byte-identical to the file of the same name in
`/srv/qubes-lab/runs/expansion-20261209/verify-fable-v3-unified/fixups/` (sha256 `02dae473fd11…b844c4`). It was written
against a different patch file (`22bd7b60…`); it is **not** contained in `lane-e4-round2/patches/qubes-builderv2.patch`
and applies on top of it without any change (`git apply --check --whitespace=error` exit 0). The two files it touches
are the same in both patch versions, so its line numbers are exact for the lane-e4-round2 tree as well
(`logs/82-github-fixup-line-offset.log`, part 6).

````diff
diff --git a/qubesbuilder/cli/cli_package.py b/qubesbuilder/cli/cli_package.py
index 66676f5..519b51d 100644
--- a/qubesbuilder/cli/cli_package.py
+++ b/qubesbuilder/cli/cli_package.py
@@ -257,7 +257,9 @@ def diff(obj: ContextObj):
         try:
             status = run_host_git(
                 component.source_dir,
-                ["status", "--porcelain"],
+                # do not run git inside nested repositories of the tree:
+                # their git dirs are not covered by the config validation
+                ["status", "--porcelain", "--ignore-submodules=all"],
                 check=True,
             )
             if status.stdout.strip():
@@ -265,6 +267,7 @@ def diff(obj: ContextObj):
                     component.source_dir,
                     [
                         "diff",
+                        "--ignore-submodules=all",
                         "--no-ext-diff",
                         "--no-textconv",
                         "--color=always",
diff --git a/qubesbuilder/common.py b/qubesbuilder/common.py
index 3ee0c17..8e77cec 100644
--- a/qubesbuilder/common.py
+++ b/qubesbuilder/common.py
@@ -415,9 +415,16 @@ def run_host_git(
             "GIT_CEILING_DIRECTORIES": str(resolved_dir.parent),
         }
     )
+    # Name the git dir and work tree explicitly: with discovery, a tree whose
+    # ".git" is not a usable repository makes git treat the source directory
+    # itself as a bare repository and read its (unvalidated) "config".
     cmd = [
         "git",
         "--no-pager",
+        "--git-dir",
+        str(resolved_dir / ".git"),
+        "--work-tree",
+        str(resolved_dir),
         "-c",
         "core.fsmonitor=false",
         "-c",
````

Why `--ignore-submodules=all` has to be on the command line: a configuration default can be overridden per submodule by
`submodule.<name>.ignore`, which is on the patch's own allow-list (from reading git's documentation; not tested).

Re-test on the tree with the fixup (alt): matrix 0 of 9; the lane's 16 tests pass; `black` clean; `mypy` and shellcheck
unchanged; upstream pytest unchanged (316 / 12 / 6, same ids). Cost of the fixup: `qb package diff` no longer reports a
change that is only inside a submodule (matrix row H5).

Combined patch: `combined/qubes-builderv2.patch` (sha256 `7873d7fb…f8f2c`), tree `8275a5be315b`.

### Legitimate workflows: what keeps working and what does not

Checked on pre, post and alt (`logs/41-builderv2-fc42-quick.log`, `logs/44-builderv2-newer-git-defaults.log`,
`logs/46-builderv2-future-git-formats.log`):

| Workflow | Result with the patch (post and alt) |
|---|---|
| Real fetch with the tree's own `get-and-verify-source.py`, Qubes maintainer keys: `core-qrexec` (`release4.3`), first fetch and "already fetched, updating" | accepted; commit id, version `4.3.15` and `qb package diff` work |
| Same for `linux-kernel` (`stable-6.18`, shallow clone, 4 submodules with their configs under `.git/modules`) | accepted; version `6.18.66` |
| Trees written by git 2.43.0, 2.54.0 and 2.56.1 (Arch, Fedora 45): init, clone, shallow clone, submodules | accepted |
| Plain clone, shallow clone, clone with an uncommitted change, repository with an initialised submodule | work as before |
| Source directory is a symlink to a developer's checkout, or a `git worktree` checkout | **refused** (worked upstream) |
| One extra developer key in `.git/config`: `remote.origin.gh-resolved` and `branch.main.gh-merge-base` (written by the GitHub CLI), `push.default`, `remote.pushDefault`, `branch.autoSetupRebase`, `core.untrackedCache`, `core.excludesFile`, `gui.wmstate`, `submodule.recurse`, `merge.conflictStyle` | **refused**: "Cannot determine source commit hash" (all 10; they work upstream; the 2 control keys `user.signingKey` and `remote.fork.url` are accepted) |
| Remote URL with an IPv6 literal, `https://[2001:db8::1]/x.git` | **refused**: the check for remote-helper syntax is `"::" in url` |
| Clone in the "reftable" or the SHA-256 format (git supports both today; neither is a default in git 2.56.1) | **refused**: `extensions.refstorage`, `extensions.objectformat` are not on the list |

These refusals are by design of a strict allow-list, and they fail closed. They do not touch a release build, where
the tree is written by the fetch script only. They do matter for the developer workflow that upstream's README
describes ("You can also edit the sources under `artifacts/sources/linux-kernel` after the first fetch"). From reading
the patch, not from a run: the fetch stage applies the same check after the copy-out, so with such a tree
`qb package fetch` stops too; its error message includes the reason.

I do not ask for a change, but the commit message should say that host-side git now refuses trees with other
configuration keys, and the errors of `get_source_commit_hash()` and `get_version()` should name the key (today their
reason is only in the chained exception). If git ever makes reftable or SHA-256 the default, the list has to grow
first, or every fetch will be refused.

### Claims

- **Host-side git:** the code fact is right (9 of 9 hostile layouts run a command upstream). It needs an attacker who
  already controls the fetch environment. Until the fixup is in, the text must not say that a compromised fetch
  environment "cannot trigger command execution"; accurate is "hostile keys in `.git/config` and
  `.git/modules/**/config` are rejected".
- **Signing limit, maintainer count, name checks:** unchanged from Round 1, wording in `SUMMARY.md` now matches my
  Round-1 notes.
- The Round-1 gap is still there: `qubesbuilder/plugins/template/scripts/umount-kill` (the copy in use today) has the
  loose `grep` that patch 9 fixes only in the legacy builder.

---

## 3. `qvm-create-windows-qube` — PASS

Threat-model class: `02`. Scope: **opt-in community tool** from a third-party repository; the user runs it by hand in
dom0. **No security impact demonstrated.**

The Round-2 tree is my Round-1 recommendation minus the three `--proto-redir =https` flags.
Evidence (`logs/50-qvm-create-windows-qube.log`):

- The lane's 5 tests: 4 fail and 1 passes on upstream; 5 pass on the patched tree.
- Real script, valid arguments, stubbed dom0 tools, the command string run by a real shell: upstream and the patched
  script both reach `qvm-create`, with bash, dash and busybox as the remote shell, and the media is built once in two runs.
- Microsoft's live evaluation pages, fetched during this review: Server 2022 gives 1 link with upstream's pattern and 1
  with the patched pattern. Server 2025 and Windows 11 Enterprise give 0 before and after; that breakage is upstream's.
- `bash -n`, `sh -n`, `dash -n` clean; shellcheck findings identical before and after (2 and 2).
- The new check of `HEAD` in `install.sh`, run on my clone of upstream (no dom0): today's `HEAD` `c8a9cb09e93a` is
  accepted (signed by `77EE…19E6`). Upstream's line checks only the first commit of the repository, from 2019.

Notes, no change requested: the two pinned keys still do not include the lead maintainer's key from May 2024 (Round-1
finding; the check fails closed). The lane's test named "live … link regex evaluation" in `SUMMARY.md` runs the pattern
on a sample page inside the test file, not on Microsoft's page; the live check above is mine.

Not tested: a real run in dom0, a real ISO download, `install.sh` through `qvm-run`.

---

## 4. `qubes-builderv2-github` — NEEDS-CHANGE (4 added lines)

Threat-model class: `02`. Scope: **build infrastructure** (the maintainers' build automation).

### Round-1 items: both fixed

| Item | Result | Log |
|---|---|---|
| `black -l 80 --check .` (upstream CI's lint job) | 20 files unchanged on pre, post and alt. (`utils/parse-command` has no `.py` suffix, so that job does not see it; black would reformat it before and after the patch alike) | `logs/45-builderv2-github-fc42.log` |
| `mypy` with `qubes-builderv2` on the path, as upstream CI does | "no issues found in 4 source files" on pre, post and alt | same |
| shellcheck on the 6 shell scripts | identical findings on pre, post and alt | same |
| Webhook answers (Flask test client, 35 decisions incl. non-ASCII signature, token and secret) | all 35 equal upstream's; no HTTP 500 | same |
| The lane's 9 tests | upstream: 8 fail, 1 passes. Patched: 9 pass. With fixup: 9 pass. (One of the 8, the lane's test of the host-side git helper, fails on upstream at the import of the new helper, not at an observed command) | same |
| Upstream pytest, 7 files | 30 passed, 6 failed, 13 errors on pre, post and alt; the same 19 ids (they need services my container does not have) | same |

I could not reproduce "29/29" of `SUMMARY.md` as a number: the lane's own log shows "5 passed, 7 deselected" for one
file, so tests were left out. Again the comparison holds: nothing that passes on upstream fails with the patch.

### New in Round 2: uploading several distributions at once — correct

Upstream's own build report tells maintainers to write `Upload-component … vm-trixie,vm-fc37`
(`templates/message-build-report`, line 17). Upstream then refuses exactly that. My test sends command lines through
`utils/parse-command` and the dispatch step of `github-command.py` and looks at what the action step receives
(`tests/builder/r2_bvg_probes.py`, part 1):

| Command (after `Upload-component r4.3 core-admin <sha> current`) | upstream | lane patch |
|---|---|---|
| `vm-trixie` | works | works |
| `all` | works | works |
| `vm-trixie,vm-fc42` | refused: "invalid character in command" | action gets `['vm-trixie', 'vm-fc42']` |
| `vm-trixie vm-fc42 host-fc41` | accepted, then the dispatcher crashes: "too many values to unpack" | action gets all three |
| `vm-trixie,vm-fc42 host-fc41` | refused | action gets all three |
| `all vm-trixie` | accepted, then the dispatcher crashes | refused |
| `all,vm-trixie`, `a,,b`, `,a`, `a,`, `a, b`, `a ,b`, `a,-x`, `vm.trixie` | refused | refused |
| a comma in the release, component, commit or repository field | refused | refused |

Other commands (16 tried, part 2): the same verdict before and after, except that `Build-iso` now refuses `..` in the
release name or version. This part is a plain functional fix with no security content and should be labelled so.

### Problem: one hostile layout still runs a program on the host

`_run_safe_git()` in `githubbuilder/notify_issues.py` is a copy of the helper of patch 2 and has the same first gap.
My test calls `NotifyIssueCli.get_current_commit()`, which exists upstream too (part 3):

| Hostile tree | upstream | lane patch | lane patch + fixup |
|---|---|---|---|
| G1 `.git/config`: promisor remote, `HEAD` object missing | **YES** | no | no |
| G2 `.git/config`: `log.showSignature` + `gpg.program` | **YES** | no | no |
| G3 `.git` is an empty directory; repository and `config` sit in the source directory itself | **YES** | **YES** | no |
| G4 nested repository with those keys in its own config | no | no | no |
| **Rows where a program from the tree ran** | 3 of 4 | **1 of 4** | 0 of 4 |

The nested-repository layout does not apply here: this file only runs `log`, `describe` and `rev-list`, which do not
start git inside nested repositories (row G4).

### Exact minimal change

The change is the fixup of `verify-fable-v3-unified`: `fixups/qubes-builderv2-github.review-fixup.diff` is
byte-identical to the file of the same name in `verify-fable-v3-unified/fixups/` (sha256 `308374c4…741625`). It is
**not** contained in `lane-e4-round2/patches/qubes-builderv2-github.patch`.

That file was written against an earlier version of the patch. Round 2 added 18 lines above the place it changes (the
check of `.git/modules`), so its hunk now belongs at line 231, not 213. `git apply` and `patch -p1` both place it
correctly ("Hunk #1 succeeded at 231 (offset 18 lines)"). Below is the same change regenerated against the
lane-e4-round2 tree, `fixups/qubes-builderv2-github.r2-rebased-fixup.diff`, which applies without an offset. The four
added lines and the context are identical in both files; only the `index` line and the line numbers differ
(`logs/82-github-fixup-line-offset.log`).

````diff
diff --git a/githubbuilder/notify_issues.py b/githubbuilder/notify_issues.py
index cf17095..c483f9b 100644
--- a/githubbuilder/notify_issues.py
+++ b/githubbuilder/notify_issues.py
@@ -231,6 +231,10 @@ def _run_safe_git(source_dir: Path, git_args: list[str]) -> bytes:
         [
             "git",
             "--no-pager",
+            "--git-dir",
+            str(resolved / ".git"),
+            "--work-tree",
+            str(resolved),
             "-c",
             "core.fsmonitor=false",
             "-c",
````

Re-test on the tree with the fixup: 0 of 4; the lane's 9 tests pass; `black` and `mypy` clean; upstream pytest ids
unchanged; on a real tree fetched by `get-and-verify-source.py` (`core-qrexec`) the current commit, version, previous
version and short log are identical on pre, post and alt (part 4).

Combined patch: `combined/qubes-builderv2-github.patch` (sha256 `78950671…ffdab`), tree `3a1c95b22d71`.

### Notes, no change requested

- The helper throws away git's exit status and error text. For a refused tree the callers get an exception with the
  key name; for a git failure they see empty output and carry on. That fails closed, but the operator gets no hint.
- The developer-key refusals of section 2 apply here too.
- The other hardening items (HTML escaping of the status page, constant-time comparison, the unreachable `Reponse`
  typo, `debug=False`, name checks) are as in Round 1: **no security impact demonstrated**.

---

## 5. `qubes-virtgpu-host` — PASS

Threat-model class: `02`. Scope: **WIP / unreleased** ("This is NOT used in Qubes YET").

The Round-2 tree is exactly my Round-1 recommendation (fixed limit of 16,384 memory entries).
Evidence (`logs/6x-rust-runs.stdout`, `logs/61-virtgpu-lane-runner-*.log`, `logs/62-virtgpu-reviewer-*.log`):

- The lane's runner: upstream aborts twice ("memory allocation of 68719476720 bytes failed"), 10 pass, 6 fail. Patched:
  16 of 16 pass.
- The lane's tests plus my six Round-1 tests, build with `RUSTFLAGS="-D warnings"`: upstream 13 pass, 9 fail. Patched:
  22 of 22 pass.
- The two large requests, run alone under a 2 GiB address-space limit: upstream is killed (SIGABRT, 64 GiB and 3.9 GiB
  allocations). Patched: "request rejected cleanly", exit 0.
- `SUBMIT_3D` is still only partly limited: my Round-1 test that sends command data through 1 MiB named 8 times is
  still accepted. `SUMMARY.md` and the commit message both say so.
- cargo prints one manifest warning in both trees ("missing `[lints]` to inherit `[workspace.lints]`"). It is not a
  compiler warning and the patch does not change it.

Lab assist, same as the lane's: the version of the system's virglrenderer (1.0.0) is reported as 1.3.0 to the build; no
test calls the renderer. Not tested: a real guest, a real renderer, the `renderer.rs` hunks.

---

## 6. `qubes-gui-rust` — PASS

Threat-model class: `02`. Scope: **WIP / unreleased** Rust libraries.

The Round-2 tree is exactly my Round-1 recommendation. Evidence (`logs/6x-rust-runs.stdout`,
`logs/60-gui-rust-lane-runner-*.log`):

- `allow(dead_code` in the tree: 0 on upstream, 0 on the patched tree. `#[allow(` lines added by the patch: 0.
- The lane's runner on upstream: `vchan --no-default-features` does not compile (E0425), three of the lane's four
  tests fail, and the run is stopped by the timeout (exit 124: the endless loop). With `-D warnings` upstream does not
  build at all (unused import, unused functions).
- The lane's runner on the patched tree with `RUSTFLAGS="-D warnings"`: the check compiles, unit tests 3 + 1 + 1 + 4
  pass, 18 doc-tests pass, exit 0.

Not tested: a real GUI daemon or agent. Linking uses a stub `libvchan` (lab assist, same as the lane).

---

## 7. `qubes-core-vchan-socket` — NEEDS-CHANGE (5 changed lines)

Threat-model class: `02`. Scope: **test / development library** (a socket stand-in for Xen vchan); no release
configuration builds it. **No security impact demonstrated.**

### What the task asked me to verify, and the result

The Round-2 patch does not use my Round-1 fixup. It looks into the socket with `MSG_PEEK | MSG_DONTWAIT` when the peer
has hung up, and leaves the socket out of `poll()` (`fds[0].fd = -1`) while unread data is waiting for room.

| Check | Result | Log |
|---|---|---|
| Peer writes 16,384 bytes and closes; application reads 300 ms later | 16,384 delivered, 0 lost | `logs/30-vchan-r2-peer-close.log` |
| Same with 100,000 bytes | 100,000 delivered, 0 lost | same |
| CPU used while idle for 300 ms (the busy loop upstream has) | 0.01 to 0.04 ms (upstream: 300 ms) | same |
| Normal close with 0 unread bytes, also when the ring is exactly full (4,096 bytes) | disconnect reported at once, before the application reads; all bytes delivered | same |
| The lane's 7 C tests, gcc and clang, `-Wall -Wextra -Werror -fsanitize=address,undefined` | upstream: 6 of 7 fail (gcc, without `-Werror`; upstream does not compile with it). Patched: 7 of 7 pass with both compilers | `logs/31-vchan-lane-tests-*.log` |
| Upstream's Python tests | 22 run, 21 pass, 1 skipped ("not possible in simple implementation"), before and after | same |

So everything the lane tested is right.

### Problem: data is lost when the peer closes while it has unread data of its own

In all of the lane's tests the peer has nothing left to read when it closes. If the peer still has unread bytes from
us, Linux marks our socket with an error (`ECONNRESET`) and `poll()` reports `POLLERR` together with `POLLIN`. The new
code treats `POLLERR` as "finished" after a single read. Upstream keeps reading: the kernel hands out the queued data
first and reports the error only afterwards. A probe without any libvchan code shows exactly this
(`tests/vchan/r2_poll_probe.c`, `logs/34-vchan-kernel-poll-probe.log`): with 8 unread bytes on the peer's side,
`poll()` reports `POLLIN POLLHUP POLLERR`, and `read()` still returns all 100,000 bytes before it returns
"Connection reset by peer".

My test (`tests/vchan/r2_peer_close.c`): a plain socket peer connects, the library sends it K bytes that the peer never
reads, the peer writes N bytes and closes, and the application starts reading 300 ms later. Rows with K = 8, gcc and
clang give the same numbers (`logs/30-vchan-r2-peer-close.log`):

| Tree | N = 4,096 | N = 4,097 | N = 16,384 | N = 100,000 | idle CPU |
|---|---|---|---|---|---|
| upstream (gcc only) | all delivered | all delivered | all delivered | all delivered | 300 ms (busy loop) |
| lane patch | all delivered | **4,096 delivered, 1 lost** | **4,096 delivered, 12,288 lost** | **4,096 delivered, 95,904 lost** | 0.02 ms |
| Round-1 lane + Round-1 fixup | all delivered | all delivered | all delivered | all delivered | 0.02 ms |
| lane patch + fixup below | all delivered | all delivered | all delivered | all delivered | 0.02 ms |

With K = 0 (the lane's case) all four trees deliver everything. Of the 14 cases per tree, upstream fails 8 (only on
the idle-CPU check; it loses nothing), the lane patch fails 3 (lost data), the fixup tree fails 0. This is a regression
against upstream in what the library is for. A peer that sends its last output and exits while input for it is still
unread is an ordinary pattern; I did not check whether the qrexec tests that use this library hit it.

### Exact minimal change

Apply on top of the lane's commit (`fixups/qubes-core-vchan-socket.r2-fixup.diff`, sha256 `305dc2b1…8d6e8e`). An error on
the socket now goes through the same look into the socket as a hang-up, so queued data is still read first:

````diff
diff --git a/vchan/socket.c b/vchan/socket.c
index 37c483c..ccd6f21 100644
--- a/vchan/socket.c
+++ b/vchan/socket.c
@@ -265,9 +265,10 @@ static void comm_loop(libvchan_t *ctrl, int socket_fd) {
             }
         }
 
-        if (fds[0].revents & (POLLERR | POLLNVAL)) {
+        if (fds[0].revents & POLLNVAL) {
             done = 1;
-        } else if ((fds[0].revents & POLLHUP) && !(fds[0].revents & POLLIN)) {
+        } else if ((fds[0].revents & (POLLHUP | POLLERR)) &&
+                   !(fds[0].revents & POLLIN)) {
             uint8_t peek;
             ssize_t p;
             do {
````

Tested on exactly this tree (alt): my 14 cases pass with gcc and clang; the lane's 7 C tests pass with both compilers
under `-Werror` and both sanitizers; upstream's 22 Python tests give the same result; idle CPU stays at 0.02 ms; the
immediate disconnect on a clean close is kept.

Combined patch: `combined/qubes-core-vchan-socket.patch` (sha256 `9caeccd1…b3ea7b`), tree `3e2a04041448`. The commit
message's words "without losing unread socket bytes" are true for that tree.

Test to add to the lane's suite: `tests/vchan/r2_peer_close.c` (usage `r2_peer_close <N> <K>`).

Still true from Round 1, no change requested: the connect retry interval goes from 0.1 ms to 100 ms, which can slow
test suites down. Not tested against the qrexec test suite.

---

## 8. `qubes-pecheck` — PASS

Byte-identical to Round 1. The lane's harness again: upstream exit 1 (abort on an empty section name, 10 failing
checks), patched 14 of 14 checks pass with gcc and clang (`logs/70-small-patches-lane-tests-pre-post.log`). Scope:
**WIP / unreleased**. **No security impact demonstrated.**

---

## 9. `qubes-linux-template-builder` — PASS

The Round-2 tree is exactly my Round-1 recommendation: a missing list file stops the build again (`grep … || [ $? -eq 1
]`), and the `lsof` line uses `grep -F --`. The lane's tests: 4 fail on upstream, 4 pass on the patched tree; `bash -n`
clean; shellcheck findings unchanged (2 and 2). Scope: **legacy** (builder v1). **No security impact demonstrated.**
The copy of `umount-kill` that is in use today is in `qubes-builderv2` and is still unpatched (section 2).

---

## 10. `qubes-python-hid` — PASS

The Round-2 tree is exactly my Round-1 recommendation: `error()` returns `''` when the device is not open. The lane's
runner: upstream fails all 10 cases with both compilers (8 crash or raise the wrong error on misuse; the other 2 end in
an assertion of the lane's test, which I did not trace), patched passes 10 of 10 with gcc and clang.
Scope: **legacy** (Debian 9 packaging). **No security impact demonstrated.**

One wording point for `SUMMARY.md`: the 10 cases run against the lane's mock library. The bundled
`hidapi/linux/hid.c` is only compiled by the lane's runner. Runs against the real library are in my Round-1 logs.

---

## 11. `panic_report` — PASS

Byte-identical to Round 1. The lane's 5 tests fail on upstream and pass on the patched tree. Scope: **public static web
page**. **No security impact demonstrated.**

---

## 12. `qubes-mgmt-salt-base-overrides` — PASS

Byte-identical to Round 1. The lane's 2 tests fail on upstream and pass on the patched tree. `SUMMARY.md` now says that
no shell was involved before the patch either, as Round 1 asked. Scope: **legacy R4.0**. **No security impact
demonstrated.**

---

## `SUMMARY.md`: statements to correct before anything is published

Placement and severity first: **all 12 in `advisories/02-outside-threat-model-worth-fixing`, 0 QSBs. I agree**, for the
reasons given in Round 1; nothing found in Round 2 changes that. The rank order and the labels (HIGH for the Arch
template, MEDIUM for the builder and the unreleased GPU backend, LOW-MEDIUM or LOW for the rest) are in line with what
was shown, as long as each row keeps its "no remote compromise demonstrated" or "no security impact demonstrated"
sentence. One label a reader may question is MEDIUM for `qubes-virtgpu-host`, code that Qubes does not ship; the row's
text says so plainly, so I leave the label to the parent. The Round-1 wording corrections are all in (redundant
`--proto-redir` dropped, "no shell involved" for Salt, `SUBMIT_3D` "partly fixed", the 500-byte limit kept, "no shipped
release config uses quorum >= 2").

| `SUMMARY.md` says | What I found | Suggested wording |
|---|---|---|
| "Verified Patch" for `qubes-builderv2`; "now gated by strict `.git` metadata & … allowlist validation" | 3 of 9 hostile tree layouts still run a command on the host through `qb package diff`; one regression with `safe.directory` | publish `combined/qubes-builderv2.patch`; until then: "hostile keys in `.git/config` and `.git/modules/**/config` are rejected" |
| "isolates all 9 host-side `git` calls in `githubbuilder/notify_issues.py`" | 1 of 4 hostile layouts still runs a program | publish `combined/qubes-builderv2-github.patch` |
| vchan: "**without losing unread socket bytes**" | true only when the peer has nothing unread; otherwise 95,904 of 100,000 bytes are lost | publish `combined/qubes-core-vchan-socket.patch` |
| vchan: "`22/22` upstream Python tests" | 22 run, 21 pass, 1 is skipped by upstream itself | "22 upstream Python tests: 21 pass, 1 skipped, same as before the patch" |
| builderv2: "Fedora 42 upstream `pytest` (`211/211` PASS)"; github: "(`29/29` PASS)" | the selection is not stated; the github log shows "7 deselected". With upstream CI's file lists: builderv2 316 pass, 12 fail, 6 skipped; github 30 pass, 6 fail, 13 errors; in both the same test ids before and after | "no upstream test that passes before the patch fails after it (selection: …)" |
| Arch: "full container template-build pipeline" and "Real Arch template build e2e" (the lane's `qubes-builder-archlinux-e2e.log`) | that log is `00_prepare.sh`, `prepare-chroot-base` and the key lines of step 04 in a rootless container with `chattr` only logged, plus a real-`chattr` test of `00_prepare.sh` alone | name the steps and the lab assists; the complete scripts as real root are in my `logs/27-arch-builder-lifecycle-vm.post.log` |
| Arch remediation section | works as written on the booted r4.3 image; five additions needed, most for 4.2 | `fixups/SUMMARY.remediation-text.r2-fixup.diff` |
| Arch remediation: "`/etc/fstab` mounts an empty `ramfs` … at boot" as a general statement | seen in every lab boot of the r4.3 image; on the r4.2 image the RAM disk was missing in 8 of 11 lab boots (KVM; not tested under Qubes) | part of the diff above |
| Windows tool: "live enterprise link regex evaluation" | the lane's test uses a sample page inside the test file | "runs the link pattern on a sample page"; a live check is in my `logs/50-qvm-create-windows-qube.log` |
| python-hid: "against both mock `hidapi` and bundled `hidapi/linux/hid.c` (`10/10` … PASS …)" | the 10 cases run against the mock; the bundled library is only compiled | "10 of 10 cases against a mock library; the bundled library compiles" |
| "all 12 test suites deterministically transition pre-fix FAIL -> post-fix PASS" | holds for the suites as the lane ran them (I re-ran all 12). One gap: for builderv2 the lane's pre-fix log holds 6 tests (6 fail) and its post-fix log 16 (16 pass). The 10 new host-side git tests have no pre-fix run and cannot have one: their file imports the new helper, so on upstream it stops at the import before any test runs (`logs/47-builderv2-lane-tests-per-file.log`). The lane's one github test for the same code fails on upstream in the same way, at the import | "6 fail before, 16 pass after", and add a before/after test that runs on both trees, for example `tests/builder/r2_bv1_matrix.py` |
| "3 audited repositories verified clean with zero patches required" | the Round-2 directory holds no evidence for it (not reviewed by me in either round) | "no patch produced for …" unless the evidence is linked |
| Ledger column "Post-`git am` SHA" | a reader cannot reproduce a commit id; my `git am` gives other ids | list the tree ids (given under "Formal checks") |

## Kinds of evidence used (keep them apart when quoting)

- **Published artifact, booted:** the two Arch template images under plain KVM. Not a Qubes boot.
- **Real scripts as real root in a throw-away virtual machine:** the Arch builder steps, upstream and patched.
- **Real scripts in containers:** builderv2 and builderv2-github lint, upstream tests, real fetches with the tree's own
  fetch script.
- **Source-bound tests with real git:** the hostile and honest tree matrices. No real fetch environment was compromised.
- **Sanitizer builds and unit-level tests:** vchan (real sockets), virtgpu and gui-rust (mock transports), pecheck,
  python-hid (mock library).
- **Real script with stubbed dom0 tools:** `qvm-create-windows-qube`.
- **Reading only:** marked where it occurs.
- **Not used at all:** dom0 and the live Qubes OS 4.3.2 lab. Nothing in this review is a live-lab result, and I make no
  statement about the lab's package state.

## Lab assists

- Booted templates: a generic Ubuntu kernel started directly by QEMU instead of dom0's VM kernel; `/dev/mapper/dmroot`
  created by the kernel (dm-init) instead of the Qubes initramfs; no dom0, so `qubes-db` and what depends on it do not
  start (state "degraded"); QEMU user-mode NAT instead of the Qubes updates proxy; a root shell from systemd's
  `debug-shell` unit on a second serial port; `systemd.mask=dev-xvdc1.swap`; test scripts on a read-only extra disk.
- Test packages: built and signed in a stock Arch container without network; offered through a local repository with
  the template's `[options]` section and its `10-qubes-options.conf`; the template's repository sections left out for
  that one call.
- Builder run: the published r4.3 image serves as an Arch system with real root; for the upstream tree the guest's own
  `/etc/pacman.d` was moved aside first, so that the build host has none, like a Fedora builder; logging wrappers
  around the outer `mount` and `chattr`.
- Containers: rootless podman with private storage in my work area; the Fedora 42 image is a copy of the one the
  `verify-fable-v3-unified` review built; stock Arch and Fedora 45 images.
- virtgpu: virglrenderer version reported as 1.3.0; `ulimit -v` for the two large requests. gui-rust: stub `libvchan`.
- `qvm-create-windows-qube`: stub dom0 tools; the `qvm-run` stub runs the command string with a real shell.
- Webhooks: Flask's test client.
- Re-run of the lane's remediation test: four lines changed (`diff` against
  `tests/lane_test_archlinux_user_remediation.reviewer-paths.sh`): work directory in my work area, the download URL
  replaced by my verified copy of the same package, the signing key taken from my clone of qubes-secpack, and its
  `podman system reset` replaced by removing the private storage directory. The script's runtime directory is a fixed
  path, `/run/user/<uid>/e4r2-j3`; my re-run used it too and removed it afterwards.
- The lane's two builderv2 test files were also run directly on the lab host, as the lane ran them, with a throw-away
  home directory (`logs/47-builderv2-lane-tests-per-file.log`).

## Not tested

- Anything in dom0 or in the live Qubes lab; a boot of any template under Qubes; an AppVM based on a remediated template.
- A network attack on a template. An Arch template kept up to date for years. Other published Arch template builds.
- A template build driven by qubes-builderv2; booting the image built in section 1a.
- A real compromised fetch environment; `qb` end to end with a container or Qubes executor (upstream's 12 and 19
  tests that need one fail in my container with and without the patches).
- Real signing tools on a truncated file (Round 1: stub signer).
- `qubes-virtgpu-host` with a real guest and renderer; a real GUI daemon for `qubes-gui-rust`.
- `qvm-create-windows-qube` in dom0; `install.sh` through `qvm-run`; a real ISO download.
- The qrexec test suite against the vchan patch.
- The second adversarial review required by the workspace rules (direct `google/gemini-4-carbon`). This file is the
  Fable review only.

## Incidents and housekeeping

- **Nothing was written to `/srv/qubes-lab/repos/`, `/srv/qubes-lab/tracker/`, dom0 or `lane-e4-round2/`.** I ran no git
  command in `/srv/qubes-lab/repos/` (only `cat`, `grep` and `find`); all clones come from GitHub into `upstream/` and are
  copied with `--no-hardlinks`. The lane's runners were started from my copy with their work directory pointed at my
  scratch. At the end the lane directory still matches its 62 checksums and holds no file newer than my copy.
- **Four results of mine were wrong or broken because of my own test setup. They are kept and marked, not deleted. Do
  not cite them.**
  - `logs/21-arch-remediation-r43-booted-template.run1-INVALID-harness-bug.log`: my clean-up left the test package
    installed, so later lines said "installed: YES" for a package that pacman had refused. Fixed, whole run repeated.
  - `logs/27-arch-builder-lifecycle-vm.attempt1-post-only-harness-problem.log`: a program in the build read my end
    marker from the terminal, so the harness hung. Repeated with standard input from `/dev/null`; same results.
  - In the three booted remediation logs (numbers 21, 22 and 23) a line of my harness text explained pacman's
    "command failed to execute correctly" as a Qubes hook. That was a wrong guess: it is the stock PackageKit hook
    finding no D-Bus in the lab boot (`logs/25-arch-r43-boot-mount-probe.log`). A correction is at the top of each of
    the three files; nothing below it was edited.
  - `logs/34-vchan-kernel-poll-probe.attempt1-probe-bug.log`: the probe's own buffer was too small, two of its four
    cases aborted. Fixed and repeated.
- One probe of the r4.2 boot (`logs/24-arch-r42-boot-mount-probe.log`) reported the RAM disk as mounted while the run
  before it had not. I followed that up instead of picking one: `logs/26-arch-lab-boot-mount-state.log` and
  `logs/28-arch-r42-lab-boot-cause.log` show that it differs from boot to boot, and the cause I found.
- One of my launch commands never reached the host (connection timeout) and was sent again. Nothing ran twice.
- No `sudo` was used on the lab host. Real root exists only inside the throw-away virtual machines. At most two of
  them ran at the same time (3 GiB each); the lab's Qubes machine was not touched.
- Key material: the key files I copied out of the two published images were shredded after signing the test packages.
  The signed test packages, the extracted template images and the downloaded template packages are deleted (they are
  attack material for anyone still running these templates). They can be rebuilt with `tests/vm/build_rogue_repo.sh`.
- Clean-up done: the whole `scratch/` directory is gone. That covers every Cargo `target/` directory and my private
  Cargo cache, the virtual machine overlays and payload images, the private container storage, the extracted images,
  the downloaded packages and kernel, and all test work directories. The lane's tests leave `gpg-agent` processes
  behind; the 12 that ran with a home directory inside my work area were stopped (each checked by its command line
  first). Left in the work area:
  0 `target/` directories, 0 key files or signed packages of mine; the only private-key files are upstream's own test
  fixtures inside my clones of `qubes-builderv2` and `qubes-builderv2-github`.
  Kept: `review.md`, `fixups/`, `combined/`, `logs/`, `tests/`, `interdiff/`, `snapshot/`, `upstream/` (my GitHub
  clones), `wt/` and `am/` (the trees), `v3fix/`. To run the booted tests again, see `tests/README.md`.

## Where things are

- `fixups/qubes-builderv2.review-fixup.diff`, `fixups/qubes-builderv2-github.review-fixup.diff`: the two fixups of
  `verify-fable-v3-unified`, unchanged. `fixups/qubes-builderv2-github.r2-rebased-fixup.diff`: the second one with the
  line numbers of the lane-e4-round2 tree (same change). `fixups/qubes-core-vchan-socket.r2-fixup.diff`: mine.
- `fixups/SUMMARY.remediation-text.r2-fixup.diff`: replacement text for the remediation section of the lane's
  `SUMMARY.md`.
- `combined/<repo>.patch`: lane commit + fixup as one commit, for the three patches that need a change.
- `logs/`: every log named above. `logs/80-fixups-and-combined-patches.log` shows that each fixup applies and that each
  combined patch reproduces the tree I tested. `logs/90-raw-test-outputs.tar.gz` holds the 62 raw output files of the
  container and Rust runs that the numbered logs summarise.
- `tests/`: my test scripts. `tests/vm/` drives the booted templates, `tests/builder/` the two builder repositories,
  `tests/vchan/` and `tests/rust/` the C and Rust runs.
- `wt/<repo>/pre`, `post`, `alt`: upstream, lane patch, lane patch + fixup. `interdiff/`: Round-1 recommendation
  against Round 2.
- `SHA256SUMS.txt`: checksums of this file, the fixups and the combined patches.
- `review.d/`: the section files and the script that builds this file. The script inserts the fixup diffs unchanged.
