# Council DOCS-PATCHES-2-A2-2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__expansion__v3-windows-gui__README.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 41 s |
| reader patches__verified__expansion__v3-windows-gui__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut patches__verified__qemu-upstream-master__README.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 42 s |
| reader patches__verified__qemu-upstream-master__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |
| cut patches__verified__qwt-win64-upstream__README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 52 s |
| reader patches__verified__qwt-win64-upstream__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |
| cut patches__verified__xen-upstream-staging__README.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 27 s |
| reader patches__verified__xen-upstream-staging__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__expansion__v3-windows-gui__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-2/round-2/cut-patches__verified__expansion__v3-windows-gui__README.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When the resolution increases, it sends too few grants." WITH "At higher resolutions, it sends too few grants."
- REPLACE "Qubes Windows Tools are opt-in, and this sits outside the Qubes security bulletin bar, in" WITH "Qubes Windows Tools are opt-in. This falls below the Qubes security bulletin threshold. See"
- REPLACE "The evidence is a sanitizer test bound to the real source." WITH "A sanitizer test used the real source."
- DELETE " for `800x600`"
- REPLACE "It reads past the end of `context->GrantRefs`" WITH "It reads past `context->GrantRefs`"
- DELETE " and announces the stale dimensions to `qubes-guid`"
- REPLACE "At `2560x1440` after an increase," WITH "After resizing up to `2560x1440`,"
- DELETE "The same `CAPTURE_CONTEXT` allocated `context->GrantRefs`."
- REPLACE "when the requested mode matches `g_ScreenWidth` / `g_ScreenHeight`" WITH "when the requested mode matches both globals"
- REPLACE "The identical `+` and `-` lines appear in" WITH "The same `+` and `-` lines appear in"
- REPLACE "The single-threaded test changes the globals mid-call to simulate another thread's update." WITH "It changes the globals mid-call to simulate another thread's update."
- REPLACE "Check the file with `sha256sum -c SHA256SUMS.txt`." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. The Windows GUI agent uses outdated screen dimensions after a resolution change. The patch makes it calculate the number of grant references from the same capture that allocated them.

2. Users of Qubes Windows Tools are affected. Lowering the resolution makes the agent read beyond its allocated array and report the wrong screen size. Raising it makes the agent send too few grant references.

3. `SendScreenGrants()` takes both the grant count and screen dimensions from `context->Resolution`. `StartFrameProcessing()` also updates the global dimensions to match the capture.

4. The capture owns the array and knows its actual dimensions. Reading those dimensions avoids relying on globals that can change independently. The existing `SetVideoMode()` check prevents repeated mode changes.

5. Was the maintainer’s requested change incorporated into this exact patch? I’d also want a live Windows build and tests resizing in both directions, including seamless mode. The Linux harness doesn’t exercise the real Windows worker threads.

6. I would have skimmed these sentences:
   - “The same `+` and `-` lines appear in `05-qubes-gui-agent-windows-screen-grants-size.diff`, sent as pull request qubes-gui-agent-windows#15.”
   - “The patch applies with `git am --whitespace=error` onto `QubesOS/qubes-gui-agent-windows` `origin/HEAD` (`e32cf3a072`, `v4.2.3`), as recorded in the manifest of upstream heads.”
   - “It also stacks in either order with `../../saturation/s7-windows-tools-pvdrivers/qubes-gui-agent-windows.patch`, and both orders give the same tree, `3b5fb5df58`.”
   - “Two model families reviewed the patch: both `PASS`.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There’s no “Testing and verification” fold here. I would open one to check the before-and-after sanitizer results and whether the corrected grant counts were verified in both resize directions. I wouldn’t open “Review records” on a first pass.

## patches__verified__qemu-upstream-master__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-2/round-2/cut-patches__verified__qemu-upstream-master__README.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These three diffs fix bugs in the Xen backends of upstream QEMU. They bound the USB address and port in `xen-usb`, fix the dirty bitmap of `xen-hvm`, and fix the search of chained entries in the Xen map cache." WITH "These three diffs bound the USB address and port in `xen-usb`, fix the `xen-hvm` dirty bitmap, and fix how the Xen map cache searches chained entries."
- REPLACE "They are unsigned `CC0-1.0` reference diffs against QEMU `master`" WITH "These unsigned `CC0-1.0` diffs target QEMU `master`"
- REPLACE "## Where they were sent" WITH "## Upstream status"
- REPLACE "On 17 December 2026 there was no reply, and no new `xen-usb` commit in QEMU." WITH "As of 17 December 2026, there was no reply or new `xen-usb` commit in QEMU."
- REPLACE "## How they were tested" WITH "## Testing"
- REPLACE ", and QEMU's unit suite passed (`105/105` OK)." WITH ". The unit suite passed (`105/105` OK)."

