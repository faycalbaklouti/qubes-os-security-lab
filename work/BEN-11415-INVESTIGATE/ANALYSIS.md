# QubesOS/qubes-issues#11415: root cause, fix plan and R4.4 test setup

Lane BEN-11415-INVESTIGATE, 15 Dec 2026, for the writer lane BEN-11415-FIX. Analysis only: no patch was written here.

## 1. Result in short

On R4.4, every `grub2-mkconfig` run on a dom0 that has **anti-evil-maid** installed prints GRUB 2.12's deprecation warnings. AEM's grub.d script `/etc/grub.d/19_linux_xen_tboot` still sorts its Xen and kernel lists with `version_find_latest`. GRUB 2.12 made that helper and its two sub-helpers print a warning on every call. linux-pvgrub2, the package the issue title names, isn't involved: it isn't in ben's transaction, ships no grub.d script and runs no scriptlet.

The count reaches thousands for three reasons that multiply:

1. The script makes a quadratic number of helper calls per run. With X Xen files and K dom0 kernels, one run makes X+X·K `version_find_latest` calls, X(X+1)/2+X·K(K+1)/2 `version_test_gt` calls and X(X-1)/2+X·K(K-1)/2 `version_test_numeric` calls. AEM's Xen filter counts `xen-4.22.0.config` and the `xen-4.22.gz` symlink as Xen images, so X=3 on a stock R4.4 dom0. With ben's K=5 kernels, that is 18+51+33 = 102 lines per run.
2. ben's transaction ran `grub2-mkconfig` twice: once in the old xen-hypervisor's `%postun` and once in the new kernel's `%posttrans`, via `kernel-install` and `80-grub2.install`.
3. dnf5 reprints the whole scriptlet output on every progress redraw. When that output is taller than the terminal, each redraw leaves another full copy in the scrollback. ben's log holds 42 copies (4 + 38): 42 × 102 = 4,284 warning lines.

The fix belongs in QubesOS/qubes-antievilmaid. It ports GRUB's own fix for the same template, upstream `32d97497` "templates/linux_xen: Fix quadratic algorithm for sorting menu items", to `19_linux_xen_tboot`. That port has two catches, covered in section 5:

- The reverse sort must not rely on `version_sort -r`. GRUB 2.06 (R4.2 and R4.3) ignores the option there and sorts oldest first, and AEM's main branch is CI-built for R4.2 and R4.3.
- The Xen order changes for the `xen-4.22.gz` symlink alias. Kernel order stays the same.

There is a second reason to fix this now. GRUB 2.14 removed the helpers. With them removed from the library, `grub2-mkconfig` on an AEM system exits 127 and writes no config (simulated in the lab, section 4.7).

## 2. What ben's log shows

Log: https://github.com/user-attachments/files/36349420/install.txt (6,243 lines, copy in `logs/ben-install.txt`, analysis in `logs/ben-log-blocks.txt`).

| Helper | Lines in the log | Per copy |
|---|---|---|
| `version_find_latest()` | 756 | 18 |
| `version_test_gt()` | 2,142 | 51 |
| `version_test_numeric()` | 1,386 | 33 |
| Total | 4,284 | 102 |

Every warning sits in the scriptlet output of two scriptlets, each shown many times:

| Scriptlet | Copies in the log |
|---|---|
| `%postun` of `xen-hypervisor-2001:4.22.0-1.17` (the replaced package) | 4 |
| `%posttrans` of `kernel-1000:6.18.66-2.qubes.33` | 38 |

Each copy shows the output of one `grub2-mkconfig` run, cut to 77 columns (an 80-column terminal). Inside a copy the pattern is fixed. First come 3 outer rounds, one per Xen file. Each round makes one `version_find_latest` over 3, 2 or 1 Xen files, then 5 kernel picks over 5, 4, 3, 2 and 1 kernels, each printing "Found linux image". Then come 10 more "Found linux image" lines without warnings: 2 Xen files × 5 kernels from GRUB 2.12's own `20_linux_xen`, which already uses `version_sort`. Only a script running before `20_linux_xen`, with a Xen-times-kernel loop on `version_find_latest`, fits this pattern. Among Qubes packages that is AEM's `19_linux_xen_tboot`, and section 4.4 reproduces ben's copy line for line.

Head of the first copy (log lines 195-216):

