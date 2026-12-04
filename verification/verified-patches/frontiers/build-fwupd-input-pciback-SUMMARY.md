# Fixes and tests: fwupd-qubes, input proxy, dom0 PCI hiding (2026-12-03, revised after review)

This lane turned the lane-2 (`fwupd`, input proxy) and lane-5 (`DOM0-06`)
reports into small patches, one fix per commit, and tested each one before
and after the fix. Everything ran in throwaway containers on the AWS host.
No Qubes OS machine, dom0 or VM was touched, so **nothing below is a live
Qubes OS test**.

None of these issues met the bar for a Qubes Security Bulletin: none was
shown end to end on a real Qubes system.

## Review status

A hostile review by `gemini-4-carbon`
(`/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-fwupd-input-pciback/report.md`)
checked all 21 commits of the first version: **14 PASS, 7 FIX**. All 7 are
fixed in this revision, together with one older upstream bug the reviewer
pointed out. Two of the seven were regressions that my first version
introduced, four were incomplete fixes, and one was a commit message that
claimed too much.

The pciback, input proxy and fwupd tests were run against three trees: the
original code, the version the reviewer saw (kept as branch
`old/fix-security-hardening`), and this revision. Every review finding has
a test that fails on the reviewed version and passes now.

| # | Reviewed commit | What the reviewer found | Confirmed? | What changed | Test (reviewed version → now) |
|---|---|---|---|---|---|
| 1 | `qubes-fwupd` 0001 Debian sync (86ee5b3) | The message said Debian and `--whonix` refreshes "always fail", but this lane's own live test showed that Debian 12 and 13 work. | Yes | 1026897: the message now says only Debian 14 "forky" (jcat 0.2.5) crashes, and that Debian 12/13 and Whonix (jcat 0.2.3) work today. | live log `logs/60-…`, `logs/61-…` |
| 2 | fwupd 0014, UpdateVM lookup (fe736b1) | The `^sys-` name rule was now enforced, so valid UpdateVMs such as `cacher`, `my-vpn` or `anon-whonix` were refused. | Yes. **My first version introduced this.** | 04dce69: any name that qubes-core-admin accepts for a qube is allowed, except dom0. `qubes-prefs` must still succeed. | `accepts_any_valid_qube_name`: 5 of 6 fail → 6 of 6 pass |
| 3 | fwupd 0020, `--url` (48e3601) | `https://cdn.fwupd.org/downloads/…`, the URL in fwupd's own `lvfs.conf` and `lvfs-testing.conf`, was refused. `--url=` was also still found anywhere inside any argument, the program path included. | Yes. The refusal is older than my patch, because the original code refuses that URL too. Only an explicit `--url=` is affected: a plain `qubes-fwupdmgr refresh` never runs this check. | 10897b8: both host names are accepted. Only arguments that start with `--url=` count, the program name is skipped, and the URL must end with a file name (the reviewer asked for that too). | 6 tests: 6 fail → 6 pass |
| 4 | input proxy 0003, `qubes-input-sender` (91748fe) | Without `LC_ALL=C`, `[A-Za-z]` matches letters like `é` under `en_US.UTF-8`, so `qubes.InputMouse+café` was accepted. | Yes | b6ee925: the script sets `LC_ALL=C`. | S09, S10 under `en_US.UTF-8`: fail → pass |
| 5 | input proxy 0006, getopt reset (ce05f24) | `optind = 1` does not make glibc forget a half-parsed option group such as `-xZ`, so the next call misreads `--mouse`. | Yes. The test also shows the memory risk the reviewer mentioned: if the memory of the old arguments is gone, the next call still reads it and crashes (ASan SEGV). | c36df7f: `optind = 0` with glibc, `1` with other C libraries. | `optind_after_cluster_error` and `…_unmapped`: fail → pass |
| 6 | (noted under input proxy 0001; an older upstream bug) | The fuzzing build closes fd 1 (stdout) at the end of every input. | Yes | New commit a734146 keeps fd 1 open in the fuzzing build. | fd 1 closed after the first input → still open after inputs 1 and 2 |
| 7 | pciback 0001, `getargs` (ed3d10ba / 00821d11) | `getargs` prints the option name itself for an option given without `=`, so a bare `rd.qubes.hide_pci` stopped the boot, and a bare `rd.qubes.dom0_usb` emptied the list of USB controllers kept in dom0. | Yes. **My first version introduced this.** The original code handles these cases. | a5f3b4a / bc69056: such lines are skipped with a warning. | C24–C26: fail → pass (they also pass on the original code) |
| 8 | pciback 0002, ID parsing (a24f496 / 943139b) | (a) In `( set -e … ) \|\| …`, only the last failed write was noticed. (b) `resolve_dev` had no `LC_ALL=C`. (c) One bad `rd.qubes.dom0_usb` entry dropped the whole list. | Yes. All three are older upstream behaviour that my first version kept. | (a) New commit f589ef3 / 0d4a2f4 checks every write, and a device that does not exist counts as a failure. (b) and (c) are fixed in 9f60ca2 / 9340235. | (a) C30, C31; (b) C34, U14; (c) C22, C28: fail → pass |

