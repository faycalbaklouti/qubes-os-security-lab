# Intel GPU SR-IOV, Xen PCI passthrough and qubes-core-admin: 8 isolation findings with 25 commits

This bundle covers 8 isolation bugs in Intel GPU SR-IOV and PCI passthrough on Qubes OS. They sit in the Linux PCI backend for Xen and the Intel Xe driver, in Xen and its toolstack, and in the Qubes admin daemon. Each bug has a patch, and the patches form 25 commits across 3 repositories. We keep the series in this public tracker and open no minor upstream PRs. A ninth finding, `SRIOV-01`, is dropped because it duplicates `QubesOS/qubes-issues#11523`.

`SRIOV-04` is the one finding proved live. With the stock `xen-pciback` module on Qubes OS 4.3.2, a PCI device that one qube used with `permissive=True` stays permissive after that qube shuts down. The next qube that gets the same device with `permissive=False` inherits the relaxed config-space filtering. We ran `before -> after -> regression -> reversal` on a real dom0, and the patched module cleared the flag every time. An independent priority check rated it `[sec:low]` (tracker-only plus an upstream Linux RFC), because exposure needs the same device to be reassigned in the same boot after an explicit `permissive=True` use. An earlier verification pass had rated it higher.

## Findings

`SRIOV-01` is not in the table. It duplicates `QubesOS/qubes-issues#11523` and `QubesOS/qubes-vmm-xen#233`.

| ID | Repository | Scope | Patch files |
|---|---|---|---|
| `SRIOV-02` | `linux-xe` | A PF driver can take part in the FLR of its VFs, so `drm/xe` finishes sanitizing a VF before the reset returns | `linux-xe/0009`, `linux-xe/0010` |
| `SRIOV-03` | `linux-xe`, `xen-sriov`, `qubes-core-admin` | `drm/xe` refuses sysfs VF disable while VFs are assigned (driver removal still disables), Xen refuses to tear down Xen state for a guest-assigned device and refuses to split a PF and its VFs between guests, `qubesd` refuses to start such a qube, and `libxl` takes back access after a failed attach | `linux-xe/0008`, `xen-sriov/0001`, `xen-sriov/0002`, `xen-sriov/0011`, `qubes-core-admin/0001`, `qubes-core-admin/0002` |
| `SRIOV-04` | `linux-xe` | `xen-pciback` resets permissive mode when a device is released | `linux-xe/0001` |
| `SRIOV-05` | `xen-sriov` | VT-d and AMD IOMMU flush the device IOTLB or ATC when a device moves, invalidation waits can time out, and a VF no longer uses a queue depth it does not have (partly implemented) | `xen-sriov/0003` to `xen-sriov/0007` |
| `SRIOV-06` | `linux-xe`, `xen-sriov` | Reset errors reach the caller in `xen-pciback` and `libxl` instead of being dropped (partly implemented, no ACS or ATS enforcement yet) | `linux-xe/0002`, `xen-sriov/0008` |
| `SRIOV-07` | `xen-sriov` | VF memory decode uses the PF SR-IOV control, and VF BAR sizes are read with bounds (Xen part only) | `xen-sriov/0009`, `xen-sriov/0010` |
| `SRIOV-08` | `linux-xe` | `xen-pciback` waits for pending operations on release, keeps a VF alive while its PF unbinds it, releases the right quirk and frees what init took | `linux-xe/0004` to `linux-xe/0007` |
| `SRIOV-09` | `linux-xe`, `qubes-core-admin` | A guest sees the correct class and IDs for a VF, and qubesd looks up a device again if it was missing before (partly implemented: the duplicate part 3b is dropped and Xen vPCI VF BAR population is not done) | `linux-xe/0003`, `qubes-core-admin/0003`, `qubes-core-admin/0004` |

The Linux and Xen patches are exported as RFC mails (`[RFC PATCH n/N]`). The Qubes patches are plain `[PATCH n/N]`. No commit carries a `Signed-off-by` or `Co-authored-by` line.

## Series, bases and heads

| Repository | Commits | Base | Head | Round 5 head tree |
|---|---:|---|---|---|
| `linux-xe` | 10 | `d88db0afbbce4f1e9d73fcd16ec4ed872b6a5bc5` | `6cc075ebdb7506f9764fd980d4ddb72b18fbf160` | `53828f3a412957a4ba9dfb24d07716683a5a2254` |
| `xen-sriov` | 11 | `c80235986e8efc5a704ed836da6600f0223838a4` | `ee3fb1b41074905755d712bb53ab55ea9f9a3c19` | `c893197715359d822a1f3e12ce8726b9a2db800f` |
| `qubes-core-admin` | 4 | `8e45f31d198d5e70a991e77ab38395ea60424ada` | `d595947388ddfe3f1be1bde71fed19fb29976cf1` | `1626aa60bbcdd603ada5270e088dfe591bac982c` |

