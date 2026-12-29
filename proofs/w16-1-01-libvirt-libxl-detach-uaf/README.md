# Proof: a compromised HVM qube can make dom0's libvirtd use freed memory when its PCI device is detached

libvirt's Xen driver frees a PCI device, a USB device or a USB controller when a live detach of it fails, although the domain still lists the device. The next XML dump, the next detach of the same device and the freeing of the domain then use the freed device, and freeing the domain tries to free it again. In Qubes OS this driver runs inside the root libvirtd of dom0.

Security grounds: the attacker is a compromised HVM qube that has a PCI device, for example a net qube. It controls whether the detach succeeds, because libxl fails a PCI detach with a timeout when the guest ignores the ACPI eject request. The boundary is the one between that qube and the root libvirtd in dom0. The precondition is that an admin detaches the device while the qube runs, today with `virsh -c xen:/// detach-device` and, once a separate error in qubesd is fixed, with `qvm-pci detach`. Shown: in sanitizer runs of the real driver code, a failed detach is followed by a heap-use-after-free on an XML dump, on a second detach and on freeing the domain. When the domain is freed, ASan stops at the read just before the second free. Not shown: a live dom0, a crash or code execution.

Priority is mid. An admin has to detach the PCI device of a compromised qube. By my reading of the code, qvm-pci detach doesn't reach the bug on stock Qubes OS 4.3.2. I showed sanitizer reports only.