Still missing:

* **No `claude-fable-5-2` review.** This subagent has no way to start other
  agents. The workspace rules require both reviews, so the parent must run
  it before anything is published.
* **Nobody has reviewed the changes in this revision yet.** Treat them as
  unreviewed.

## Results, most important first

How the evidence was gathered (each tier is a different kind of proof):

* **Live:** the package Qubes ships today, run against the real LVFS
  service in a Debian container. This is not a Qubes VM.
* **Real tools:** the real project code plus real external tools (dracut's
  `getarg`/`getargs`, bash, `openssl`, `jcat-tool`, `gcab`, the real
  `qvm-run` argument code, libFuzzer). Only the system boundary is faked:
  sysfs, and the qrexec transport behind `qvm-run`.
* **Unit:** the real code with small fakes in Python or C.
* **Build:** the patches applied by `rpmbuild` / `dpkg-source`, and the
  installed files compared with the source.
* **Kernel source:** read in the current Linux source, not run.

| # | Issue | What breaks for a Qubes user | How it was proven | Before fix → after fix | Suggested placement |
|---|---|---|---|---|---|
| 1 | **FWUPD-01**: `update-heads --whonix` downloads the firmware without Tor | You ask for Tor, but the Heads firmware file (its name includes your laptop model) comes through the normal UpdateVM, over clearnet. | Unit: the real `heads_update()` download path. `qvm-run`, `qubes-prefs` and `xl` are replaced by fakes that record which qube is used; hardware detection and the metadata download are mocked. No network capture was made. This affects Heads hardware only, and the command is marked "EXPERIMENTAL". | `sys-firewall` → `sys-whonix` | Outside the QSB folder until someone confirms it live on Heads hardware with a packet capture. Privacy bug, worth fixing. |
| 2 | **DOM0-06**: `qubes-pciback` command-line handling | If you give `rd.qubes.hide_pci=` (or `rd.qubes.dom0_usb=`) more than once, only the last one counts, and the devices in the others **stay in dom0 with no warning**. A bare `rd.qubes.hide_pci` after a real one throws the value away in the same way. If hiding a device fails (its driver will not unbind, or pciback refuses it), the boot goes on without a word unless it was the last device, so **that device stays with dom0**. A listed address that does not exist (a typo, for example) goes unnoticed in the same way. Upper-case IDs stop the boot. An upper-case or mistyped `rd.qubes.dom0_usb` entry takes every USB controller away from dom0, the one with your keyboard included. | Real tools: the real hook, run the way `dracut-cmdline` runs it, with real bash and the real `getarg`/`getargs` of dracut 103 (Fedora 41, the base of Qubes 4.3 dom0) and dracut 108, against a fake sysfs. A failing write is simulated by making `driver/unbind` a directory. The fake pciback `new_slot`/`bind` files accept every write, so a missing device is caught only by the new existence check. On a real kernel the `bind` write fails for it too (kernel source: `bind_store()` returns `-ENODEV`). | 26 of 53 checks fail → 53 of 53 pass, on `main` and `release4.3`, with both dracut versions (the reviewed version failed 12) | Outside the threat model: dom0 boot hardening |
| 3 | **FWUPD-02a**: Debian packaging is missing Qubes patch 0007 | With an UpdateVM on **Debian 14 "forky"**, `qubes-fwupdmgr refresh` always fails (`FileNotFoundError`). Debian 12 and 13 are not affected. | Live: the signed package `2.0.16-3+deb14u1` from the Qubes repository against live LVFS (2026-12-03 20:47 UTC). The fixed package works, and dom0 accepts what it downloads. | crash → refresh OK | Outside the threat model: availability |
| 4 | **FWUPD-02b**: signature order | If LVFS ever lists its classic signature before the post-quantum one, **every** metadata refresh fails, on every UpdateVM. | Real tools: the real LVFS signatures with only their order swapped (a file made in the lab; LVFS does not serve it today), the shipped packages on Debian 12, 13 and 14, and the dom0 code on Fedora 41 with OpenSSL 3.2. Plus 2 unit tests. | shipped: fails everywhere → fixed: passes everywhere | Outside the threat model: availability |
| 5 | **FWUPD-03**: dom0 cache and `/boot/updates` are group-writable; cached archives are not checked | Any program in dom0 running with the `qubes` group could swap a cached firmware file or the staged Heads ROM. A cached archive was reused without checking its checksum. | Unit: the real code; the directory modes and umask were checked on disk. | 4 of 5 tests fail → 5 of 5 pass | Outside the threat model: dom0-local |
| 6 | **INPUT-01**: device strings reach the qrexec argument unfiltered | A USB device serial number containing spaces, `+`, quotes or odd bytes ends up in the systemd environment file and in the qrexec argument. In dom0 the device path was pasted into a `bash -c` command. **No security impact shown**: the device path comes from the kernel. | Real tools: the real scripts with a fake sysfs, under `en_US.UTF-8`, and a fake `qrexec-client` that runs `-l` through `bash -c` like the real one. | 13 of 23 fail → 23 of 23 pass | Outside the threat model: hardening |
| 7 | **INPUT-02/03/04**: receiver bugs | `--name` aborts the receiver (bad `free()`). Out-of-memory paths dereference NULL. **The OSS-Fuzz harness skipped all mouse, keyboard and tablet handling after the first input**, and closed its own stdout. Default error messages were never printed, `-v` swallowed the next option, and the uinput fd was closed twice. | Unit: C tests with ASan, UBSan and LSan (gcc and clang, Fedora 41 and 44). Real tools: the real fuzzer with coverage counts, and the real fuzzer entry point run twice in one process. | 11 of 12 fail → 12 of 12 pass. Fuzzer coverage 110 → 304 edges; the mouse and tablet event lines go from 0 runs to 4 and 3 | Outside the threat model |
| 8 | **FWUPD-04**: Heads metadata and `--url` | A crafted release version in LVFS-signed metadata could write `firmware.rom` outside `/boot/updates` (this needs an older `/boot/updates/<version>` to exist). A newer release could reuse an older release's checksum. A symlinked `firmware.rom` would be followed. `--url=https://evil/https://fwupd.org/downloads/...` was accepted, while the URLs of fwupd's own LVFS remotes (`https://cdn.fwupd.org/downloads/...`) were refused. | Unit: the real code, real `gcab`, a fake `gcab` for the symlink case, and the `MetadataURI` from the installed `lvfs.conf`. | 11 of 14 tests fail → 14 of 14 pass | Outside the threat model: defense in depth (the metadata is LVFS-signed) |
| 9 | **FWUPD-01b / FWUPD-05**: functional bugs | `qubes-fwupdmgr update` fails whenever its output is redirected (`qvm-run` rejects `--color-output` without `--filter-escape-chars`). An empty or failing UpdateVM lookup was accepted, and the error only showed up later as `" is not running!!"`. | Real tools: the real `qvm-run` argument code from `qubes-core-admin-client` (5b0fa85) with stdout as a pipe. Unit tests for the lookup. | 14 of 21 fail → 21 of 21 pass (the reviewed version refused 5 valid UpdateVM names) | Outside the threat model: functional |