Round 5 changed only `xen-sriov` patch 11 (`libxl: take back the access of an unassigned PCI device`). The other 24 patches are byte-identical to Round 4. The independent code review of Round 5 ended in a pass. It matched all 25 exports to Git and all 64 listed SHA-256 digests to the files.

## Verification

There are three kinds of evidence, and they answer different questions.

| Kind | What ran | Result |
|---|---|---|
| Live, Qubes OS 4.3.2 | `SRIOV-04` only: stock module, then patched module, then a second `permissive=True` qube, then stock module again | Stock keeps the flag, patched clears it and blocks offset `0xe8` again, the regression qube works and clears on exit, and reversal brings the stock bypass back |
| Extracted C, GCC 13.3 with ASan and UBSan | 35 single-commit cases in total: 29 fail behaviorally before their fix commit and pass after it, and 6 test newly added helpers and have no pre-fix run | All 34 applicable cases pass on the final trees. The 35th, single-commit `pciback-init-failure-quirk`, passes at `c3124ac2c4fe`. `libxl-add-unwind` fails 7 of 32 checks on the Round 4 head `ebebd354a` and passes 32 of 32 on the Round 5 head `ee3fb1b41` |
| `qubes-core-admin` unit tests | PCI tests (`qubes/tests/devices_pci.py`) and device tests (`qubes/tests/devices.py`) | 33 PCI tests and 54 device tests pass on the final tree. The device tests also pass on the base |

The live run used these packages and settings:

| Item | Value |
|---|---|
| Kernel | `kernel-6.18.51-1.qubes.fc41.x86_64` |
| Xen | `xen-hypervisor-4.19.5-2.fc41.x86_64` |
| Qubes dom0 | `qubes-core-dom0-4.3.51-1.fc41.noarch` |
| libvirt libxl driver | `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64` |
| KSM | `dom0_ksm=0` and `outer_host_ksm=0` |
| Stock `xen-pciback.ko` SHA-256 | `ea34083bc08166a340ea6d4bd2faf9ffb107ee140d3e9c75ffa48ac138259c58` |
| Patched `xen-pciback.ko` SHA-256 | `c20c3c8912d96a2a54eed4da400d7cb8cd30e8fa9ed68751d5154e3c670635f4` |
| `rpm -V` of the stock module | `CLEAN` before the run and `CLEAN` after it (`final_rpm_V_stock_ko=CLEAN`) |
| Test qubes left behind | none (`remaining_ta_vms=NONE`) |

<details>
<summary>Live SRIOV-04 lines: before and after</summary>

BEFORE, stock module. The permissive flag from the first qube is still set while a strict qube runs:

```text
  [ta-perm-a perm=True] sysfs_permissive_after_exit=[0000:00:03.0]
  [ta-perm-b perm=False] sysfs_permissive_during=[0000:00:03.0]
  [ta-perm-b perm=False] libvirt_writeFiltering=[default-strict]
  [ta-perm-b perm=False] sysfs_permissive_after_exit=[0000:00:03.0]
```

AFTER, patched module. The flag is cleared on exit, and the strict qube is blocked again at offset `0xe8`:

```text
patched_loaded_permissive=[]
  [ta-perm-a perm=True] sysfs_permissive_after_exit=[]
  [ta-perm-b perm=False] sysfs_permissive_during=[]
    [ 2449.163120] pciback 0000:00:03.0: xen-pciback: Driver tried to write to a read-only configuration space field at offset 0xe8, size 2. This may be harmless, but if you have problems with your device:
                   1) see permissive attribute in sysfs
  [ta-perm-b perm=False] sysfs_permissive_after_exit=[]
```

</details>

<details>
<summary>Live SRIOV-04 lines: regression and reversal</summary>

Regression, patched module. A second `permissive=True` qube still gets permissive mode and clears it on exit:

```text
--- Normal-use regression: second permissive=True VM still works and clears on exit ---
  [ta-perm-reg perm=True] sysfs_permissive_during=[0000:00:03.0]
  [ta-perm-reg perm=True] libvirt_writeFiltering=[writeFiltering='no']
  [ta-perm-reg perm=True] sysfs_permissive_after_exit=[]
```

Reversal, stock module restored. The bypass is back:

```text
=== PHASE 3: REVERSAL (stock xen-pciback.ko restored) ===
restored_stock_permissive=[]
  [ta-perm-a perm=True] sysfs_permissive_after_exit=[0000:00:03.0]
  [ta-perm-b perm=False] sysfs_permissive_during=[0000:00:03.0]
  [ta-perm-b perm=False] sysfs_permissive_after_exit=[0000:00:03.0]
final_rpm_V_stock_ko=CLEAN
remaining_ta_vms=NONE
```