The report is [QubesOS/qubes-issues#11524](https://github.com/QubesOS/qubes-issues/issues/11524) and the draft fix for `main` is [QubesOS/qubes-core-libvirt#58](https://github.com/QubesOS/qubes-core-libvirt/pull/58). The same change went without embargo to devel@lists.libvirt.org on 2026-12-29 as an RFC patch without a sign-off, because libvirt declines AI-written patches. The issue links the thread. This is not a Xen bug, so nothing went to Xen. The patch for `release4.3` is in [`patches/`](patches/).

| Item | Value |
| --- | --- |
| Upstream libvirt `master` | `84be812eaf8da90a8bbd655cff58267e3f8587ff` (27 Dec 2026), tree `d9072510591a8dda882347644d653f16226aba78` |
| libvirt v12.8.0 | commit `940c2352cec2f7759d73ad8725d3ce7f3651cbe9` |
| libvirt v10.5.0 | commit `35ef52c593d4e28b60f7a654a1565b85c79b2286` |
| Upstream RFC commit | `593f0040c266762e6576f2f90057a6925e3021dd`, tree `2fd7ab8c9af27f4729d67c4b6f4667f42fc60406` |
| `qubes-core-libvirt` `main` base (12.8.0-2) | `7f449469129cf52cea946e9bde23bd582232e9fd` |
| `main` fix commit | `9b6691bd396ea25b09f1b7526d09f4e41db9ef4d`, tree `1a4478ef3feea57a4074d063d4b631c01ab7a0ac` |
| `qubes-core-libvirt` `release4.3` base (10.5.0-3) | `6075db6be6e742790b767891ac7233937d904a87` |
| `release4.3` fix commit | `1a45cca44a87dd0805c0fbed65c8f923ea650e7e`, tree `d85a0826268f71dee128df237829ab7aaa291cfb` |
| `qubes-core-admin` `release4.3` (v4.3.56) | `315b21a3a51e7ff2333a7ccccf533ffcb069d481` |
| Xen release 4.19.6 | `54ee7c511ae7f5cac195cce271564a1a339ae99a` |

The three patches are in [`patches/`](patches/). The patches and the two release tarballs have these sha256 sums:

```text
509af78f1b5ff57ad3ae00bd4529d81addca3b40d709c57ac94fbe821dd700d6  0001-libxl-do-not-free-borrowed-device-on-failed-detach.patch (upstream RFC)
950744d6e6b1d3b210f50a6f1e53b936eeda2a7ec17fc91a5b56fbde9c389872  0021-libxl-do-not-free-borrowed-device-on-failed-detach.patch (main)
b0c04753dd9834d0e913ccb0bc99e6c092930538452eaf77ea427aec383a836c  0020-libxl-do-not-free-borrowed-device-on-failed-detach.patch (release4.3)
0cd46a8f3a2b9b63c35c6e6f42a6c2989183ef3b3d1499ee92b4876db35e6fe9  libvirt-12.8.0.tar.xz
8e853a9c91c9029b9019cf5fdf2b5fea36d501d563e43254efc20e12c00557e8  libvirt-10.5.0.tar.xz
```

Both tarballs have a good signature from Jiri Denemark (key `453B65310595562855471199CA68BE8010084C9C`).

The two Qubes OS commits are not signed yet. Signing them changes their hashes and keeps their trees. The upstream patch has a note under its three dashes and no sign-off. `git am` drops the note.

## The fix in short

In the PCI function, the three failure exits now skip the free, the label that freed the device goes, and the free moves to the success path. In the controller and USB functions the free moves from `cleanup:` to the success path. On the PCI and USB success paths the free stays after the re-attach call. For a hostdev embedded in a hostdev-type net device, the caller passes the same object as the entry of the domain, and the re-attach call still reads it.

The change is 6 insertions and 8 deletions in `src/libxl/libxl_driver.c`. It follows the pattern of `libxlDomainDetachDeviceDiskLive()` in the same file, which frees a disk only after it removed the disk from the domain. The Qubes OS queue leaves all three functions as they are in the release.

## How a hostile guest makes the PCI detach fail

`libxl_device_pci_remove()` calls the common remove function with `force` false. That function registers a 10 second timeout, sends `device_del` to the QEMU of the stubdomain and polls `query-pci` every second while the device is still listed. When the timeout fires, the call fails because `force` is false. QEMU keeps the device until the guest acknowledges the ACPI eject. A guest that ignores the eject therefore makes the call fail, and libvirt reports `libxenlight failed to detach pci device`.

I read this in [Xen 4.19.6 `libxl_pci.c`, lines 2021 to 2187](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/tools/libs/light/libxl_pci.c#L2021-L2187), and in line 2426 for `force`. The Qubes OS build of Xen 4.19.6 has the same text in these functions. I did not run it against a guest that ignores the eject. It applies to HVM guests, the Qubes OS default for qubes with PCI devices, and I make no claim for other virtualization modes.

## Why `qvm-pci detach` doesn't reach this on stock 4.3.2

On unmodified Qubes OS 4.3.2, `qvm-pci detach` fails inside qubesd and never calls libvirt. The detach handler renders the device template without `options` ([`pci.py`, lines 511 to 519](https://github.com/QubesOS/qubes-core-admin/blob/315b21a3a51e7ff2333a7ccccf533ffcb069d481/qubes/ext/pci.py#L511-L519)). The template reads `options`. The Jinja environment of qubesd raises an error for an undefined value ([`app.py`, line 1035](https://github.com/QubesOS/qubes-core-admin/blob/315b21a3a51e7ff2333a7ccccf533ffcb069d481/qubes/app.py#L1035)). The attach handler does pass `options` ([`pci.py`, lines 458 to 467](https://github.com/QubesOS/qubes-core-admin/blob/315b21a3a51e7ff2333a7ccccf533ffcb069d481/qubes/ext/pci.py#L458-L467)). A unit test replaces `app.env` with a mock and hides the error.

I ran the template outside qubesd with the same Jinja settings. Run the script in a directory that has the template at `templates/libvirt/devices/pci.xml`, taken from `qubes-core-admin` at v4.3.56:

```python
import jinja2

# the environment of qubes/app.py lines 1028-1037, with a local template directory
env = jinja2.Environment(
    loader=jinja2.FileSystemLoader("templates"),
    undefined=jinja2.StrictUndefined,
    autoescape=True,
)


class Device:
    segment, bus, device, function = "0000", "fe", "1f", "7"


template = env.get_template("libvirt/devices/pci.xml")
try:
    template.render(device=Device(), vm=object(), power_mgmt=False)   # the detach handler's arguments
except jinja2.exceptions.UndefinedError as err:
    print("detach arguments: UndefinedError:", err)
out = template.render(device=Device(), vm=object(), options={}, power_mgmt=False)
print("with options={}: rendered", len(out), "bytes")
```

Its output with Jinja 3.1.6:

```text
detach arguments: UndefinedError: 'options' is undefined
with options={}: rendered 205 bytes
```

So on stock 4.3.2 an admin reaches the bug with `virsh -c xen:/// detach-device`. Once pci.py passes `options`, qvm-pci detach reaches the bug too, so the libvirt fix should ship first. I did not run qvm-pci detach on a live dom0.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Sanitizer test ([logs](logs/harness/)) | With the real `libxl_driver.c` and the real libvirt, 18 of 27 runs of each unpatched build end in a heap-use-after-free and none of the patched build do. | A live Xen host, real libxl calls, or a crash outside the sanitizer. |
| Leak check, the `mutant` logs in the same folder | The leak check can fail. The patch without its success-path frees leaks in all 9 successful runs. | Anything about the failure paths. |
| Object identity ([log](logs/harness-build-identity.txt)) | The driver object of the unpatched test build is byte-identical to the one the libvirt build made, on both trees. | The patched objects, which differ by design. |
| Compiler warnings ([log](logs/driver-warnings.log)) | 0 warnings with libvirt's own flags plus `-Werror` and `-Wextra`, for the unpatched and the patched driver on both trees. | Other compilers. |
| Apply checks ([upstream](logs/upstream-apply-check.log), [main](logs/spec-patches-main.log), [release4.3](logs/spec-patches-r43.log)) | The upstream patch passes `git apply --check`, `git am` and `patch -p1 --fuzz=0` on `master`, v12.8.0 and v10.5.0. The whole Qubes OS queue of each branch passes `git am` and `patch -p1 --fuzz=0`. | An RPM build or openQA. |
| Jinja run (above) | Rendering `pci.xml` with the detach arguments raises `UndefinedError`. | `qvm-pci detach` on a live dom0. |
| Xen source reading (above) | A PCI detach waits 10 seconds for QEMU and fails with a timeout when the device stays. | A run against a guest that ignores the eject. |

The test host was Ubuntu 24.04 with gcc 13.3 and Meson 1.3.2. Its KSM state was not recorded, and the results do not depend on timing or memory accounting.

## The sanitizer test

The test program calls the real `libxlDomainDetachDeviceLive()`, which reaches the three detach functions, from the `libxl_driver.c` object of the libvirt tree under test. `objcopy --globalize-symbol` makes those four static functions callable. The libvirt parser, formatter, hostdev manager and domain object are the real ASan and UBSan build of the same tree. Only the Xen toolstack calls are replaced, by [`libxl_stubs.c`](harness/libxl_stubs.c). Any other `libxl_*` symbol aborts if it is called. No Xen library is linked. The Xen headers are the generated ones of a Qubes-patched Xen 4.19.6 build.

The driver object is compiled with libvirt's own Meson flags plus `-Wall -Wextra -Werror -fno-sanitize-recover=undefined`. The test runs 27 scenarios per binary: 3 device kinds, 3 modes and 3 actions.

| Device | `remove-fail` | `early-fail` | `ok` |
| --- | --- | --- | --- |
| PCI hostdev | libxl remove returns an error | two functions of one guest slot, so the multifunction check refuses | the detach succeeds |
| USB controller | libxl remove returns an error | model `ehci`, which `libxlMakeUSBController()` rejects | the detach succeeds |
| USB hostdev | libxl remove returns an error | the device is not in the list that libxl returns | the detach succeeds |

Each scenario ends with one of three actions:

- `xml` formats the live definition the way `virDomainGetXMLDesc()` does.
- `retry` runs the same detach again.
- `free` frees the domain object.

The test checks these results:

- A failed detach keeps the device count, and a successful one lowers it by one.
- The XML lists the device after a failure and not after a success.
- Each libxl stub is called exactly as often as the mode needs.
- The test refuses to run if the fake PCI or USB device exists on the host.

| Build | Unpatched | Patched | Patched without the success-path frees |
| --- | --- | --- | --- |
| libvirt 12.8.0 with the `main` queue | 18 heap-use-after-free, 9 clean | 27 clean | 18 clean, 9 LSan leaks |
| libvirt 10.5.0 with the `release4.3` queue | 18 heap-use-after-free, 9 clean | 27 clean | 18 clean, 9 LSan leaks |

The 18 failing runs of each unpatched build are all the failed detaches. The 9 clean runs are the successful detaches, which must stay clean. UBSan reported nothing in any run. The third binary is the patched tree with the three success-path `DefFree(detach)` lines deleted. In the 6 failing runs per build that free the domain, ASan stops at the read inside `virDomainHostdevDefFree()` or `virDomainControllerDefFree()` before the second free, so the double free shows up as a use-after-free.

One unpatched run and the same run on the patched driver, with paths shortened and timestamps dropped:

```text
$ detach_test pci remove-fail xml        (unpatched)
STAGE detach kind=pci mode=remove-fail
STAGE action=xml after detach rc=-1 devices 1->1
error : libxlDomainDetachHostPCIDevice:3727 : internal error: libxenlight failed to detach pci device 0000:fe:1f.7
==3522624==ERROR: AddressSanitizer: heap-use-after-free on address 0x50d000000e10 at pc 0x7b3a01ea6421 bp 0x7ffc572dde10 sp 0x7ffc572dde00
READ of size 8 at 0x50d000000e10 thread T0
    #0 0x7b3a01ea6420 in virDomainDefFormatInternalSetRootName src/conf/domain_conf.c:30564
    #1 0x7b3a01e9d3e0 in virDomainDefFormatInternal src/conf/domain_conf.c:30114
    #2 0x7b3a01ea89be in virDomainDefFormat src/conf/domain_conf.c:30671
freed by thread T0 here:
    #1 0x7b3a01d434c3 in virDomainHostdevDefFree src/conf/domain_conf.c:3639
    #2 0x5f1585abf1dd in libxlDomainDetachHostPCIDevice src/libxl/libxl_driver.c:3743
    #3 0x5f1585ac127f in libxlDomainDetachHostDevice src/libxl/libxl_driver.c:3885
SUMMARY: AddressSanitizer: heap-use-after-free src/conf/domain_conf.c:30564 in virDomainDefFormatInternalSetRootName

$ detach_test pci remove-fail xml        (patched)
STAGE detach kind=pci mode=remove-fail
STAGE action=xml after detach rc=-1 devices 1->1
STAGE free domain
RESULT PASS kind=pci mode=remove-fail action=xml rc1=-1 rc2=0 remove_calls=1/0/0
```

The counts of all 162 runs:

```text
main before: 27 runs, as expected 27, results {'asan-heap-use-after-free': 18, 'clean-pass': 9}
main after : 27 runs, as expected 27, results {'clean-pass': 27}
main mutant: 27 runs, as expected 27, results {'clean-pass': 18, 'lsan-leak': 9}
r43 before: 27 runs, as expected 27, results {'asan-heap-use-after-free': 18, 'clean-pass': 9}
r43 after : 27 runs, as expected 27, results {'clean-pass': 27}
r43 mutant: 27 runs, as expected 27, results {'clean-pass': 18, 'lsan-leak': 9}
```

## Rerun

The scripts keep their work directory in the variable `W` and expect this layout under it. Set `W` first.

```text
$W/dl/        the signed release tarballs
$W/trees/     the queue trees
$W/build/     the libvirt builds
$W/harness/   the harness directory of this page
```

1. Build the queue trees as rpm's `%autosetup -S git_am` does, with [`scripts/mk_queue_tree.sh`](scripts/mk_queue_tree.sh). The unpatched tree uses the `qubes-core-libvirt` base commit, the patched tree the fix commit, and the mutant tree is the patched tree with the three success-path frees deleted.
2. Configure and build libvirt with the sanitizers, once per tree. The Xen headers come from `PKG_CONFIG_PATH`:

   ```sh
   meson setup build/main-asan trees/lv-12.8.0-main -Db_sanitize=address,undefined -Db_lundef=false \
     -Dbuildtype=debug -Doptimization=0 -Dauto_features=disabled -Ddriver_libvirtd=enabled \
     -Ddriver_remote=enabled -Ddriver_libxl=enabled -Ddocs=disabled -Dtests=disabled \
     -Drunstatedir=$PWD/run -Dwerror=false
   ninja -C build/main-asan
   ```

3. Build the test program for the unpatched, the patched and the mutant tree, then run one scenario or the whole matrix:

   ```sh
   harness/build_harness.sh main before    # also: main after, main mutant, r43 before, r43 after, r43 mutant
   ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 harness/out/main-before/detach_test pci remove-fail xml
   python3 harness/run_matrix.py main logs/harness logs/harness/matrix-main.json
   ```


## Not tested

- A live Xen host or dom0 libvirtd. The Qubes OS 4.3.2 system I had has no `hvm_directio`, so it can't do HVM PCI passthrough, and I did not crash a shared dom0 on purpose.
- A guest that ignores the ACPI eject. The timeout comes from the Xen source.
- `qvm-pci detach` on a live dom0. The failure in qubesd comes from the code and the Jinja run above.
- A real PCI or USB re-attach, a hostdev embedded in a net device, a failing `libxlMakePCI()` and the public `libxlDomainDetachDeviceFlags()` entry. The test calls the live dispatcher after the same parse flags the entry point uses, and the success paths hand fake devices to the real hostdev manager, which fails gracefully.
- An RPM build, CI and openQA.
- Out of scope and not run: `libxlDomainDetachNetDevice()` drops the pointer that `virDomainNetRemove()` returns, so a successful net detach looks like a leak. That is not a use-after-free and not part of this fix.

## Files

- [`patches/upstream-libvirt/0001-libxl-do-not-free-borrowed-device-on-failed-detach.patch`](patches/upstream-libvirt/0001-libxl-do-not-free-borrowed-device-on-failed-detach.patch) is the upstream RFC patch.
- [`patches/qubes-core-libvirt-main/0021-libxl-do-not-free-borrowed-device-on-failed-detach.patch`](patches/qubes-core-libvirt-main/0021-libxl-do-not-free-borrowed-device-on-failed-detach.patch) is the patch for the main branch, with its spec line added in the same commit.
- [`patches/qubes-core-libvirt-release4.3/0020-libxl-do-not-free-borrowed-device-on-failed-detach.patch`](patches/qubes-core-libvirt-release4.3/0020-libxl-do-not-free-borrowed-device-on-failed-detach.patch) is the patch for the release4.3 branch.
- [`harness/`](harness/) holds the test program, the libxl stubs, the build script and the matrix runner.
- [`logs/harness/`](logs/harness/) holds the 162 run logs, `SHA256SUMS` and the matrix results of both trees.
- [upstream-apply-check.log](logs/upstream-apply-check.log), [spec-patches-main.log](logs/spec-patches-main.log) and [spec-patches-r43.log](logs/spec-patches-r43.log) in `logs/` are the apply checks.
- [driver-warnings.log](logs/driver-warnings.log) and [harness-build-identity.txt](logs/harness-build-identity.txt) in `logs/` are the compiler warning counts and the object identity check.
- [`scripts/`](scripts/) holds the scripts that build the queue trees and run the apply and warning checks.

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Analysis | Gemini 4 Neon (40 turns) |
| Verification | Gemini 4 Carbon (47 turns) |
| Code and tests | Claude Sonnet 5.5 (101 turns) and Claude Sonnet 5.6 (1 initial setup turn, and 2 attempts that returned HTTP 503 with no output) |
| Code review during the fix | GPT-6.3 Astra (two rounds) |
| Code and tree review | Gemini 4 Neon (16 turns) |
| Prose | Claude Sonnet 5.5 (115 turns in the draft, and 54 turns in the revision) and Claude Sonnet 5.6 (in the draft and again in the revision, 1 initial setup turn and 2 attempts that returned HTTP 503 with no output) |
| Prose review | Gemini 4 Neon (21 turns in the first review, and 11 turns in the check of the revision) |

The counts are the assistant turns that completed without an error (text or tool calls) in each step's session transcript. A request that failed with an error and returned nothing is not counted. The code review during the fix ran in two rounds as part of the code step and has no transcript of its own, so it has no turn count.

</details>

Written with AI assistance: Gemini 4 Neon found the bug, Gemini 4 Carbon verified it, Claude Sonnet 5.5 wrote the patch and text, GPT-6.3 Astra reviewed the patch, and Neon both, with no manual check.