## What changed, per repository

All commits are on `fix/security-hardening`. Each one has the
`Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`
trailer, and was made with `GIT_MASTER=1` under the author name the other
lanes use. Every series applies with `git am` to a fresh clone of today's
GitHub branch (`logs/70-export-and-git-am.log`). The whitespace warnings in
that log come from the `.patch` files that the `qubes-fwupd` commits add;
upstream's own 0001–0011 have the same blank context lines and `-- ` line.

| Repository (upstream base) | Commits (tip) | Reviewed version kept as | Patch files |
|---|---|---|---|
| `qubes-core-admin-linux` `main` 27643ac | 3 (f589ef3) | `old/fix-security-hardening` a24f496 | `patches/qubes-core-admin-linux.patch`, `patches/qubes-core-admin-linux/main/` |
| `qubes-core-admin-linux` `release4.3` 261db2e | the same 3 (0d4a2f4, branch `fix/security-hardening-r4.3`; `git range-diff` shows them identical) | `old/fix-security-hardening-r4.3` 943139b | `patches/qubes-core-admin-linux-release4.3.patch`, `patches/qubes-core-admin-linux/release4.3/` |
| `qubes-app-linux-input-proxy` `main` 6a517c4 (upstream has no `release4.3` branch; `master` is the same commit) | 10 (a734146) | `old/fix-security-hardening` 8cedc93 | `patches/qubes-app-linux-input-proxy.patch`, `patches/qubes-app-linux-input-proxy/` |
| fwupd 2.0.16 `contrib/qubes` with Qubes patches 0001–0011 (e90cf40, the same files as `fwupd-patched/contrib/qubes`) | 9 (a88d390) | `old/fix-security-hardening` 1ec2851 | `patches/fwupd-contrib-qubes-on-qubes-2.0.16-3.patch`, `patches/fwupd-contrib-qubes/0012-…0020-*.patch` |
| `qubes-fwupd` `main` = `release4.3` 78180e9 | 10 (10897b8) | `old/fix-security-hardening` 48e3601 | `patches/qubes-fwupd.patch`, `patches/qubes-fwupd/` |