```
>>> Running %postun scriptlet: xen-hypervisor-2001:4.22.0-1.17.fc41.x86_64
>>> Finished %postun scriptlet: xen-hypervisor-2001:4.22.0-1.17.fc41.x86_64
>>> Scriptlet output:
>>> Generating grub configuration file ...
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead
>>> Found linux image: /boot/vmlinuz-7.4.0-0.rc6.1.qubes.1001.fc41.x86_64
>>> Found initrd image: /boot/initramfs-7.4.0-0.rc6.1.qubes.1001.fc41.x86_64.
```

## 3. Root cause, with permalinks

### 3.1 The calling code

QubesOS/qubes-antievilmaid at `c085d776c499618cffbb4de062a43c39dd85920d` (main and release4.3 are both this commit, "version 4.2.1", 21 Aug 2024; fetched 15 Dec), file `etc/grub.d/19_linux_xen_tboot`. It is a copy of GRUB's old `20_linux_xen` adapted for tboot.

- Xen list, lines 178-189: https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/etc/grub.d/19_linux_xen_tboot#L178-L189. `file_is_not_sym` drops only `*/xen-syms-*`, so `xen-4.22.0.config` and the `xen-4.22.gz` symlink are both in the list (X=3).
- Outer loop, lines 220-222: https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/etc/grub.d/19_linux_xen_tboot#L220-L222
  ```
  while [ "x${xen_list}" != "x" ] ; do
      list="${linux_list}"
      current_xen=`version_find_latest $xen_list`
  ```
- Inner loop, lines 233-234: https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/etc/grub.d/19_linux_xen_tboot#L233-L234
  ```
      while [ "x$list" != "x" ] ; do
  	linux=`version_find_latest $list`
  ```
- The list-shrinking lines that drive both loops, lines 286 and 291: https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/etc/grub.d/19_linux_xen_tboot#L286 and https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/etc/grub.d/19_linux_xen_tboot#L291

The package ships this file unchanged except for the first line: Fedora's build rewrites `#! /bin/sh` to `#!/usr/bin/sh` (`logs/aem-script-git-vs-shipped.diff`). The installed file in `anti-evil-maid-4.2.1-1.1.fc41` (rdevel current-testing) has sha256 `ff12baec706606d7654f5cf88b552a6fbb58bba2c2956ae82abf3cdca7570596`, and a rebuild of `c085d77` gives the same hash (section 4.6). The spec installs the file (`anti-evil-maid.spec.in` line 57) and runs `grub2-mkconfig` itself in `%post` (lines 70-77): https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/anti-evil-maid.spec.in#L57-L77

No other repository in the audited set calls them. A `git grep` over the default branch of every checkout in `/srv/qubes-lab/repos` (204 entries) found only this script and two items that don't affect ben:
- `qubes-vmm-xen-unified` `25_unified_xen_linux` line 186 (section 7).
- A Fedora patch in qubes-linux-pvgrub2 that edits the helper itself.

### 3.2 Where the warning comes from

- GRUB removed the helpers in July 2022, after moving its own templates to `version_sort -r`. The relevant upstream commits are:
  - `99e05ab555f0` 10_linux: https://git.savannah.gnu.org/cgit/grub.git/commit/?id=99e05ab555f013b5ce45a3fd04f8ccd5f4e5bf95
  - `32d97497cb95` 20_linux_xen: https://git.savannah.gnu.org/cgit/grub.git/commit/?id=32d97497cb9558d204385d3ff7f0125460e84a87
  - `a79c567f6b58` removal: https://git.savannah.gnu.org/cgit/grub.git/commit/?id=a79c567f6b5820a8795c273a9eaabd06a1f92b29
- Julian Andres Klode brought them back with a warning for 2.12 only, so that third-party scripts would keep working ("Then users will have time to fix their scripts without systems breaking immediately"): `e7a831963e30`, https://git.savannah.gnu.org/cgit/grub.git/commit/?id=e7a831963e30c6d9c61027a97e50388856c68d03
- He removed them again after the 2.12 release: `04d2a50f31c4`, https://git.savannah.gnu.org/cgit/grub.git/commit/?id=04d2a50f31c4f29a451b507aefe02bf0798b534b. They are absent from grub-2.14 and master (`b07cc37ca64f`, 13 Mar 2026).
- The warning lines in 2.12, at lines 249, 273 and 291: https://git.savannah.gnu.org/cgit/grub.git/tree/util/grub-mkconfig_lib.in?h=grub-2.12#n247
- R4.4 dom0 ships GRUB 2.12 (qubes-grub2 main `a5cc7a29b574`, `version` 2.12, installed as `grub2-tools-2.12-1.5.fc41`). R4.3 ships 2.06 (qubes-grub2 release4.3 `00e34f13235d`, `grub2-tools-2.06-8.fc41`), which has no warnings. That is why the noise appeared with R4.4.

