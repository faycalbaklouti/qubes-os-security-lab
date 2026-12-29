# Proof: a discrete Intel GPU is treated as the integrated GPU and gets host VGA access

When an admin assigns a discrete Intel GPU to an HVM qube on Qubes OS 4.3, libxl and QEMU treat the card as the host's integrated GPU (IGD). A card of the VGA or Display class, which should include Intel Arc cards, matches. The qube and its stubdomain then get Xen permission for the legacy VGA ports and memory of the host, and part of that permission stays after the card is detached. Upstream Xen has the same detection and detach gaps, but `gfx_passthru` defaults to off there. The automatic default, the VGA port grants and the OpRegion grants are Qubes patches.

Security grounds: the attacker has root in a qube that an admin gave a discrete Intel GPU, or has compromised the stubdomain of such a qube. The attacker gets Xen permission for the legacy VGA ports and memory of the host. The PCI bus routes those addresses to the primary VGA device. A compromised stubdomain keeps part of the permission after a detach. The boundary is the one between the qube and the display hardware of the host. The precondition is opt-in hardware, so default installs are not affected. In unit tests of the real libxl code I showed that the permissions are granted and never revoked. A header test showed that the real QEMU check accepts the same device. I did not run anything on hardware.

Priority is low. The setup is opt-in. The effect is raw access to the legacy VGA registers and window of the primary VGA device. This access does not show the dom0 screen on a KMS driver. The detach part needs a compromised stubdomain.

What was not tested: nothing here ran on a machine with an IOMMU and a discrete Intel GPU, and none of the tests ran on a Xen host. The Qubes OS 4.3.2 test system is a virtual machine whose Xen reports `virt_caps: pv hvm hap gnttab-v1`, without `hvm_directio`, so it can't pass a PCI device through. The unit tests replace libxc, so they show what libxl asks Xen to do and not what Xen allows. What Xen and QEMU do with the permissions comes from reading their code. The two Qubes pull requests stay drafts until the change runs on real PCI passthrough hardware.

Report and fixes:

- Issue: [QubesOS/qubes-issues#11523](https://github.com/QubesOS/qubes-issues/issues/11523)
- Draft fix for libxl: [QubesOS/qubes-vmm-xen#VMM_PR_PLACEHOLDER](https://github.com/QubesOS/qubes-vmm-xen/pull/VMM_PR_PLACEHOLDER)
- Draft fix for QEMU: [QubesOS/qubes-vmm-xen-stubdom-linux#STUB_PR_PLACEHOLDER](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/STUB_PR_PLACEHOLDER)
- Upstream Xen: reported without embargo to `security@xenproject.org` on 2026-12-29, message ID XEN_MAIL_MSGID_PLACEHOLDER, with [the RFC patch](patches/upstream-xen/0001-RFC-libxl-pci-restrict-IGD-and-revoke-VGA-iomem.patch)
- Related report: [QubesOS/qubes-issues#10613](https://github.com/QubesOS/qubes-issues/issues/10613), an Intel Arc A380 that doesn't work when passed to an HVM qube

## What changed

| Repository | Base | Change |
| --- | --- | --- |
| `qubes-vmm-xen` `release4.3` | `bc267922e79e60d5e75827c02862807404a43011` | patches `1019` and `1021` |
| `qubes-vmm-xen` `main` | `2b5ce0da24613a60fce335a47cbf0f646e306769` | patches `1019` and `1021` |
| `qubes-vmm-xen-stubdom-linux` `release4.3` | `45b6b8687b080947b2643910c5897ad3d95ddc50` | QEMU patch `0022` |
| `qubes-vmm-xen-stubdom-linux` `main` | `33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8` | QEMU patch `0022` |
| Xen `staging` | `3f7532382465341db50c4055f23b0012cf10ed5f` | RFC patch |
| Xen `stable-4.19` | `f671f965a5177551a0e9de482346ac0d71e114c5` | RFC patch applies |
| Xen `RELEASE-4.19.6` | `54ee7c511ae7f5cac195cce271564a1a339ae99a` | RFC patch applies |

The libxl patches change one function that decides what the IGD is, `pci_devs_have_igd()`. A device counts only when it sits at `0000:00:02.0`, comes from Intel and has the VGA or Display class. Detection, the VGA grant and a new revoke on detach all use it. `1019` is 59 changed lines and `1021` is 120. The revoke takes back the VGA memory, the two VGA port ranges and the OpRegion pages from the qube and from its stubdomain. `1021` also reads the OpRegion address once, skips it when the register is 0 or all ones, and checks the result of `fread()`, which returns a count and not a negative error. The QEMU patch `0022` adds the vendor and address test to `is_igd_vga_passthrough()` and changes 6 lines. The RFC patch for upstream Xen is the same libxl change without the Qubes-only grants and changes 48 lines.

After the change a discrete Intel GPU is passed like a discrete AMD or Nvidia card: no automatic `gfx_passthru`, no VGA ranges. On upstream Xen, a domain with `gfx_passthru` set and a discrete Intel GPU then fails to start with "unable to detect required gfx_passthru_kind", as it already does for the GPUs of other vendors.

The Qubes commits are not signed yet. The trees are what was tested and reviewed. Signing the commits changes their hashes and leaves the trees as they are:

```text
qubes-vmm-xen release4.3                   50b6a32866b825f25303db4aa90686f2226edbb8
qubes-vmm-xen main                         26fee1155d8d40de9a81f5d0ddac527fea9b5d37
qubes-vmm-xen-stubdom-linux release4.3     0399890201d7f66b466b0c19e2a71b2a67dada18
qubes-vmm-xen-stubdom-linux main           fa8e5d2df3815de769c555733613f766d1adae4b
Xen staging with the RFC patch             022517d47f8c874f8ae2fc41e88af2e62f8b8247
```

The patches are in [`patches/`](patches/), with these sha256 sums. The paths are relative to that directory:

```text
8e2b08fd28b69b3e2667c12c3f44895f04edc5516505ad4a93d8babcb7b6f2ec  upstream-xen/0001-RFC-libxl-pci-restrict-IGD-and-revoke-VGA-iomem.patch
381c09f22418da896b71f5304bb95174920cece1d70f60c17d66046be5c0914e  qubes-vmm-xen/main/1019-libxl-only-consider-0000-00-02.0-an-IGD.patch
3ef569b73eae539878fc0f747aa52a7f65dd8d975313c440ea3a1aed9e04602b  qubes-vmm-xen/main/1021-libxl-revoke-IGD-permissions-on-detach.patch
5f7137fc2f162725021aed1ca1ddebbb3f6c2b3c4a8e506b5d2c13d5fd26764e  qubes-vmm-xen/release4.3/1019-libxl-only-consider-0000-00-02.0-an-IGD.patch
740323af404f14aba8f2a262a1900579efddc3c9833422ff75b5726bc46828fc  qubes-vmm-xen/release4.3/1021-libxl-revoke-IGD-permissions-on-detach.patch
aa97c7e49a16e0fced64af328d370743554aa6bffcff6215c30b7c17b44ec47d  qubes-vmm-xen-stubdom-linux/0022-hw-xen-only-consider-0000-00-02.0-an-IGD.patch
```

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Unit test of libxl (below) | What libxl asks Xen to grant and revoke for each device, before and after the change | What Xen then allows, or anything on hardware |
| Header test of QEMU (below) | Which devices the IGD test of QEMU accepts, before and after | A run of the full QEMU |
| Patch stack checks (below) | The patches apply with no fuzz, `rpmbuild -bp` succeeds and `tools/libs` builds with `-Werror` | A package build with `qubes-builderv2` |
| Reading the Xen and QEMU code (below) | What the permissions and mappings do | A run on a real Xen host |
| [Review of the trees](code-review.md) | A review of the code and the trees by another model family, with the verdict ship | A run on hardware |

## Unit test of libxl

The harness copies the changed libxl functions out of `libxl_pci.c` at a given commit without editing them. It compiles them against the real `libxl_internal.h` of the matching Xen tree. It replaces only the outside world:

- the libxc calls, which are recorded
- the stubdomain lookup, logging and allocation
- the opening and seeking of a PCI `config` file, which is counted and can be made to fail
- `/sys/bus/pci`, a fake directory per scenario

The sources are in [`harness/`](harness/). The scripts use absolute paths from the machine that ran them.

The scenarios cover:

- detection and the automatic kind of `gfx_passthru` for an Arc-like GPU at `0000:03:00.0`, with the VGA class and with the Display class
- the same for the IGD, an IGD function 1, a device at `0001:00:02.0`, and other devices at `0000:00:02.0`
- grants for each of these, with and without a stubdomain, and a short or unreadable OpRegion register
- detach of the IGD with and without a stubdomain, of the Arc-like GPU, and of other devices at `0000:00:02.0`, and a failed or forced detach
- an OpRegion register of 0 or all ones, and a `config` file that can't be sought

| Stack | Scenarios | Failing before | Failing after |
| --- | --- | --- | --- |
| `release4.3`, Xen 4.19.6 | 36 | 20 | 0 |
| `main`, Xen 4.22.1 | 36 | 20 | 0 |
| Xen `staging`, RFC patch | 28 | 13 | 0 |

Each run is built with AddressSanitizer and UBSan, and again with MemorySanitizer. After the change there is no sanitizer report in any run. Under MemorySanitizer the old Qubes code stops at its first use of the uninitialized OpRegion address. The eight scenarios on each Qubes stack that must not change, which detect and grant the IGD and cover two detach cases, record the same 45 libxc calls before and after. On upstream the seven such scenarios record the same 15 calls.

Before the change, the Arc-like GPU is detected as the IGD and libxl issues seven calls (`main` stack, ASan and UBSan). Dom 5 is the qube and dom 6 its stubdomain:

```text
RESULT grant_arc_vga_gives_nothing    FAIL  ret=0, 7 grants issued
   call[0] iomem dom=6 mfn=0xa0 n=0x20 allow=1
   call[1] iomem dom=5 mfn=0xa0 n=0x20 allow=1
   call[2] memmap dom=6 gfn=0xc0 mfn=0xc0 n=0x20 add=1
   call[3] ioport dom=6 port=0x3b0 n=0xc allow=1
   call[4] ioport dom=5 port=0x3b0 n=0xc allow=1
   call[5] ioport dom=6 port=0x3c0 n=0x20 allow=1
   call[6] ioport dom=5 port=0x3c0 n=0x20 allow=1
```

After the change the same scenario issues no call. A detach of the IGD revoked only the BARs before the change. It now also revokes the VGA memory, the VGA ports and the OpRegion pages, for dom 5 and again for dom 6 (the lines for dom 5, from the same binary run with `-v`):

```text
RESULT detach_igd_revokes_dom_and_stub PASS
   call[0] iomem dom=5 mfn=0xe0000 n=0x1000 allow=0
   call[1] ioport dom=5 port=0x4000 n=0x40 allow=0
   call[2] iomem dom=5 mfn=0xa0 n=0x20 allow=0
   call[3] ioport dom=5 port=0x3b0 n=0xc allow=0
   call[4] ioport dom=5 port=0x3c0 n=0x20 allow=0
   call[5] iomem dom=5 mfn=0x6c5a9 n=0x3 allow=0
```

The logs are in [`logs/`](logs/). The `-v` runs, which also print the calls of passing scenarios, are in [`logs/verbose/`](logs/verbose/).

## Header test of QEMU

The test compiles the real QEMU function that decides whether a device is the IGD. It takes the function from the tree that `quilt push -a` produced, with the device struct of the same tree. It runs on QEMU 9.0.2 for `release4.3` and on QEMU 11.1.3 for `main`. It has 10 cases. Four must keep their result and six must be rejected. Before the patch 6 of the 10 fail, after it all 10 pass, on both versions. `quilt push -a` succeeds with 22 patches on QEMU 9.0.2 and 20 patches on QEMU 11.1.3, and `0022` applies with no offset and no fuzz.

## Patch stack checks

| Check | `release4.3` | `main` |
| --- | --- | --- |
| Spec patches applied with `patch --fuzz=0` on the release tarball | 87 of 87, none failed or fuzzed | 63 of 63, none failed or fuzzed |
| `rpmbuild --nodeps -bp` of `xen.spec` | exit 0 | exit 0 |
| `tools/libs` including `libxenlight.so` built with `-Werror` | 0 warnings | 0 warnings |
| `1019` alone built with `-Werror` | 0 warnings | 0 warnings |

The RFC patch for upstream Xen was checked on three trees:

| Check | `staging` | `stable-4.19` | `RELEASE-4.19.6` |
| --- | --- | --- | --- |
| `git am`, no fuzz | pass | pass | pass |
| `tools/libs` built with `-Werror` | 0 warnings | 0 warnings | not built |

## Reading the code

These are the places where the claims about Xen and QEMU come from. Links go to Xen at `RELEASE-4.19.6` and QEMU at `v9.0.2`. I did not run any of this.

| Claim | Where |
| --- | --- |
| With `igd-passthru` on, QEMU maps the VGA ports 3b0 to 3bb and 3c0 to 3df and the memory a0000 to bffff to the same host addresses | [`xen_pt_register_vga_regions()`][qemu-vga] |
| Xen forwards the guest's accesses to those ports to the real ports | [`g2m_portio_read()`][g2m] |
| Xen maps the memory into the guest, and removing the mapping leaves the I/O memory permission in place | [`XEN_DOMCTL_memory_mapping`][memmap] |
| A clean detach removes the guest's permission for the ports, not the stubdomain's | [`XEN_DOMCTL_ioport_mapping`][ioport] |
| libxl revokes only the BARs of the device on detach | [`pci_remove_detached()`][remove] |

[qemu-vga]: https://gitlab.com/qemu-project/qemu/-/blob/v9.0.2/hw/xen/xen_pt_graphics.c#L53-L83
[g2m]: https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/arch/x86/hvm/io.c#L184-L216
[memmap]: https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/common/domctl.c#L450-L473
[ioport]: https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/arch/x86/domctl.c#L678-L698
[remove]: https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/tools/libs/light/libxl_pci.c#L2190-L2229

[XSA-476](https://xenbits.xen.org/xsa/advisory-476.html) fixed the same kind of gap for 64-bit BARs. The VGA range is not a BAR, so that fix does not cover it.

## Caveats

- The grants are shown in unit tests with libxc replaced. The effect of the permissions on a real Xen host is not shown.
- Whether a write to the legacy VGA ports and memory changes anything depends on whether the primary GPU of the host still decodes legacy VGA. This access does not show the dom0 screen on a KMS driver, because those frame buffers live in high memory.
- The PCI class of a real Intel Arc card was not checked. The unit test uses an Arc-like device of the VGA class and of the Display class.
- libxl also compared only the bus, device and function, so a display device at `0001:00:02.0` was treated as the IGD and got the OpRegion pages of `0000:00:02.0`. I don't know of hardware with such a device, and the fix checks the segment as hardening.
- The revoke removes the permission to map. QEMU still removes the existing mappings when it deletes the device. A forced detach of a stubdomain that never deletes the device was not exercised. The VBIOS mapping that `1017` makes for the stubdomain is not undone, because Xen ignores it for the PV stubdomain that libxl starts.
- When the OpRegion register of the IGD is 0, the fix skips the OpRegion and libxl still succeeds. What QEMU does when the guest maps an OpRegion that has no address was not tested.
- No `qubes-builderv2` package build, no openQA GPU passthrough run and no full QEMU build were done. `release4.3` and `main` were checked with the same tests.

## Files

- [`patches/`](patches/) holds the six patches listed above.
- [`logs/`](logs/) holds the harness runs, the apply, `rpmbuild` and quilt logs, and the build summaries.
- [`logs/verbose/`](logs/verbose/) holds the `-v` runs of the after-change binaries and the matching before-change runs.
- [`harness/`](harness/) holds the test sources and scripts.
- [`code-review.md`](code-review.md) is the review of the trees.

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Analysis | Gemini 4 Carbon (68 turns) |
| Verification | Gemini 4 Neon (25 turns) |
| Code and tests, first revision | Claude Sonnet 5.5 (161 turns, 2 attempts of Claude Sonnet 5.6 returned HTTP 503 with no output) |
| Code and tests, second revision | Claude Sonnet 5.5 (160 turns) and Claude Sonnet 5.6 (1 turn, 2 further attempts returned HTTP 503 with no output) |
| Code and tree review, both revisions | Gemini 4 Neon (19 and 13 turns) |
| Prose | Claude Sonnet 5.5 (97 turns in the first draft, then the second revision) and Claude Sonnet 5.6 (1 initial read/setup turn in the first draft, 2 further attempts there and 2 at the start of the second revision returned HTTP 503 with no output) |
| Prose review | Gemini 4 Neon (15 turns in the first review, then the second review) |

The counts are the assistant turns that completed without an error (text or tool calls) in each step's session transcript. A request that failed with an error and returned nothing is not counted. The second prose revision and the second prose review have no counts, because their transcripts were not final when this table was written.

</details>

Written with AI assistance: Claude Sonnet 5.5 and Claude Sonnet 5.6 wrote the patches and this text, Gemini 4 Neon reviewed both, and Gemini 4 Carbon found the problem, with no manual check.