`qubes-core-admin-linux` (DOM0-06, `dracut/modules.d/90qubes-pciback/qubes-pciback.sh`):
1. `getarg` → `getargs` for `rd.qubes.hide_pci` and `rd.qubes.dom0_usb`.
   dracut prints one value per line; the values are joined with commas. An
   occurrence without `=` (which `getargs` prints as the option name) is
   skipped with `Ignoring rd.qubes.hide_pci without a value`.
2. Strict, case-insensitive device IDs: `[segment:]bus:dev.fn` or
   `[segment_]bus_dev.fn[-bus_dev.fn]...`, with a segment of 4 to 8 hex
   digits, normalised the way sysfs names it. Anything else returns 1. The
   check runs with `LC_ALL=C`, set inside `resolve_dev()` only, because
   dracut sources this file. A `hide_pci` entry that cannot be resolved
   still stops the boot. `dom0_usb` entries are resolved one by one: a bad
   one prints `Bogus rd.qubes.dom0_usb entry ignored` and is skipped, the
   others still keep their controllers in dom0, and only a valid entry
   counts as "USB in dom0" (which switches on USBGuard).
3. Every `unbind`, `new_slot` and `bind` write is checked, and a device
   that does not exist in sysfs counts as a failure
   (`PCI device … not found`). As before, a failure stops the boot under
   Xen and only gives a warning on a native boot. Before, only the very
   last write counted.

`qubes-app-linux-input-proxy`:
1. Build only: the fuzzing build compiles with `-Wall -Wextra -Werror`
   (unused `dst`, and a signed/unsigned comparison in the harness).
2. `input-proxy-arg`: each part is limited to `[A-Za-z0-9_.-]`, byte by byte
   (`LC_ALL=C`). Values that were already safe give exactly the same
   argument as before, including the trailing `+` for devices without a
   serial number, so existing policies keep matching.
3. `qubes-input-sender`: runs with `LC_ALL=C`, rejects service names
   outside `[A-Za-z0-9_.+-]`, and quotes the device path with `printf %q`
   for `qrexec-client -l`.
4. to 9. Receiver: `strdup()` the `--name` value (freeing any earlier one,
   and freeing it on errors); NULL checks after `calloc()`/`strdup()`;
   reset getopt with `optind = 0` on glibc (`1` elsewhere); keep the default
   log level; optstring `"mktn:qv"`; no double `close(fd)`.
10. Fuzzing build only: do not close fd 1 (stdout), which that build uses
    as a placeholder for `/dev/uinput`.

fwupd `contrib/qubes`. The same nine commits become `qubes-fwupd` patches
0012 to 0020:
1. 0012: `heads_update()` passes `whonix` on.
2. 0013: `--filter-escape-chars` for the firmware download `qvm-run`.
3. 0014: `_specify_updatevm()` fails when `qubes-prefs` fails, or when the
   name is not one that qubes-core-admin's `validate_name()` accepts (a
   letter, then letters, digits, `_`, `.` or `-`, at most 31 characters;
   not `Domain-0`, `Dom0`, `none` or `default`; not ending in `-dm`), or is
   `dom0`.