### 3.3 What runs `grub2-mkconfig` during an update

- The old xen-hypervisor's `%postun`: `xen.spec.in` lines 798-807, https://github.com/QubesOS/qubes-vmm-xen/blob/9b0525df4bcc56954bce94730ff4021fa9b9393a/xen.spec.in#L798-L807
- The kernel's `%posttrans` runs `kernel-install add`. That runs `/usr/lib/kernel/install.d/80-grub2.install` from `qubes-core-dom0-linux-kernel-install`, whose source is `system-config/kernel-grub2.install`: https://github.com/QubesOS/qubes-core-admin-linux/blob/f2120f69f8fa906698d994c68880c48a2ee87ddd/system-config/kernel-grub2.install#L21-L28. Fedora's `99-grub-mkconfig.install` exits early on x86.
- Installing or upgrading anti-evil-maid itself runs `grub2-mkconfig` in its `%post`.

### 3.4 Why dnf5 repeats the output

In a pty sized 80×24 (lab, dnf5 <public-ip>), each repeated copy is preceded by `ESC[57A` or `ESC[58A`: dnf5 moves the cursor up the height of the scriptlet block and reprints the progress bar with all its messages. A 24-row terminal can't move the cursor 57 rows up, so the rows that already scrolled off stay in the scrollback and every redraw adds another copy. The raw pty stream of the kernel reinstall in section 4.5 holds exactly 6 copies of one run's 9/15/6 warnings, but `grub2-mkconfig` ran once. Upstream dnf5 work on how scriptlet messages are rewritten: https://github.com/rpm-software-management/dnf5/issues/1611 (open; it covers flickering when scriptlet messages are rewritten, not the scrollback copies exactly). This is a dnf5 display matter. Removing the warnings is what Qubes can fix, and it also shrinks the block that dnf5 repeats.

### 3.5 What is not the cause

- linux-pvgrub2 (issue title). ben's transaction has no grub2-xen package (34 packages, grep for `pvgrub|grub2` in the log finds none). `grub2-xen.spec` has no scriptlets, and `%files` holds only the pvgrub2 images and the xen GRUB modules: https://github.com/QubesOS/qubes-linux-pvgrub2/blob/b39598f0530ec1d2d956f61e12eb8a68b259d067/grub2-xen.spec#L458. Its Fedora patch `0217-Minimize-the-sort-ordering-for-.debug-and-rescue-ker.patch` changes `version_test_gt` inside its own build tree and isn't shipped to dom0.
- A stock R4.4 dom0 without AEM prints no warning at all (section 4.1).

## 4. Reproduction on R4.4

Environment: private nested lab `b11415` on aws4. The host boot_id was `f5499e3c-8777-430a-b19c-e05bdad32330`, the dom0 boot_id `df3e15fc-a029-4bc6-80a9-50d5f536f28e`. dom0 ran "Qubes release 4.4.1 (Rdevel)", Linux 6.18.66-2.qubes.33.fc41, Xen 4.22.0, `grub2-tools-2.12-1.5.fc41`, dnf5 <public-ip> and coreutils 9.5-12.fc41, BIOS boot, with KSM on at L0 (irrelevant here: no timing or memory claims). Base image `/srv/e2e/base/base-r44dev-20261214.qcow2` (sha256 `bba5bd4b...249eff1b`). The lab was removed at 00:39 UTC. All dom0 logs are in `logs/dom0/`, the replays in `logs/`.

| Step | Command (dom0 unless noted) | Result |
|---|---|---|
| 4.1 stock | `grub2-mkconfig -o stock.cfg` | 0 warnings (`stock-mkconfig.log`) |
| 4.2 install AEM, real path | `qubes-dom0-update --enablerepo=qubes-dom0-current-testing -y anti-evil-maid` in an 80×24 pty | installed `anti-evil-maid-4.2.1-1.1.fc41`; its `%post` printed the warnings; raw stream 120/194/74; the replayed terminal holds 10 copies of the block (87/149/63 lines) |
| 4.3 one run, real `/boot` (X=3, K=2) | `regress.sh before` (real part) | 9/15/6, as the formula predicts |
| 4.4 one run, ben's 5 kernels | `regress.sh before` (fixture part) | 18/51/33 and 25 "Found linux image"; all 155 lines identical to ben's last copy |
| 4.5 ben's trigger | `qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=reinstall -y kernel-6.18.66-2.qubes.33.fc41` in an 80×24 pty | one `grub2-mkconfig` run, raw stream 54/90/36 = 6 copies, 6 copies in the scrollback |
| 4.6 build path check | `build-aem.sh` of unmodified `c085d77`, then `dnf --disablerepo='*' upgrade -y` of it in an 80×24 pty | built script sha256 `ff12baec...` equal to the shipped one; 4 copies again; harness output byte-identical to 4.3 and 4.4 |
| 4.7 GRUB 2.14 simulation | `grub2-mkconfig` with a copy of the library minus the three helpers bind-mounted over the real one | `19_linux_xen_tboot: line 222: version_find_latest: command not found`, exit 127, no config written |