</details>

<details>
<summary>Decisive harness lines</summary>

`SRIOV-04` harness `pciback-permissive-reset`, before and after the fix commit. The failing checks say that permissive mode and `warned_on_write` survive release to the next domain:

```text
--- pre-fix (5007d85b01a4^): exit 1
    RESULT: FAIL (2 check(s) failed)
--- post-fix (5007d85b01a4): exit 0
    RESULT: PASS
```

Round 5 `libxl-add-unwind`, the only case that changed in the last round:

```text
--- libxl-add-unwind at ebebd354a: exit 1
RESULT: FAIL (7 check(s) failed)
--- libxl-add-unwind at ee3fb1b41: exit 0
    RESULT: PASS
```

The failures on the old head are a Xenstore failure of the first stage leaving 3 grants, 0 revokes, 3 ranges and a mapped IRQ, a failed second memory grant giving 2 grants and 3 revokes, and a failed IRQ permission grant leaving a permission balance of -1.

`qubes-core-admin` final tree:

```text
33 passed, 1 warning in 1.46s
54 passed, 1 warning in 3.98s
```

`git diff --check` on all three series:

```text
linux-xe: 10 commits clean=True, base..HEAD clean=True
xen-sriov: 11 commits clean=True, base..HEAD clean=True
qubes-core-admin: 4 commits clean=True, base..HEAD clean=True
```

</details>

## Limitations

- No live Intel SR-IOV GPU hardware was available. None of the `drm/xe` changes ran on Xe hardware. The `xe` VF reset callbacks ran on the real per-GT FLR state machine, extracted, with the GuC played by its real transitions.
- This bundle builds no full Linux kernel, Xen hypervisor or `libxl`. The one exception is the patched `xen-pciback.ko` module that the live run loaded, built for the dom0 kernel listed above. The C harnesses test functions extracted from the real sources, with userspace mocks for kernel, Xen and sysfs interfaces.
- There are no real concurrency stress tests. The locking and lifetime changes are tested by scripted orderings, with hooks at the points where the other side would run, and not by racing threads. The IOMMU tests model the documented in-order queue, not a real IOMMU.
- `libxl_x86.c:934-946` still has a gap that the Round 5 review found and that is unchanged from the base. If the GSI permission grant itself fails after the mapping, the helper returns without unmapping. The Round 5 pass covers the Round 4 stubdomain Xenstore and partial-failure rollback cases, and not this separate helper failure.
- Four findings are incomplete. `SRIOV-05` and `SRIOV-06` are only partly done. `SRIOV-07` covers only the Xen side. `SRIOV-09` dropped the duplicate part 3b. We did not add ACS or ATS enforcement to Xen or to the Qubes admin code, and we did not touch Xen vPCI VF BAR population.
- Some gaps are listed as open items in `MANIFEST.json`. `linux-xe/0005` still detaches whatever driver is bound to an idle VF, because the helper needed to detach one given driver is not exported. The AMD waits for DTE and page flushes still poll without a limit, as upstream does. In `xen-sriov/0004`, `dev_invalidate_sync()` still returns an unresolved-DID timeout without running the handler and ignores a timeout on a device that is already broken.
- `libxl` still does not deassign a device when the Xenstore write after the assignment fails.
- The live proof covers `SRIOV-04` only, on one device type in one dom0. The other seven findings have unit-level proof only.

## Files

- [`patches/`](patches/) holds the 25 patch files, one folder per repository
- [`MANIFEST.json`](MANIFEST.json) lists base, head, commits, findings, caveats, open items and a SHA-256 for all 64 patch, test and log files
- [`verification.log`](verification.log) holds the C harness runs, the unit test runs and the diff checks
- [`live-qubes-4.3.2-before-after-reversal.log`](live-qubes-4.3.2-before-after-reversal.log) is the full live `SRIOV-04` log
- [`code-review.md`](code-review.md) is the independent code review record

<details>
<summary>Models used</summary>

The list comes from the recorded sessions of this work.

| Step | Model |
|---|---|
| Finding hunt | Gemini 4 Carbon (GPT-6.3 Astra declined to run vulnerability discovery and produced no findings) |
| Independent verification of the findings | Gemini 4 Neon |
| Patches, tests and the verification log, Rounds 1 to 5 | Claude Sonnet 5.5 |
| Code review, Rounds 1 to 5 | GPT-6.3 Astra |
| Live `SRIOV-04` harness run and orchestration | Gemini 4 Neon |
| Priority check for `SRIOV-04` | GPT-6.3 Astra |
| This page, Round 1 and Round 2 revision | Claude Sonnet 5.5 |
| Review of this page, Rounds 1 and 2 | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches and this page, GPT-6.3 Astra reviewed the code, and Gemini 4 Neon verified findings and ran live checks, with no check by hand.