4. 0015: the UpdateVM writes **every** PKCS#7 signature from the jcat file
   into `.p7b`, last one first, so older dom0 code sees the same signature as
   today. dom0 tries each PEM block (at most 8, file at most 1 MiB) and keeps
   only the one that verifies. That one alone goes into the rebuilt jcat.
5. 0016: `create_dirs()` uses umask 022 and always restores the old umask.
   It removes group/other write from directories left by older versions.
   `validate_dom0_dirs()` now always passes the top directory and `updates/`
   through it.
6. 0017: checks the SHA-256 of cached archives too.
7. 0018: skips Heads releases whose version is not a plain name, and resets
   the checksum for each release.
8. 0019: refuses a `firmware.rom` that is not a regular file.
9. 0020: only arguments that start with `--url=` count (the program name is
   skipped). The URL must start with `https://fwupd.org/downloads/` or
   `https://cdn.fwupd.org/downloads/` and end with a file name (not empty,
   `.` or `..`).

`qubes-fwupd` (packaging):
1. `debian-pkg/debian/patches`: adds 0002–0011, so Debian is built from the
   same sources as the RPM (only 0007 changes an installed file).
2. to 10. Adds 0012–0020 to the repository, `fwupd.spec.in` and the Debian
   series. Version and release numbers are left to the maintainers.

## Test results

"Reviewed" means the version that gemini reviewed. All results are from the
final branches listed above. For the two fuzzer rows, "before fix" means
`origin/main` plus input proxy commit 1, because the original fuzzing build
does not compile with `-Werror`.