### 4.1 Stock dom0 (`logs/dom0/stock-mkconfig.log`)

```
dom0 boot_id=df3e15fc-a029-4bc6-80a9-50d5f536f28e date=2026-12-15T00:15:36Z
rc=0
Generating grub configuration file ...
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Adding boot menu entry for UEFI Firmware Settings ...
done
deprecated lines: 0
```

The stock `/etc/grub.d` holds only grub2-tools and fwupd scripts (`10_linux` isn't executable). `/boot` has `xen-4.22.0.gz`, `xen-4.22.0.config` and the symlink `xen-4.22.gz -> xen-4.22.0.gz`.

### 4.3 and 4.4 Harness counts (`logs/dom0/regress-before.log`)

```
label=before dom0 boot_id=df3e15fc-a029-4bc6-80a9-50d5f536f28e date=2026-12-15T00:26:49Z
grub2-tools-2.12-1.5.fc41.x86_64
anti-evil-maid-4.2.1-1.1.fc41.noarch
ff12baec706606d7654f5cf88b552a6fbb58bba2c2956ae82abf3cdca7570596  /etc/grub.d/19_linux_xen_tboot
real rc=0
ben-set rc=0
== before-real counts
version_find_latest 9
version_test_gt 15
version_test_numeric 6
Found_linux_image 10
1f4027c507610d8d1d1398d5a6b6ce7fa9359f997771cfc86699698b22e1adc4  .../before-real.cfg
== before-ben counts
version_find_latest 18
version_test_gt 51
version_test_numeric 33
Found_linux_image 25
88fe7e47ba9edb9c32d1b22fe1a49ffbfb8cdac375968bfa3a9da7b4b5178dca  .../before-ben.cfg
```

The fixture (`make-fixture.sh`) is a `/boot` copy on the root LV with ben's five kernel names: empty `vmlinuz` and `initramfs` files, plus real `config-*` copies so the CONFIG_XEN_DOM0 check passes. It has the real Xen layout, and `grub2-mkconfig` runs on it in a private mount namespace (`unshare -m` plus `mount --bind`), so the real `/boot` is never touched. Because the fixture sits inside LUKS, `grub2-probe` adds `error: disk lvmid/...` lines there. With those removed and the lines cut to dnf5's width, all 155 lines equal ben's last copy (`logs/fixture-vs-ben-copy.txt`). Two runs give byte-identical configs (`regress-before2.log`), and all generated configs pass `grub2-script-check`.

### 4.5 ben's trigger, as a user sees it (`logs/rendered-kernel-reinstall-80x24.txt`, head)

```
>>> Running %posttrans scriptlet: kernel-1000:6.18.66-2.qubes.33.fc41.x86_64
>>> Finished %posttrans scriptlet: kernel-1000:6.18.66-2.qubes.33.fc41.x86_64
>>> Scriptlet output:
>>> Generating grub configuration file ...
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.
>>> Running %posttrans scriptlet: kernel-1000:6.18.66-2.qubes.33.fc41.x86_64
```

The last line is the next redraw starting while the first copy is still incomplete.

### 4.7 GRUB 2.14 simulation (`logs/dom0/grub214-sim-full.log`)

This simulates only the library: three function bodies are deleted from a copy of the R4.4 library. It isn't a GRUB 2.14 package.

```
1f4027c507610d8d1d1398d5a6b6ce7fa9359f997771cfc86699698b22e1adc4  /boot/grub2/grub.cfg
Generating grub configuration file ...
/etc/grub.d/19_linux_xen_tboot: line 222: version_find_latest: command not found
grub2-mkconfig exit status=127
ls: cannot access '.../sim214.cfg': No such file or directory
-rw------- 1 root root 3968 Dec 15 00:38 .../sim214.cfg.new
1f4027c507610d8d1d1398d5a6b6ce7fa9359f997771cfc86699698b22e1adc4  /boot/grub2/grub.cfg
```

So once dom0 moves past GRUB 2.12, every kernel or Xen update on an AEM system would leave `grub.cfg` unchanged, and new kernels wouldn't appear in the boot menu.

## 5. Fix shape (in words; the writer writes the code)

Repository QubesOS/qubes-antievilmaid, branch main (R4.4 builds main per qubes-builderv2 `example-configs/qubes-os-main.yml` lines 6, 16 and 202 at `12fc331b832e`; R4.3 builds release4.3 per `qubes-os-r4.3.yml` lines 4 and 192). Only one file changes: `etc/grub.d/19_linux_xen_tboot`. The change mirrors GRUB upstream `32d97497` on `20_linux_xen` (quoted in section 3.2), applied to the same loop structure:

1. After line 216 (`submenu_indentation=""`) and before line 218 (`is_first_entry=true`), build both lists once, sorted newest first, with upstream's `.old` trick. Upstream's comment explains it: "Temporarily replace the '.old' suffix by ' 1' and append ' 2' for all other files to order the '.old' files after their non-old counterpart in reverse-sorted order". The pattern is `echo ${list} | tr ' ' '\n' | sed -e 's/\.old$/ 1/; / 1$/! s/$/ 2/' | <reverse version sort> | sed -e 's/ 1$/.old/; s/ 2$//'`, once for `xen_list` and once for `linux_list`. Upstream names the results `reverse_sorted_xen_list` and `reverse_sorted_linux_list`.
2. Lines 220-222 (`while [ "x${xen_list}" != "x" ] ; do`, `list="${linux_list}"`, ``current_xen=`version_find_latest $xen_list` ``) become one line: `for current_xen in ${reverse_sorted_xen_list}; do`.
3. Lines 233-234 (`while [ "x$list" != "x" ] ; do`, ``linux=`version_find_latest $list` ``) become `for linux in ${reverse_sorted_linux_list}; do`.
4. Delete line 286, the `list=...grep -vx $linux...` shrink (and the blank line 285 before it, as upstream did), and line 291, the `xen_list=...grep -vx $current_xen...` shrink.

Nothing else in the loop bodies changes. Upstream's diff is 10 insertions and 8 deletions, so this one should be about the same size.

**The reverse sort step is the one place where a literal port is wrong for this repository.** Upstream uses `version_sort -r`. But `version_sort` passes its arguments to `sort` only since `99e05ab5` (GRUB 2.12): GRUB 2.06's version runs `LC_ALL=C sort -V` and drops `-r`. That was checked in the shipped R4.3 `grub2-tools-2.06-8.fc41`: https://git.savannah.gnu.org/cgit/grub.git/tree/util/grub-mkconfig_lib.in?h=grub-2.06#n203. On a real R4.3 dom0 (shared lab aws4-lab-dom0, boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, `logs/r43-order.log`), `version_sort -r` put the oldest kernel (6.6.110) and the oldest Xen (4.19) first, which would make the default AEM entry boot the oldest kernel. `version_sort | tac` gives the newest-first order on both 2.06 and 2.12. AEM main is CI-built for r4.2 and r4.3 only (`.gitlab-ci.yml` lines 11-19, https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/.gitlab-ci.yml#L11-L19), and release4.3 is the same commit as main today. So I recommend reversing with `version_sort | tac`, with one sentence in the commit message saying why. `tac` is in coreutils, which the spec already requires (`coreutils >= 8.25-2`). If the writer or a reviewer prefers the literal `version_sort -r`, the PR must say the script then needs GRUB 2.12's library and that release4.3 must not take it.

**Output change.** The kernel order is identical to the old helper's for every list tested: ben's 5 kernels, the lab's 2, R4.3-style names, and a `.old` kernel (`logs/dom0/order-test.log`, `logs/r43-order.log`). The Xen order isn't. The old helper compared the part after the first `-` with file-suffix-aware `sort -V`, while the new pipeline sorts whole paths. On the stock Qubes layout:

| | Old order (now) | New order (fix) |
|---|---|---|
| Xen files | `xen-4.22.0.gz`, `xen-4.22.0.config`, `xen-4.22.gz` | `xen-4.22.gz`, `xen-4.22.0.gz`, `xen-4.22.0.config` |

The new order is the one GRUB 2.12's own `20_linux_xen` already uses on R4.4. The stock menu lists "Xen hypervisor, version 4.22" before "4.22.0", and its default entry loads `multiboot2 /xen-4.22.gz` (`logs/dom0/stock.cfg` lines 170 and 178). After the fix, the AEM simple entry loads `module /xen-4.22.gz` instead of `/xen-4.22.0.gz`, and the first AEM Xen submenu becomes "4.22". Both paths are the same file, and with two Xen releases installed the newest one still comes first. The generated config is therefore not byte-identical in the AEM block: the Xen submenus that are aliases of each other swap places. Everything outside the AEM block must stay byte-identical.

I infer, but did not test, that tboot measurements and AEM unsealing are unaffected. GRUB's multiboot `module` passes only the words after the file name, which start with `placeholder`, so the path isn't part of the measured module string, and the content is the same file. Testing that needs TXT and TPM hardware.

An order-preserving variant is possible: sort on the same key the old helper used, the path after its first `-`, as a stable reverse `sort -V` over a key field. It needs Qubes-only logic that differs from upstream, and `version_sort` can't carry the options on 2.06. I don't recommend it unless a reviewer asks for byte-identical AEM output.

## 6. Risks checked

| Risk | Finding |
|---|---|
| POSIX sh vs bash | The script is `#!/bin/sh` (shipped as `#!/usr/bin/sh`; dom0's sh is bash). Upstream's pipeline is POSIX. `tac` isn't POSIX but is GNU coreutils, already a spec dependency. No bashisms may be added. |
| `version_sort` present in what R4.4 ships | Yes: `grub2-tools-2.12-1.5.fc41` line 207, with `"$@"`. It is also present without arguments in 2.06 and still present in 2.14. |
| Same branch built for R4.3 with older GRUB | R4.3 builds release4.3, but main's CI builds r4.2 and r4.3 packages. With `version_sort -r` the result is silently wrong on GRUB 2.06; with `version_sort \| tac` it is correct on both. |
| Empty Xen list | Old: the while loop doesn't run. New: the pipeline yields an empty string and the for loop doesn't run. The kernel list can't be empty there (line 174 exits first). |
| `set -e` | No new command can fail. |
| Lint | AEM CI doesn't lint `etc/grub.d`. Baseline: `shellcheck -s sh` 0.9.0 gives 70 findings on the unmodified file (30 SC2086, 23 SC2006, 8 SC2268, 2 SC3037, 2 SC2154, and one each of SC2034, SC2019, SC2018, SC1091 and SC1010); the fix must add none. |
| Overlap with our own PR | QubesOS/qubes-antievilmaid#49 is open, has no review or comment, and changes only `90anti-evil-maid/*` and `sbin/*`. No conflict, and no review is owed first (C0.3). |
| What pvgrub2 runs at boot | Not touched, so the PV/PVH pvgrub2 boot check doesn't apply. |
| AEM boot itself | Needs TXT and TPM hardware; not testable in the nested lab (see the inference above). |

## 7. Out of scope (tracker follow-ups, not this PR)

- AEM's Xen filter keeps `/boot/xen-*.config`, so AEM generates bogus "Xen hypervisor, version 4.22.0.config with AEM boot" entries that would load the config file as a hypervisor (`logs/dom0/before-real.cfg`, AEM block). GRUB's own `20_linux_xen` skips `*.config`. This bug predates the fix and the fix keeps it; it needs its own change.
- `qubes-vmm-xen-unified` `25_unified_xen_linux` line 186 has the same `version_find_latest` call: https://github.com/QubesOS/qubes-vmm-xen-unified/blob/72758f9ad5e730206c364021e17a29202aa6107a/25_unified_xen_linux#L186. The package isn't in the rdevel or r4.3 repos, and the script exits when `/boot/uki-xen-signed*` is absent, so nobody hits it today. With GRUB 2.14 it would fail the same way. One call per UKI.
- AEM main CI has no devel (R4.4) job, though R4.4 builds main.
- dnf5 repeats tall scriptlet output on every redraw (section 3.4).
- The issue title says linux-pvgrub2. The PR text should say in one sentence that the warnings come from anti-evil-maid's script, so the maintainers can relabel the issue.

## 8. Test plan for BEN-11415-FIX (exact commands)

The tools are in `R/BEN-11415-INVESTIGATE/tools/` on aws, with R = `/srv/qubes-lab/runs/completion-20261212`. The dom0 scripts use `W=/root/completion-20261212/BEN-11415-INVESTIGATE`; keep that path or change the first lines. Run from aws2. `LAB` can be any unused name.

```sh
T=/srv/qubes-lab/runs/completion-20261212/BEN-11415-INVESTIGATE/tools
LAB=b11415f
W=/root/completion-20261212/BEN-11415-INVESTIGATE
D0="ssh -F /srv/e2e/$LAB/vm/mux/ssh_config dom0"

# 8.1 lab (go on only on CAPACITY OK)
ssh aws4 sh /srv/e2e/scripts/lab-capacity.sh 16
ssh aws4 mkdir -p /srv/e2e/$LAB
scp -3 aws:$T/boot-b11415.sh aws4:/srv/e2e/$LAB/boot.sh
ssh aws4 "bash /srv/e2e/$LAB/boot.sh $LAB 2>&1 | tail -4"        # ends with DOM0_READY and BOOT_SCRIPT_DONE (about 70 s)
ssh aws4 "systemctl --user start dom0-mux@$LAB"
ssh aws4 "$D0 'cat /proc/sys/kernel/random/boot_id; rpm -q grub2-tools xen-hypervisor kernel'"   # record the boot_id
ssh aws "tar -C $T -cf - ." | ssh aws4 "$D0 'mkdir -p $W && tar -C $W -xf -'"

# 8.2 before: install the current AEM the way users do, build the fixture, measure
ssh aws4 "$D0 'sh $W/step-b-install-aem.sh'"     # expect anti-evil-maid-4.2.1-1.1.fc41 and nonzero counts
ssh aws4 "$D0 'sh $W/make-fixture.sh >/dev/null && sh $W/regress.sh before'"
# expect real 9/15/6 and ben 18/51/33 with 25 Found lines, as in logs/dom0/regress-before.log

# 8.3 build both packages the spec's way (Fedora 41 container, podman on aws4)
scp -3 aws:$T/build-aem.sh aws4:/srv/e2e/$LAB/build-aem.sh
ssh aws4 "bash /srv/e2e/$LAB/build-aem.sh https://github.com/QubesOS/qubes-antievilmaid c085d776c499618cffbb4de062a43c39dd85920d .1.fc41.t1 /srv/e2e/$LAB/build-ctrl"
#   must print ff12baec706606d7654f5cf88b552a6fbb58bba2c2956ae82abf3cdca7570596 for 19_linux_xen_tboot
# copy the fix branch to aws4 as a full bundle made in a non-shallow clone (git bundle create fix.bundle <branch>;
# scp fix.bundle aws4:/srv/e2e/$LAB/), or as a checkout path; build-aem.sh clones whatever git accepts:
ssh aws4 "bash /srv/e2e/$LAB/build-aem.sh /srv/e2e/$LAB/fix.bundle <fix-commit> .1.fc41.t2 /srv/e2e/$LAB/build-fix"
#   it prints the commit and tree hash it built; put both in the lane note

# 8.4 after: install the fixed build through dnf in an 80x24 pty, measure, compare
ssh aws4 "$D0 'cat > $W/fix.rpm' < /srv/e2e/$LAB/build-fix/rpmbuild/RPMS/noarch/anti-evil-maid-4.2.1-1.1.fc41.t2.noarch.rpm"
ssh aws4 "$D0 'sh $W/step-c-install-build.sh $W/fix.rpm after'"
# expect: raw stream counts 0 0 0 for all three helpers; regress counts 0 0 0 for real and ben;
# Found_linux_image unchanged (10 and 25); "DIFFERS" for both cfgs, but only inside the AEM block:
ssh aws4 "$D0 'sh $W/compare.sh before after'"
# expect for real and ben: "outside the AEM block byte-identical", the same AEM block line count, grub2-script-check OK
# (tested on before vs the control rebuild: identical outside, 0 changed lines inside)
# expect in the AEM diff: Xen order 4.22 (alias), 4.22.0, 4.22.0.config instead of 4.22.0, 4.22.0.config, 4.22;
# the simple entry's module line moves from /xen-4.22.0.gz to /xen-4.22.gz; kernel order inside every Xen submenu unchanged

# 8.5 ben's trigger with the fix: reinstall the kernel through qubes-dom0-update in an 80x24 pty
ssh aws4 "$D0 'sh $W/step-e-kernel-reinstall.sh'"          # expect 0 0 0 and 1 Generating line per redraw
# optional: render what a user sees (on aws2, needs pyte in a venv)
#   python3 $T/replay.py kernel-reinstall.typescript 80 24 ; python3 $T/render.py kernel-reinstall.typescript 80 24 out.txt

# 8.6 R4.3 check of the exact pipeline from the patch, strings only, on the shared R4.3 lab (no package swap):
#   replace the two pipelines in r43-order.sh with the patch's lines first, then expect newest first for both lists
ssh aws4-lab-dom0 'mkdir -p /root/completion-20261212/BEN-11415-FIX'
ssh aws "cat $T/r43-order.sh" | ssh aws4-lab-dom0 'cat > /root/completion-20261212/BEN-11415-FIX/r43-order.sh'
ssh aws4-lab-dom0 'cat /proc/sys/kernel/random/boot_id; rpm -q grub2-tools; sh /root/completion-20261212/BEN-11415-FIX/r43-order.sh'
ssh aws4-lab-dom0 'rm -rf /root/completion-20261212/BEN-11415-FIX'

# 8.7 optional boot check of the R4.4 lab with the new grub.cfg (normal Xen entry; AEM entries hide without /aem)
ssh aws4 "stat -c %s /srv/e2e/$LAB/vm/com1-boot.log"       # note the size as OFF
ssh aws4 "$D0 'qvm-shutdown --all --wait; systemctl reboot'"
ssh aws4 "VMDIR=/srv/e2e/$LAB/vm LOG_OFFSET=<OFF> BOOT_TIMEOUT=1800 python3 /srv/e2e/scripts/unlock-wait-r44dev.py"   # DOM0_READY

# 8.8 teardown (verify every line)
ssh aws4 "systemctl --user stop dom0-mux@$LAB; kill \$(cat /srv/e2e/$LAB/vm/qemu.pid); sleep 5; pgrep -af 'qemu-system-x86_64 -name qubes-$LAB' || echo gone; rm -rf /srv/e2e/$LAB; sh /srv/e2e/scripts/lab-capacity.sh 16"
```

The canonical builder path wasn't run here: `./qb -c antievilmaid -d host-fc41 package fetch prep build` with a `builder.yml` based on `example-configs/qubes-os-main.yml`, a podman executor, and the component pointed at the fix branch with `verification-mode: insecure-skip-checking`. The spec path above reproduces the shipped file byte for byte, which is what the regression comparison needs.

## 9. Facts for the writer's text

- What users see: on R4.4, `qubes-dom0-update` prints one deprecation warning per helper call in every `grub2-mkconfig` run on systems with anti-evil-maid (102 per run with five kernels, 30 with two), and dnf5 repeats them on redraws; ben's run showed 4,284 lines.
- Who hits it: R4.4 dom0s with anti-evil-maid installed, on every kernel, Xen or AEM update. R4.3 doesn't, because GRUB 2.06 has no warning.
- Cause: `19_linux_xen_tboot` still sorts with `version_find_latest`, which GRUB deprecated in 2.12 and removed in 2.14.
- Fix: sort both lists once, the way GRUB's own `20_linux_xen` does since `32d97497`, with a reverse step that also works with GRUB 2.06.
- Visible change: the AEM Xen entries come out in the same order as GRUB's own menu on R4.4 (the `xen-4.22.gz` alias first); kernel order is unchanged.
- Why now: with GRUB 2.14's library the old script makes `grub2-mkconfig` fail with exit 127 (simulated).
- Verification: section 8 results, plus the lab and package versions.
- References: `Fixes QubesOS/qubes-issues#11415`. The issue title names linux-pvgrub2; one sentence should say the warnings come from anti-evil-maid.
- Kind: `bug`; no security impact. Priority is the judge's call (ben filed it as `P: default`).

## 10. Recreating my lab exactly

```sh
ssh aws4 sh /srv/e2e/scripts/lab-capacity.sh 16                    # CAPACITY OK needed
ssh aws4 mkdir -p /srv/e2e/b11415
scp -3 aws:/srv/qubes-lab/runs/completion-20261212/BEN-11415-INVESTIGATE/tools/boot-b11415.sh aws4:/srv/e2e/b11415/boot-b11415.sh
ssh aws4 'bash /srv/e2e/b11415/boot-b11415.sh b11415'             # overlay on base-r44dev-20261214.qcow2, 8 vCPU, 16 GiB
ssh aws4 'systemctl --user start dom0-mux@b11415'
ssh aws4 "ssh -F /srv/e2e/b11415/vm/mux/ssh_config dom0 'cat /proc/sys/kernel/random/boot_id'"
```

The boot script copies the u34 lab's mux key and known_hosts; the R4.4 base image was saved from that lab, so its dom0 trusts the key. Then follow 8.2 for the AEM state.
