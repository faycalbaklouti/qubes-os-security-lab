# Proof: a failed QMP connection can corrupt libxl's timer list, and a failed PCI hot-add leaves the stubdomain with access to the device

A failed QMP connection during a PCI hot-add can make libxl in dom0 use freed memory. A failed PCI hot-add can also leave the stubdomain of an HVM guest with access to the device. Both were verified in a harness that runs the real libxl code with fakes for everything else. Nothing ran on a booted Xen host.

The first defect is in the QMP code. If the QMP connection of a libxl__ev_qmp fails after the reply to its last command, libxl calls the callback of that command a second time. During a PCI hot-add to an HVM guest with a Linux stubdomain, this registers a retry timer twice, corrupts the timer list and leaves a stale timer that reads freed memory. The fix changes 9 lines.

The second defect is in the PCI code. If a hot-add fails after libxl gave the stubdomain access to the device, libxl removes only the xenstore entry that marks the device as assigned. The stubdomain keeps the I/O memory, I/O ports and IRQ of the device and, unless the xenstore step failed first, its entry in the PCI backend. The fix removes the device from the stubdomain with the detach code and changes 49 lines.

## Reports

Each defect went to `security@xenproject.org` in its own mail, with no embargo. The QMP defect is [QubesOS/qubes-issues#ISSUE_A_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_A_NUM) in the Qubes tracker. The stubdomain access defect is [QubesOS/qubes-issues#ISSUE_B_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_B_NUM).

The patches are in [patches/](patches/) and have no `Signed-off-by`. They come from an anonymous AI-assisted report, so nobody has certified the Developer's Certificate of Origin. No downstream `qubes-vmm-xen` PR is open.

## Security grounds

QMP defect: the attacker controls the QEMU in the device-model stubdomain of an HVM qube, for example after escaping from the guest. The attacker answers `device_add` with an error and then closes the QMP connection while a retry timer is pending. The QMP stream crosses from the stubdomain into the libxl process in dom0, which is the libvirt daemon in Qubes OS. The precondition is a PCI hot-attach to the running qube. Shown: the corrupted timer list and a read of freed memory, in the harness.

PCI defect: the attacker controls the stubdomain. The failure needs no attacker, but a compromised stubdomain can cause one, for example by not connecting its PCI frontend. The stubdomain is a PV domain, so with the permissions left it could try to map the memory of the device. XSA-476 describes that effect for permissions left after a detach. The boundary is the one between the stubdomain and the qube or dom0 that owns the device afterwards. Shown: the leftover permissions and backend entry, in the harness.

## Revisions tested

| Item | Value |
| --- | --- |
| Upstream base | `xen.git` staging `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` of 11 December 2026, tree `f54854de970af2109162b5982bdf8193febff55a` |
| Qubes base | Xen 4.19.6 with the `qubes-vmm-xen` 4.19.6-7 patch series as one local baseline commit `ef003c89764b79e83dd85dc6e383e3c077a75bc5`, tree `a5990739cde88b65a2ed4cb8177a464a21b4ec83` |
| QMP patch on staging | commit `02d47d1aee3631349f1bed8ae0e7df4a80c0fda8`, tree `5fec872c1cd13b52fe5ef1ac912be897ea4c6714`, 9 changed lines |
| PCI patch on staging | commit `ed29a82d35d6ff9ca0d1d1610cb4e9f9515d74aa`, tree `99c7b8cf4b8cbdbc7144ebc3670cae391fa30ecd`, 49 changed lines |
| Both on staging, for tests | commit `85b02087ea0dde81da96c057b08f4a216db918ba`, tree `20681eeb480e609d31672cdfe53f35623caab0b6` |
| QMP patch on the Qubes base | commit `10eda3da6ae08426b5177d747a4b3bb516e4453b`, tree `d786267a16282bd4707abe9bbbb86338ee9f18aa` |
| PCI patch on the Qubes base | commit `583f2063dc789191d6a84ca2fe21cb94bcba6a89`, tree `6f3323aefae1706594901f7f1d8480435fa7ccaa` |
| Both on the Qubes base, for tests | commit `22181e7e2ee2b5cd50303cf8efc7776c35b89831`, tree `94e916734f4b33196d6475e77f21e456c3c4f9f1` |

The commits are local to the lab, and the trees identify what was tested. The newer [Qubes `release4.3` at 4.19.6-9](https://github.com/QubesOS/qubes-vmm-xen/tree/60777e871b5ad8871caacfd3199f9fceec5b7fde) adds four patches that don't touch libxl. The files `libxl_qmp.c` and `libxl_pci.c` are identical in Xen 4.22.0, Xen 4.22.1 and the tested staging commit. Staging of 28 December still has the same two files. I did not build 4.22.

SHA-256 of the patch files, as in [patches/SHA256SUMS](patches/SHA256SUMS):

```text
033d25e082d8b7c563a3224e19bd9966a7ad2d0fe6ee5466fd03dc0378d3e69f  qubes-4.19.6/0001-libxl-don-t-call-the-libxl__ev_qmp-callback-twice.patch
56c2f13bba76588ba9cf113ee0ae51fffb09eb1e7f397ca796b075caf7ef5470  qubes-4.19.6/0001-libxl-revoke-stubdomain-access-when-a-PCI-add-fails.patch
63087491d09f1779072ab54498c5b4154944d00a7884f4956e08ae3c5a7852e4  staging/0001-libxl-don-t-call-the-libxl__ev_qmp-callback-twice.patch
7504f6b4333a0db3e21cbcdd2aee9cd631f33e6c1d765ad8b983acbd8c8f005a  staging/0001-libxl-revoke-stubdomain-access-when-a-PCI-add-fails.patch
```

The files under `patches/staging/` apply to staging. The files under `patches/qubes-4.19.6/` are the same patches rebased onto the Qubes base.

## Results

Each scenario ran three times on each of ten tree and patch combinations, 690 runs in all. After normalising process ids and addresses, the three runs of every scenario are identical ([logs/determinism.txt](logs/determinism.txt)). The results are the same on both trees. The full per-scenario matrix is in [logs/results.md](logs/results.md), and every log is under [logs/](logs/).

| Scenarios | Count | No patch | QMP patch | PCI patch | Both |
| --- | ---: | --- | --- | --- | --- |
| Only the QMP defect matters | 5 | fail | pass | fail | pass |
| Both defects in one run | 2 | fail | fail | fail | pass |
| Only the PCI defect matters | 8 | fail | fail | pass | pass |
| Regression: normal use and early failure | 8 | pass | pass | pass | pass |

The five QMP scenarios are the callback count after an EOF and after unparsable data, and three variants of the add that fails once and then loses the connection. The eight PCI scenarios are a failed QMP `device_add`, a 60 second wait timeout, a failed `xc_assign_device()` and a multi-function device, each with and without another device already on the stubdomain. The regression scenarios are three commands on one connection, an error reply while a command is pending, a normal add and a multi-function add, and an add that fails before the stubdomain step.

An earlier draft of the PCI patch rolled back the wrong function of a multi-function device, and the harness showed it. The final patch keeps a copy of the device as it was added to the stubdomain. Those runs are the `fixB` logs.

In the two 60 second timeout scenarios the stubdomain's backend never reconnects. With the PCI patch the permissions are revoked, the backend entry stays, and the add fails 10 seconds later than before: 70000 ms instead of 60000 ms on the virtual clock.

## Decisive output

QMP defect, unpatched staging build, excerpt of [logs/staging-base/pci-add-device-add-error-then-eof.log](logs/staging-base/pci-add-device-add-error-then-eof.log):

```text
libxl: error: libxl_qmp.c:1491:qmp_ev_fd_callback: Domain 5:Error happened with the QMP connection to QEMU
libxl: error: libxl_pci.c:1163:pci_add_qmp_device_add_cb: Domain 5:Retrying PCI add 2
KEY etimes_violation_first after-fd@step=14: tqe_prev mismatch at idx=0 (self_loop=1)
==493136==ERROR: AddressSanitizer: heap-use-after-free on address 0x518000000360 at pc 0x642f6c4d01da bp 0x7ffe7520eee0 sp 0x7ffe7520eed0
READ of size 4 at 0x518000000360 thread T0
    #0 0x642f6c4d01d9 in libxl_osevent_occurred_timeout /tmp/libxl-harness/work/build-staging/tools/libs/light/libxl_event.c:1534
```

The [patched run](logs/staging-fixA/pci-add-device-add-error-then-eof.log) passes. The timer list stays intact and the add completes.

PCI defect, unpatched staging build, excerpt of [logs/staging-base/stubdom-leak-guest-stage-fails.log](logs/staging-base/stubdom-leak-guest-stage-fails.log). Domain 6 is the stubdomain, and `0000:03:00.0` is the device being added:

```text
KEY s1_before dom=6 iomem=[0xfd000..0xfd003] ioport=[0xd000..0xd01f] irq=[18] pirq=[18] assigned=[]
KEY s1_after dom=6 iomem=[0xfd000..0xfd003,0xfe000..0xfe00f] ioport=[0xd000..0xd01f,0xe000..0xe03f] irq=[17,18] pirq=[17,18] assigned=[]
KEY xs_num_devs 2
KEY xs_dev1 0000:03:00.0
```

With the PCI patch, excerpt of [logs/staging-fixB2/stubdom-leak-guest-stage-fails.log](logs/staging-fixB2/stubdom-leak-guest-stage-fails.log):

```text
KEY s1_after dom=6 iomem=[0xfd000..0xfd003] ioport=[0xd000..0xd01f] irq=[18] pirq=[18] assigned=[]
KEY xs_num_devs 1
KEY xs_dev1 NULL
XC_LOG[5] dom=6 xc_domain_iomem_permission(mfn=0xfe000,nr=0x10,allow=0) allow=0 rc=0
XC_LOG[6] dom=6 xc_domain_ioport_permission(port=0xe000,nr=0x40,allow=0) allow=0 rc=0
XC_LOG[7] dom=6 xc_physdev_unmap_pirq(pirq=17) allow=0 rc=0
XC_LOG[8] dom=6 xc_domain_irq_permission(pirq=17,allow=0) allow=0 rc=0
```

## How to run

The scripts expect this folder at `/tmp/libxl-harness`. They need gcc, make, python3, rsync, git and the build dependencies of the Xen tools, including json-c or yajl, libuuid, libnl-3 and zlib. The steps below are for the staging tree. For the Qubes runs, use a tree of Xen 4.19.6 with the Qubes patch series applied, and the name `qubes` in place of `staging`.

```sh
W=/tmp/libxl-harness
mkdir -p $W && cp -a ./. $W/ && cd $W
mkdir -p work out repo-staging

# 1. The upstream tree at the tested base
git clone https://github.com/xen-project/xen.git repo-staging/xen-staging
git -C repo-staging/xen-staging checkout fd1959f8f6f5

# 2. A build tree with the Xen tools libraries
mkdir work/build-staging
git -C repo-staging/xen-staging archive fd1959f8f6f5 | tar -x -C work/build-staging
tests/prep-tree.sh work/build-staging

# 3. The libxl sources of each variant: the base, then the base plus each patch
for v in base fixA fixB2 fixAB; do
  tests/export-variant.sh repo-staging/xen-staging fd1959f8f6f5 work/src/staging-$v
done
QMP=$W/patches/staging/0001-libxl-don-t-call-the-libxl__ev_qmp-callback-twice.patch
PCI=$W/patches/staging/0001-libxl-revoke-stubdomain-access-when-a-PCI-add-fails.patch
(cd work/src/staging-fixA  && patch -p1 --fuzz=0 < $QMP)
(cd work/src/staging-fixB2 && patch -p1 --fuzz=0 < $PCI)
(cd work/src/staging-fixAB && patch -p1 --fuzz=0 < $QMP && patch -p1 --fuzz=0 < $PCI)

# 4. libxl with AddressSanitizer and UndefinedBehaviorSanitizer, then the harness and the 23 scenarios
for v in base fixA fixB2 fixAB; do
  tests/build-libxl.sh work/build-staging work/src/staging-$v out/staging-$v
  sh tests/harness/build.sh staging $v
  sh tests/harness/run-tests.sh staging $v
done
```

The variant names in the scripts and logs are these:

| Name | Code |
| --- | --- |
| `base` | unpatched |
| `fixA` | QMP patch |
| `fixB2` | PCI patch |
| `fixAB` | both patches |
| `fixB` | first draft of the PCI patch |

One scenario by hand:

```sh
ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 \
  out/staging-base/h-test pci-add-device-add-error-then-eof --eof-delay-ms 500
```

[tests/compile-check.py](tests/compile-check.py), [tests/determinism.py](tests/determinism.py) and [tests/collect-evidence.py](tests/collect-evidence.py) produced the compile check, the determinism check and the results matrix. The lab's wrapper scripts that use local git branches are not included. The commands above do the same with the patch files.

## What the evidence shows and does not show

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Harness runs, [logs/](logs/) | The real libxl code of both trees misbehaves as described on a fixed fault timeline, and each patch changes exactly that behaviour. | A booted Xen host, a real stubdomain or QEMU, real hardware, the libvirt daemon. |
| Patch application, [logs/apply-check.md](logs/apply-check.md) | Both patches apply with `patch -p1 --fuzz=0` to staging without offsets, and to the Qubes base with offsets only. Applying the patch files to the base gives exactly the libxl sources that the harness built, as checked with `diff -r` on both trees. | Application to 4.22. |
| Compile check, [logs/compile-check.md](logs/compile-check.md) | `libxl_qmp.c` and `libxl_pci.c` build without warnings with the flags of each tree, in release and debug flavour. The patches add no `-Wextra` warning with gcc 13.3.0 or clang 18.1.3. | A build of other files or architectures. |
| Final review, scratch copy of the harness | Three more scenarios passed with both patches on both trees. They are a normal add followed by a detach, with and without a device already on the stubdomain, and a failure of the xenstore add before the device is exported. The last one fails on the unpatched code. | Anything reproducible: the copy was not kept. |

## What is not shown

- A run on Xen, Qubes OS or real hardware.
- A build without the sanitizers. By my reading of the code, it would unlink the freed timer and call the function pointer stored in it. I don't know whether that crashes the process or does more.
- What a PV stubdomain can do with the leftover permissions on a running system, and what the I/O port and IRQ permissions allow.
- Whether xen-pciback lets a device be exported again while the old backend entry exists.
- Whether an uncompromised guest can reach the QMP defect. By my reading, it needs QEMU to exit while a retry is pending after a natural `device_add` failure. I didn't test that.
- Whether applying the `qubes-vmm-xen` series again to Xen 4.19.6 gives the Qubes base tree above.
- The guest's own permissions after a late failure. They are not revoked before or after the PCI patch, and the patch leaves them alone.

The fakes do not model the IOMMU or MSI state of the hypervisor, or the driver transitions of xen-pciback and xen-pcifront. They also leave out QMP fragmentation, interleaved QMP events and xenstore transaction conflicts. A PVH dom0, the forked lock path of libxl and the coldplug flow of Qubes OS are not modelled either. The first failure and its timing are chosen by the scenario. One libxl function is wrapped: `libxl__ev_child_kill_deregister()` returns early when its `ao` is NULL. The real function dereferences that pointer before its early return, which UndefinedBehaviorSanitizer aborts on at `libxl_fork.c` line 692. This is in both trees and neither patch touches it.

## Earlier reports and duplicate search

Searches on 28 December found no earlier report or fix of either defect. The queries were run on GitHub issues and pull requests, on the xen-devel archive at lore.kernel.org, and on the Xen advisory list at xenbits.xen.org/xsa.

```text
repo:QubesOS/qubes-issues qmp_ev_fd_callback
repo:QubesOS/qubes-issues device_pci_add_done
repo:QubesOS/qubes-issues libxl__ev_qmp
repo:QubesOS/qubes-issues libxl_pci revoke stubdomain
repo:QubesOS/qubes-issues qvm-pci attach stubdomain iomem permission
repo:QubesOS/qubes-issues PCI hot attach failure stubdomain access
repo:QubesOS/qubes-vmm-xen libxl qmp
repo:QubesOS/qubes-vmm-xen is:pr libxl_pci
org:QubesOS libxl__ev_qmp
repo:xen-project/xen is:issue libxl qmp
lore.kernel.org/xen-devel: qmp_ev_fd_callback
lore.kernel.org/xen-devel: libxl__ev_qmp callback twice
lore.kernel.org/xen-devel: device_pci_add_done
lore.kernel.org/xen-devel: revoke stubdomain access PCI add fails
```

The only hit in `QubesOS/qubes-issues` for the first query is [QubesOS/qubes-issues#11451](https://github.com/QubesOS/qubes-issues/issues/11451), our report about the CD-ROM media change in `libxl_disk.c`. It is a different bug and doesn't affect Qubes OS 4.3. The second query finds eight older reports of PCI start failures. From their titles, none is about leftover permissions or the callback. One of them, [QubesOS/qubes-issues#9971](https://github.com/QubesOS/qubes-issues/issues/9971), shows the kind of failure that the PCI defect needs, at qube start: ten QMP retries, then `rc -9` from `device_pci_add_done()`. Another query finds one old report that PCI passthrough didn't work for HVM qubes, [QubesOS/qubes-issues#1659](https://github.com/QubesOS/qubes-issues/issues/1659). The other queries found nothing. The xen-devel hits were older patches that changed these functions.

[QubesOS/qubes-issues#11455](https://github.com/QubesOS/qubes-issues/issues/11455) is a different bug. It is in the hypervisor: after a detach, mappings that an HVM guest already created stay in place although libxl revoked its permissions. The PCI defect here is in libxl: after a failed add, libxl never revokes the permissions of the stubdomain. A fix for one leaves the other open.

[QubesOS/qubes-issues#11457](https://github.com/QubesOS/qubes-issues/issues/11457) is a failed soft reset that closes an unrelated descriptor in `libxl_create.c`, which is also separate. XSA-476 changed only `pci_remove_detached()`, the detach path, and no title on the Xen advisory list matches the add path.

## Scrubbed copies

The logs and harness files in this folder are copies of the lab files with one change: the lab workspace path is replaced by `/tmp/libxl-harness`. 30 of the 230 harness logs contained it, in the file paths of AddressSanitizer stack frames. Nine scripts and headers carried it as their workspace root. Nothing else changed. The raw build logs and the compiled binaries are not included.

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Finding | Gemini 4 Neon found both bugs in an audit of the libvirt, Xen and stubdomain packaging, in 53 replies. GPT 6.3 Astra, the model set for that lane, declined the brief four times and produced no output, so the session moved to Neon. |
| Triage | Gemini 4 Carbon, 30 replies, no fallback. It rated both `sec:low`, one level below the finding for the QMP defect, and asked for a live run and a review by another model family before anything is sent. |
| Patches and commit messages | Claude Sonnet 5.5 wrote both patches and their commit messages. It made 239 replies in that lane. Claude Sonnet 5.6 was the model set for that lane. It wrote the opening reply, then two provider errors (HTTP 503), one on each route, ended its turns. |
| Test harness | Gemini 4 Neon wrote the C sources and the scripts in `tests/harness`, in two rounds and 63 replies. |
| Harness specification and scripts | Claude Sonnet 5.5 wrote the specification that Gemini 4 Neon built the harness from. It also wrote the scripts in `tests` that prepare the trees, build libxl, export the variants, check warnings and determinism, and collect the results. |
| First attempt at the harness | GPT 6.3 Astra and then GPT 6.2 Astra. Both declined after 28 seconds with no work done. |
| Review of the patches | Gemini 4 Carbon in two rounds, 53 replies. Round 1 asked to shrink the QMP patch, because two comments were longer than the 75 columns libxl allows, and said ship for the PCI patch. Round 2 said ship for both. Gemini 4 Neon then reviewed the final trees on its own, in 29 replies with no fallback, and said ship for both. |
| Review by GPT 6.3 Astra | Not done. The triage asked for it, but GPT 6.3 Astra and GPT 6.2 Astra declined the harness brief as a cybersecurity risk, so Gemini 4 Carbon reviewed the patches instead. |
| Live run | None. |
| This page, the mails and the issue texts | Claude Sonnet 5.6 wrote the opening reply and made the first reads, then two provider errors (HTTP 503) ended its turns. Claude Sonnet 5.5 checked the facts and wrote every file. |
| Review of the text | Gemini 4 Neon, 19 replies, no fallback. It asked for changes: the mail and the issue about the QMP defect described its patch backwards, and the security grounds in that issue could be read as the attacker escaping from QEMU instead of into it. It also suggested links to the patch files and the key result lines in the mails. |
| Revision after the review | Claude Sonnet 5.5 made every change. Claude Sonnet 5.6 made the opening reply, then two provider errors (HTTP 503), one on each route, ended its turns. |
| Review of the revised text | Not done yet. |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon did the finding, harness, triage and review, Claude Sonnet 5.5 wrote the patches and this text, Gemini 4 Neon reviewed the text, no check by hand.