| Area | Command (run on AWS) | Before fix | Reviewed | After fix | Log |
|---|---|---|---|---|---|
| DOM0-06 hook (38 cases) and `resolve_dev` (15 cases) | `tests/pciback/run.sh`, then `tests/pciback/matrix.sh` | 26 of 53 fail, on every branch and dracut version | 12 of 53 fail | 53 of 53 on `main` and `release4.3`, dracut 103 and 108. `bash -n` and `bash --posix -n` pass; ShellCheck reports only SC1091 (it does not follow the sourced `dracut-lib.sh`), as for the original file. The matrix finds 0 results that contradict a case's kind. | `logs/21-…`, matrix `logs/22-…`, dracut output format `logs/20-…` |
| input proxy: every commit, and the whole tree, built with `-Wall -Wextra -Werror -fsanitize=address,undefined` | `tests/input-proxy/run.sh` | builds | – | all 10 commits build (gcc); the tree builds with gcc 14/16 and clang 19/22; the fuzzer builds with `-Werror` | `logs/30-…` |
| input proxy: receiver C tests (ASan, UBSan, LSan) | same | 11 of 12 fail (the 1 pass is a no-leak regression guard) | 2 of 12 fail (`optind`) | 12 of 12, gcc and clang, Fedora 41 and 44 | `logs/30-…`; LSan proven to work: `logs/31-…` |
| input proxy: `input-proxy-arg` and `qubes-input-sender`, under `en_US.UTF-8` | same | 13 of 23 fail | 2 of 23 fail (S09, S10) | 23 of 23 | `logs/30-…` |
| input proxy: fuzzing build keeps stdout open (real `LLVMFuzzerTestOneInput`, 2 inputs) | same | fd 1 closed after input 1 | same | open after both inputs, gcc and clang | `logs/30-…` |
| input proxy: real OSS-Fuzz harness on the seed corpus | same | option lines run 1 of 7 times; `EV_REL`/`EV_ABS` lines run 0 times; cov 110 | – | 7 of 7; `EV_REL` 4, `EV_ABS` 3; cov 304 (Fedora 41) / 276 (Fedora 44). No crash in 45 s campaigns, before or after | `logs/30-…` |
| input proxy: existing `qubesinputproxy/tests.py` | same | 8 skipped | – | 8 skipped (they need python-uinput, sudo, socat, X or real Qubes) | `logs/30-…` |
| fwupd regression tests (`tests/fwupd/test_fwupd_fixes.py`, 45 tests) | `tests/fwupd/run.sh`, then `tests/fwupd/matrix.sh` | 32 of 45 fail (the 13 passes are regression and negative-control tests) | 13 of 45 fail | 45 of 45, Python 3.13/OpenSSL 3.2 (Fedora 41) and Python 3.14/OpenSSL 3.5 (Fedora 44) | `logs/40-…`, matrix `logs/41-…` |
| fwupd upstream `contrib/qubes/test` | same | 16 pass, 18 skipped | – | 16 pass, 18 skipped (those need a Qubes dom0). The suite only imports with a test-only `imp` shim: upstream `test_qubes_fwupd_heads.py` uses `imp`, which Python 3.12 removed (an existing upstream bug). | `logs/40-…` |
| Packaging | `tests/packaging/run.sh` | RPM: 10 patches. Debian: 1 patch, and the build installs the same `fwupd_download_updates.py` as the shipped Qubes package (bookworm, trixie, forky) | – | RPM: 19 patches, all `--fuzz=0`. Debian: 19 patches. The installed files are identical to the fixed sources (the RPM apart from Fedora's usual shebang rewrite) | `logs/50-…` |
| FWUPD-02 live against LVFS | `tests/live-lvfs/run.sh` | Debian 12: OK. Debian 13: OK. **Debian 14: `FileNotFoundError`** | – | OK on all three. Both the old and the new dom0 code accept the result | `logs/60-…`; why: `logs/61-…` |
| FWUPD-02 with the signature order swapped | `tests/live-lvfs/rev-run.sh` | fails on all three | – | fixed VM + fixed dom0: OK on all three, and libjcat verifies the rebuilt jcat. Fixed VM + old dom0 still fails, as today | `logs/62-…` |

Provenance: the fwupd 2.0.16 tarball was checked against `hughsie.pub` from
`qubes-fwupd`. The shipped `.deb` files were checked through `InRelease`
(signed by "Qubes OS 4.3 Debian Packages Signing Key") → `Packages.gz` →
`.deb` SHA-256 (`logs/10-…`). LVFS files were fetched on 2026-12-03 and
their hashes are in `fixtures/lvfs-live/SHA256SUMS*`.

## Corrections to the lane-2 and lane-5 reports, and to my first version

* **FWUPD-02, the "100 % of `--whonix` and Debian refreshes crash" claim:
  refuted for Debian 12 and 13.** Their `jcat` 0.2.3 loads only one of the
  two PKCS#7 blobs (`jcat-tool info` shows 1 blob), so `jcat-tool export`
  reports one file and nothing is renamed twice. Debian 14 has `jcat` 0.2.5,
  which loads both, so the missing patch 0007 crashes it
  (`logs/61-fwupd02-debian-jcat-export.log`). Whonix for Qubes 4.3 is built
  on Debian 12 or 13; Whonix itself was not tested here.
* **FWUPD-02 sample code:** `Kind == 4` is SHA-1. PKCS#7 is `Kind == 3`.
* **DOM0-06:** "`00:1c.0-00_00.0` matches `*:*.*` too early" was **not**
  reproduced: the old code resolves it correctly (case C15).
  "`00_1c.4-_00.0` gives a shell arithmetic error" was **not** reproduced
  either: the old code silently resolves it to `0000:06:00.0` (case U10).
  Both inputs are covered by tests.
* **DOM0-06, 5-digit PCI segments (Intel VMD), downgraded:** my first
  summary listed "resolves to a wrong address" as something that breaks for
  users. The address was wrong (cases C07, C08, U03), but **no practical
  effect is shown**. pciback cannot take a device behind VMD at all: its
  `new_slot` refuses PCI domains above `0xffff` (kernel source:
  `pcistub_device_id_add()` in `drivers/xen/xen-pciback/pci_stub.c`). With
  the fix, the hook notices that failure, and under Xen the boot stops.
  Before, it wrote an address that does not exist, which was noticed only
  when it was the last device.
* **DOM0-06 suggested patch (checked by reading, not run):** `getargs`
  separates values with newlines, and the suggested patch kept the
  `*[!0-9a-f_.:,-]*` check. With two `rd.qubes.dom0_usb=` options, that
  check would match the newline and throw away the whole list. This patch
  joins the values with commas first.
* **INPUT-01 suggested patch (checked by reading, not run):**
  `[ -n "$uniq" ] && uniq="+${uniq}"` would drop the trailing `+` that every
  USB device without a serial number has today (case A01), and so break
  existing per-device policies. This patch keeps it.
* **INPUT-01, "spoofs QREXEC_REMOTE_DOMAIN in sys-gui-gpu":** not tested.
  The receiver uses that value only as a prefix for the device name, so no
  security impact was shown.
* **FWUPD-04, "symlinked `firmware.rom`":** `gcab` cannot create symlinks.
  The check is only a precaution. The path escape needs an existing
  `/boot/updates/<version>` directory and LVFS-signed metadata; without them
  the old code crashes (`TypeError`) or fails `mkdir`.
* **My first version** refused UpdateVMs not named `sys-*`, and stopped the
  boot on a bare `rd.qubes.hide_pci`. Both are fixed (see the review
  table). My first summary listed the `sys-*` rule as an intended
  behaviour change; that was wrong.

## Behaviour changes reviewers should know about

* **`qubes-pciback`:**
  * A bare `rd.qubes.hide_pci` or `rd.qubes.dom0_usb` (no `=`) is ignored
    with a warning, as before. Unlike before, it no longer throws away a
    value given earlier on the command line.
  * A malformed `rd.qubes.hide_pci` entry that the old code happened to
    resolve (e.g. `00_1c.4-_00.0`) now stops the boot with a clear message,
    like other bad values.
  * A bad `rd.qubes.dom0_usb` entry is skipped with a warning, and the
    valid entries still keep their controllers in dom0. Before, one bad
    character dropped the whole list.
  * **USBGuard:** `rd.qubes.dom0_usb` now switches USBGuard on only if at
    least one entry is a valid device. Without `rd.qubes.hide_all_usb`
    (every USB controller then stays in dom0 anyway), a value such as
    `rd.qubes.dom0_usb=00:14` used to switch USBGuard on, and now only
    prints a warning (case C36). The old code was not consistent here:
    `00:1g.0` did not switch it on (case C38).
  * Under Xen, **any** device that cannot be hidden now stops the boot,
    wherever it is in the list. That includes a device listed in
    `rd.qubes.hide_pci` that is no longer in the machine. Before, this only
    happened for the last device the hook handled, because the kernel's
    `bind` write fails for a missing device (kernel source).
* **fwupd:** a failing or empty UpdateVM lookup now stops with "Specifying
  updatevm failed" right away. Any qube other than dom0 still works as the
  UpdateVM, whatever its name. dom0 is refused, as the review asked, even
  though qubes-core-admin would let you set it as the UpdateVM.
* **fwupd:** `--url` now also accepts `https://cdn.fwupd.org/downloads/…`,
  which the old code refused, and the URL must end with a file name.
* **fwupd:** existing directories under `/var/cache/fwupd/qubes` and
  `/boot/updates` are switched from 0775 to 0755.
* **input proxy:**
  * A device serial number or port containing characters outside
    `[A-Za-z0-9_.-]` produces a different argument: each such byte becomes
    `_`. qrexec-daemon already turned most of these characters into `_` for
    calls from VMs; `+` is new.
  * `qubes-input-sender` refuses service names with non-ASCII letters in
    any locale. It now runs with `LC_ALL=C`, which the programs it starts
    inherit.
  * `-p` was removed (it never worked). `-v` now means verbose, as
    documented.

## "Am I affected?" checks and workarounds

These follow from the code and the tests above. None of them was run on a
real Qubes system.

| Issue | Check | Workaround | Check that the workaround worked |
|---|---|---|---|
| FWUPD-02a (Debian 14 UpdateVM) | In the UpdateVM: `dpkg-query -W fwupd-qubes-vm jcat` shows `2.0.16-3+deb14u1` and jcat 0.2.5 or later (the version seen to crash); `grep -c paths_already_done /usr/libexec/qubes-fwupd/fwupd_download_updates.py` prints `0` | Refresh through an UpdateVM based on Fedora or Debian 12/13: `qubes-fwupdmgr refresh` after `qubes-prefs updatevm <that qube>` | `qubes-fwupdmgr refresh` prints `Successfully refreshed metadata manually` |
| FWUPD-01 (Heads, `--whonix`) | In dom0: `grep -n "_download_firmware_updates(self.heads_update_url" /usr/share/qubes-fwupd/src/qubes_fwupdmgr.py`. If the call has no `whonix=whonix`, you are affected | Before `update-heads`, run `qubes-prefs updatevm sys-whonix`, then put the old value back. The download then follows the UpdateVM setting | While it runs, `qvm-run` should target `sys-whonix` (e.g. `ps -ef \| grep qvm-run` in dom0) |
| DOM0-06 | In dom0, `lspci -k` shows a driver other than `pciback` for a device you listed in `rd.qubes.hide_pci`, or for a network device. Also: `tr ' ' '\n' </proc/cmdline \| grep -c '^rd.qubes.hide_pci='` (and the same for `dom0_usb`) is greater than 1, or the values use upper-case hex | Put everything into **one** option with commas, in lower case, e.g. `rd.qubes.hide_pci=00:1f.6,03:00.0`. Check each address with `lspci -D`, and remove entries for devices that are gone | `lspci -k` shows `Kernel driver in use: pciback` for every hidden device |
| FWUPD-03 | `stat -c '%a %U:%G %n' /var/cache/fwupd/qubes /var/cache/fwupd/qubes/* /boot/updates` shows `775 root:qubes` | `sudo chmod go-w` on those directories. Without the patch, `metadata/` is recreated as 775 on every run, so this only partly helps | Run `stat` again |
| INPUT-01 | In the qube that has the devices: `cat /run/qubes-input-proxy-env/event*` shows characters outside `[A-Za-z0-9_.+-]` | `qvm-service <usbvm> input-proxy-exclude-serial on` (leaves the serial number out) | Re-plug the device, then repeat the check |

## What was not done

* **No live Qubes OS test.** The task said not to touch dom0. Every result
  comes from containers on the AWS host.
* **No Fable review, and no second review of this revision** (see Review
  status).
* What real kernels do when a pciback write fails was read in the kernel
  source (`bind_store()` in `drivers/base/bus.c`, `pcistub_device_id_add()`
  in `drivers/xen/xen-pciback/pci_stub.c`), not run. The test harness only
  simulates a failing `unbind` write.
* Report items left alone because they were out of scope:
  * FWUPD-05 other points: `Checksum[-1]`, `InvalidVersion`, the refresh
    output check, the PTY leak, the order of steps in `main()`.
  * FWUPD-04 other points: curl `--proto`, `--` before arguments, checking
    `info_id`, verifying the Heads `.cab` jcat. `--device=` is still found
    anywhere inside an argument.
  * The INPUT-04 `sudoers` and `qubes-input-trigger` items, and `strtoul`
    validation.
  * Symlinks at the `bios_update` flag file: blocked by the directory
    permission fix, not changed separately.
* Something for reviewers, **not tested**: `filecmp.cmp()` in
  `_p7b_verification` uses its default shallow mode, which can treat two
  files as equal from their size and timestamp without reading them.
* Upstream fwupd `main` (d553433, 2026-12-03) still has FWUPD-01, FWUPD-03
  and the Heads parts of FWUPD-04, and checks metadata in a different way
  from Qubes patch 0011 (`logs/03-…`). Qubes 4.3 ships 2.0.16, so the
  patches target 2.0.16.

## Environment and housekeeping

* `ssh aws` reaches **<aws-ec2-id>** (m8i.4xlarge, 16 vCPU, 61 GiB,
  <aws-lab-ip>), not the <aws-ec2-id> / <aws-prev-lab-ip> / m8i.8xlarge
  listed in `AGENTS.md`. <aws-ec2-id> was not touched.
* The shared `/srv/qubes-lab/repos` are unchanged: the three repos are clean
  on `main` and only `git clone` was used on them. Nothing was written to
  `/srv/qubes-lab/patches`. The combined `patches/*.patch` files are ready
  to copy there once reviewed.
* The upstream repos were checked against GitHub on 2026-12-03 and were up
  to date (`logs/00-…`).
* Container images: `localhost/bfip-fc41` and `localhost/bfip-fc44` (the
  frontiers images plus fwupd, libjcat, gcab, openssl, dracut, ShellCheck;
  `images/Containerfile.bfip`), their `:locale` variants with
  `glibc-langpack-en` added for the `en_US.UTF-8` cases
  (`images/Containerfile.bfip-locale`; used by the pciback and input proxy
  tests), and `debian:bookworm`, `debian:trixie`, `debian:forky` (IDs in
  `logs/02-…`). No `virtgpu*` images were used.
* `tests/rebuild-fwupd-series.py` and `tests/rebuild-input-proxy-series.py`
  rebuilt the two series from the reviewed versions with the review fixes.
  `tests/reword-series.py` then made some commit messages more exact
  without changing any tree. The commit messages are in `patches/.msgs/`.
  `tests/add-qubes-fwupd-patches.sh` regenerates the `qubes-fwupd`
  0012–0020 commits.
* All files here belong to `ubuntu`, so they can be moved or deleted
  normally. The build directory is about 140 MB. The secret scan of
  `patches/`, `logs/`, `tests/`, `evidence/`, `fixtures/`, `images/`, this
  file and the branch diffs found nothing.