### Reader

1. This page lists three reference fixes for QEMU’s Xen backends, covering USB input validation, dirty page tracking and memory mapping. It records which fixes were reported upstream and what testing was done.

2. The table identifies three implementation defects, but their observable consequences and who encounters them are not stated.

3. The first diff checks USB addresses and port numbers. The second corrects bitmap sizing, trailing bits and offsets, and skips requests covering less than one page. The third corrects how QEMU finds and invalidates chained cache entries and clears stale flags.

4. The reason for choosing these particular fixes is not stated. The `.diff` extension avoids double-counting the Qubes R4.3 patches. The page also explains why two fixes weren't submitted upstream.

5. I'd check whether the 105 passing tests ran against patched or unpatched QEMU. Does Trace 50 show each defect before the fix and the expected behavior afterward? I'd also ask what each defect means for a guest or its host.

6. I would have skimmed or skipped these sentences:

   - “These three diffs bound the USB address and port in `xen-usb`, fix the `xen-hvm` dirty bitmap, and fix how the Xen map cache searches chained entries.”
   - “See the [policy notes](../../../verification/verified-patches/qemu-upstream-master-2026-12-10.md).”
   - “Using `.diff` avoids counting Qubes R4.3 `.patch` files twice.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There's no collapsed “Testing and verification” section. I'd open Trace 50 because the visible Testing section gives the unit suite result but doesn't say what the three test drivers demonstrated.

## patches__verified__qwt-win64-upstream__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-2/round-2/cut-patches__verified__qwt-win64-upstream__README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These diffs fix the opt-in Qubes Windows Tools and two Windows PV drivers." WITH "The fixes cover the opt-in Qubes Windows Tools and two PV drivers."
- REPLACE "Diffs `01` to `06` are single-concern upstream pull requests." WITH "Upstream PRs `01` to `06` each address one problem."
- REPLACE "Diffs `08` and `09` are unsigned `CC0-1.0` reference diffs for the Xen Project's Windows PV drivers." WITH "Diffs `08` and `09` are unsigned `CC0-1.0` references for the Xen Project's Windows PV drivers."
- REPLACE "State on 18 December 2026, from advisory 40 and" WITH "As of 18 December 2026, per advisory 40 and"
- REPLACE "`qubes.OpenInVM` puts the file into its temporary directory and doesn't start programs." WITH "`qubes.OpenInVM` saves the file in its temporary directory without starting programs."
- REPLACE "On 14 December he proposed storing a list of approved file handlers." WITH "On 14 December he proposed saving a list of approved file handlers."
- REPLACE "Local users can no longer choose which account runs the service handler." WITH "Local users can no longer choose the service handler's account."
- REPLACE "Bounds of ring responses in `xenvif`." WITH "Ring response bounds in `xenvif`."
- REPLACE "Bounds in the WMI interface of `xeniface`." WITH "WMI bounds checks in `xeniface`."
- REPLACE "Only Admin and SYSTEM can reach this interface. This is a hardening diff (source review only, not built with the WDK)." WITH "Only Admin and SYSTEM can reach this interface. Hardening only (source review only, no WDK build)."
- REPLACE "Under Wine 10.0 each failed its test before the fix and passed it after" WITH "Under Wine 10.0 each test failed before the fix and passed after"
- REPLACE "The [original saturation bundle](../saturation/s7-windows-tools-pvdrivers/) remains unchanged so `pc-control-proofs` stay reproducible." WITH "The unchanged [original saturation bundle](../saturation/s7-windows-tools-pvdrivers/) keeps `pc-control-proofs` reproducible."
- REPLACE "Using `.diff` here avoids counting `.patch` files twice." WITH "Using `.diff` avoids counting `.patch` files twice."

### Reader

1. This is an index of six proposed fixes for Qubes Windows Tools and two reference patches for Xen Windows PV drivers. It records what each fix covers, where it stands upstream and how far testing went.

2. Users of Windows qubes with Qubes Windows Tools installed can inadvertently start programs when opening URLs or files sent to the qube. Any local Windows user can run commands as SYSTEM through the qrexec pipe. The GUI agent and two PV drivers also lack bounds checks, but the consequences aren't stated. Only Admin and SYSTEM can reach the affected `xeniface` interface.

3. The fixes restrict URL schemes and length, save incoming files without launching programs, identify pipe clients and prevent callers from choosing the service account. They also correct screen grant sizes, reject invalid keycodes and add bounds checks to both drivers.

4. The pipe fixes address both client identification and account selection. For file opening, the maintainer prefers explicitly approved handlers over an extension blocklist, but the storage design remains undecided. The rationale for the other implementation choices is not stated.

5. I'd ask whether diff `02` matches the current PR and whether `03` and `04` must ship together. I'd also check whether the six fixes work in a real Windows qube, including normal file opening and qrexec use. The Wine results don't establish that. Neither driver patch has been built with the WDK.

6. I would have skimmed or skipped these sentences:

   - “Upstream PRs `01` to `06` each address one problem.”
   - “Also reported to `security@qubes-os.org` on 10 December 2026.” (Both occurrences.)
   - “On 16 December this audit sent test results for two storage options.”
   - “For the `xenbus` and `xenvbd` submodule pins of `qubes-vmm-xen-windows-pvdrivers`, see qubes-issues#11361.”
   - “marmarek closed it on 11 December 2026: "Batch hypercall series is in process of upstreaming, we'll update once it's fully there".”
   - “The unchanged original saturation bundle keeps `pc-control-proofs` reproducible.”
   - “Using `.diff` avoids counting `.patch` files twice.”

7. There's no collapsed “Testing and verification” section. I would follow the Trace 49 link in the visible Testing section to see exactly what failed before and passed after, particularly for the two pipe fixes.

## patches__verified__xen-upstream-staging__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-2/round-2/cut-patches__verified__xen-upstream-staging__README.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These five diffs carry three Xen fixes in upstream form. They fix" WITH "These five diffs fix"
- REPLACE "Each section below gives the upstream state from the advisories on 17 December 2026." WITH "Upstream status is from the advisories dated 17 December 2026."
- REPLACE "Upstream: no Xen fix or XSA yet, and no reply from the Xen security team is recorded." WITH "Upstream: no Xen fix or XSA yet, and no recorded reply from the Xen security team."
- REPLACE "Upstream: fixed by XSA-549 on 11 December 2026. The 11 December RFC on xen-devel was marked superseded on 12 December." WITH "Upstream: XSA-549 fixed the crash on 11 December 2026. The 11 December xen-devel RFC was marked superseded on 12 December."
- REPLACE "cover eligibility for every Xen patch in this repository" WITH "cover every Xen patch in this repository"
- REPLACE "The `.diff` extension avoids counting `.patch` files twice." WITH "Using `.diff` avoids counting `.patch` files twice."

### Reader

1. This page collects five reference diffs for three Xen bugs and links to the advisories and live test results. Xen has fixed the IO-APIC crash upstream, but the other two bugs remain open as of 17 December 2026.

2. An `ioreq` page leaves a freed host page mapped, a straddling MMIO access can crash the host, and an unprivileged `XSM_DM_PRIV` caller can trigger a hypervisor fault through `bind_pt_irq`. Who can trigger the first two bugs and which Qubes configurations are affected: not stated.

3. The diffs address the stale mapping and the IO-APIC crash on both `staging` and `stable-4.19`. The `staging` IRQ fix rejects the invalid request with `-EINVAL` instead of faulting. The mechanics of the first two fixes are not stated.

4. Each diff isolates one problem for upstream review. The `.diff` extension avoids double-counting the corresponding Qubes patches. Why these particular code changes were chosen is not stated.

5. I'd check whether the IO-APIC reference diffs differ from XSA-549, why there's no `stable-4.19` IRQ diff, and whether each live test used the exact diff linked here. I'd also check which configurations expose each bug.

6. I skimmed these sentences:
   - “They change `xen/arch/x86/hvm/ioreq.c`, `xen/common/ioreq.c` and `xen/include/xen/ioreq.h` (`Fixes: 85a787c97be0`).”
   - “They change `xen/arch/x86/hvm/intercept.c` and `xen/arch/x86/hvm/vioapic.c` (`Fixes: 1e0d090f9df4`, `Fixes: 9f44b08f7d0e`).”
   - “It changes `xen/arch/x86/domctl.c` and `xen/drivers/passthrough/x86/hvm.c` (`Fixes: fbe487b996b5`).”
   - “These 5 diffs mirror the Qubes R4.3 patches in `../xen-qemu/`, `../post-saturation/p1-xen-419/` and `../saturation/s1-xen-boot/`.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There's no “Testing and verification” section to open. I'd follow the trace links, particularly for the first two bugs, because only the IRQ section gives a before-and-after result on the page.
