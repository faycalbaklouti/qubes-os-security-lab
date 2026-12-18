# Council DOCS-PATCHES-2-A2-2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__expansion__v3-windows-gui__README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 41 s |
| reader patches__verified__expansion__v3-windows-gui__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |
| cut patches__verified__qemu-upstream-master__README.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 34 s |
| reader patches__verified__qemu-upstream-master__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |
| cut patches__verified__qwt-win64-upstream__README.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 38 s |
| reader patches__verified__qwt-win64-upstream__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut patches__verified__xen-upstream-staging__README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 40 s |
| reader patches__verified__xen-upstream-staging__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__expansion__v3-windows-gui__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-2/round-1/cut-patches__verified__expansion__v3-windows-gui__README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The GUI agent of Qubes Windows Tools reads past the end of its array of grant references after a Windows qube makes its desktop smaller, and it announces the old screen size to `qubes-guid`. After a resolution increase it sends too few grants instead." WITH "When a Windows qube lowers its resolution, the GUI agent reads past its grant-reference array and reports the old screen size to `qubes-guid`. When the resolution increases, it sends too few grants."
- REPLACE "Qubes Windows Tools are opt-in, and this sits outside the Qubes security bulletin bar, in" WITH "Qubes Windows Tools are opt-in. This falls below the Qubes security bulletin threshold. See"
- REPLACE "The evidence is a sanitizer test bound to the real source." WITH "The sanitizer test uses the actual source."
- REPLACE "After a resolution change inside the guest makes the framebuffer smaller, for example `1920x1080` -> `800x600`," WITH "When the guest shrinks its framebuffer from `1920x1080` to `800x600`,"
- REPLACE "allocates the grant-reference array in `CAPTURE_CONTEXT` for the new `800x600` surface: `469` grants, `1,876` bytes." WITH "allocates `469` grant references (`1,876` bytes) in `CAPTURE_CONTEXT` for `800x600`."
- REPLACE "After a grow to `2560x1440`, it sends only `2,025` of `3,600` grants." WITH "At `2560x1440` after an increase, it sends only `2,025` of `3,600` grants."
- REPLACE "`SendScreenGrants()` takes both the grant count and the announced dimensions from `context->Resolution`, inside the same `CAPTURE_CONTEXT` that allocated `context->GrantRefs`." WITH "`SendScreenGrants()` uses `context->Resolution` for both the grant count and the announced dimensions. The same `CAPTURE_CONTEXT` allocated `context->GrantRefs`."
- REPLACE "`StartFrameProcessing()` updates `g_ScreenWidth` / `g_ScreenHeight` from the captured resolution." WITH "`StartFrameProcessing()` updates both globals from the captured resolution."
- REPLACE "The same change, with the same `+` and `-` lines, is" WITH "The identical `+` and `-` lines appear in"
- REPLACE "The maintainer, omeg, asked for one more change on 10 December 2026 and approved the pull request the same day." WITH "On 10 December 2026, maintainer omeg requested one more change and approved the pull request."
- REPLACE "## How it applies and how it was tested" WITH "## Applying and testing the patch"
- REPLACE "The test where the globals change in the middle of a call simulates an update from another thread within one thread. It doesn't start a Windows worker thread." WITH "The single-threaded test changes the globals mid-call to simulate another thread's update. It starts no Windows worker thread."
- REPLACE "Two reviews from different model families passed it (`PASS`)." WITH "Two model families reviewed the patch: both `PASS`."

### Reader

1. The Windows GUI agent uses stale screen dimensions when sharing a resized desktop with `qubes-guid`. The patch makes it use the dimensions of the capture that allocated the grant references.

2. Users of the optional Qubes Windows Tools are affected. Lowering the resolution makes the agent read past its allocated array and report the old dimensions. Raising it makes the agent send too few grants. The visible effect on the user's desktop is not stated.

3. `SendScreenGrants()` gets both the grant count and the dimensions from `context->Resolution`. `StartFrameProcessing()` updates the global dimensions to match the capture.

4. The capture owns the grant array, so its dimensions determine how many references are available. Using those dimensions avoids relying on globals that can change independently.

5. I'd ask whether the maintainer's requested change is included and whether the patch builds and works in a Windows HVM. I'd want to see both resize directions and seamless mode tested with the actual Windows worker threads. The Linux harness can't establish that seamless mode never loops.

6. I would have skimmed these sentences:

   > The sanitizer test uses the actual source.

   > The identical `+` and `-` lines appear in `05-qubes-gui-agent-windows-screen-grants-size.diff`, sent as pull request qubes-gui-agent-windows#15.

   > It also stacks in either order with `../../saturation/s7-windows-tools-pvdrivers/qubes-gui-agent-windows.patch`, and both orders give the same tree, `3b5fb5df58`.

   > Two model families reviewed the patch: both `PASS`.

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section. I'd read the visible “Applying and testing the patch” section to understand what the sanitizer test proves. I wouldn't open “Review records” to answer that question.

## patches__verified__qemu-upstream-master__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-2/round-1/cut-patches__verified__qemu-upstream-master__README.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These three diffs fix bugs in the Xen backends of upstream QEMU: missing bounds on the USB address and port in `xen-usb`, the dirty bitmap of `xen-hvm`, and the search of chained entries in the Xen map cache. They are unsigned reference diffs under `CC0-1.0`, made against QEMU `master` `7223ad1c9ba358d5ead37c5b536061dfe2b3257c`." WITH "These three unsigned `CC0-1.0` reference diffs target QEMU `master` `7223ad1c9ba358d5ead37c5b536061dfe2b3257c`."
- DELETE "QEMU asks for human-written mail and filing, so only the `xen-usb` bug was reported, to the Xen security team, and it has no reply yet."
- REPLACE "zeroes the trailing bits of the last word" WITH "zeroes the last word's trailing bits"
- REPLACE "walks the bucket chains on a full cache invalidation, and clears `entry->flags = 0` when a bucket head is reset." WITH "walks bucket chains on full cache invalidation, and sets `entry->flags = 0` on bucket head reset."
- REPLACE "On 17 December 2026 there was no reply, and no `xen-usb` commit in QEMU since." WITH "As of 17 December 2026, no reply or new `xen-usb` commit in QEMU."
- REPLACE "QEMU's `docs/devel/llm-usage.rst` and its policy for confidential GitLab work items need a human rewrite and a human filing before anything goes directly to QEMU." WITH "QEMU's `docs/devel/llm-usage.rst` and confidential GitLab work item policy require a human to rewrite and file direct submissions."
- REPLACE "The [policy notes](../../../verification/verified-patches/qemu-upstream-master-2026-12-10.md) have the details." WITH "See the [policy notes](../../../verification/verified-patches/qemu-upstream-master-2026-12-10.md)."
- REPLACE "C test drivers were linked against the compiled `.o` objects of `master`" WITH "C test drivers linked against `master`'s `.o` files"
- REPLACE "The files use `.diff` extensions, so the Qubes R4.3 `.patch` files aren't counted twice." WITH "Using `.diff` avoids counting Qubes R4.3 `.patch` files twice."
- REPLACE "Check the files with `sha256sum -c SHA256SUMS.txt`." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. This page lists three reference fixes for QEMU’s Xen backends, covering USB requests, dirty page tracking and the memory mapping cache. It records which fixes were reported upstream and how they were tested.

2. The table suggests QEMU can accept invalid USB addresses or ports, mishandle dirty pages and match or invalidate cached mappings incorrectly. The consequences for users and which configurations are affected are not stated.

3. The fixes check USB address and port bounds, resize and correct the dirty bitmap for partial mappings, and make cache lookup and invalidation account for chained entries.

4. The rationale for the individual fixes is not stated. The page explains why two remain unpublished upstream: QEMU requires a human to rewrite and file them.

5. I’d check Trace 50 for a failure before and a passing result after each fix. Did the 105 unit tests run on the patched build? Were any of the three fixes exercised with a live Xen guest?

6. I would have skimmed these sentences:

   - “Target: `hw/usb/xen-usb.c` (`Fixes: 816ac92ef769`).”
   - “Target: `hw/i386/xen/xen-hvm.c` (`Fixes: 34fbbc164fde`, `Fixes: b4dd7802cac7`).”
   - “Target: `hw/xen/xen-mapcache.c` (`Fixes: 432d268c0552`).”
   - “Using `.diff` avoids counting Qubes R4.3 `.patch` files twice.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There’s no collapsed “Testing and verification” section. I’d open Trace 50 because the visible testing summary gives the unit suite result but doesn’t say what the individual test drivers demonstrated.

## patches__verified__qwt-win64-upstream__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-2/round-1/cut-patches__verified__qwt-win64-upstream__README.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "any local Windows user can get commands run as SYSTEM through the qrexec pipe" WITH "any local Windows user can run commands as SYSTEM through the qrexec pipe"
- REPLACE "All of them support" WITH "All support"
- REPLACE "## The diffs and where they were sent" WITH "## Upstream status"
- REPLACE "What it fixes, its target and its state upstream" WITH "Fix, target and upstream status"
- REPLACE "On 14 December he proposed keeping a stored list of approved file handlers, and this audit answered on 16 December with test results for two ways to store it; his choice is pending." WITH "On 14 December he proposed storing a list of approved file handlers. On 16 December we sent test results for two storage options. His choice is pending."
- REPLACE "A local user can no longer choose the account that runs the service handler." WITH "Local users can no longer choose which account runs the service handler."
- REPLACE "A hardening reference diff for a WMI interface that only Admin and SYSTEM reach" WITH "Only Admin and SYSTEM can reach this interface. This is a hardening diff"
- REPLACE "## How they were tested" WITH "## Testing"
- REPLACE "The original saturation bundle in [`../saturation/s7-windows-tools-pvdrivers/`](../saturation/s7-windows-tools-pvdrivers/) is kept unchanged, so that `pc-control-proofs` stay reproducible." WITH "The [original saturation bundle](../saturation/s7-windows-tools-pvdrivers/) remains unchanged so `pc-control-proofs` stay reproducible."
- REPLACE "The files here use `.diff` extensions, so the `.patch` files aren't counted twice." WITH "Using `.diff` here avoids counting `.patch` files twice."
- REPLACE "Check the files with `sha256sum -c SHA256SUMS.txt`." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. This page tracks six Qubes Windows Tools fixes and two reference diffs for Xen’s Windows PV drivers. It links each diff to its upstream status and distinguishes fixes tested under Wine from driver changes reviewed only in source.

2. Users of Windows qubes with Qubes Windows Tools installed can inadvertently start programs by opening URLs or files sent from another qube. Any local Windows user can run commands as SYSTEM through the qrexec pipe. The consequences of the missing GUI and driver bounds checks are not stated.

3. The changes restrict URL schemes and length, keep incoming files in a temporary directory, prevent program execution through `OpenInVM`, and tie service execution to the pipe client’s identity. They also correct screen grant sizes and add bounds checks for keycodes, network ring responses and WMI requests.

4. The page explains why the original proof bundle stays unchanged and why the new files use `.diff`. The rationale for most individual fixes is not stated. The choice of approved file handlers for `OpenInVM` is still under discussion.

5. I’d check whether diff `02` still contains the extension blocklist the maintainer asked to remove, and whether `03` and `04` must ship together. I’d also ask whether the six Qubes fixes have been tested in a real Windows qube, and whether the separate upstream series covers everything in `08`.

6. I would have skimmed these sentences:
   - “Also reported to `security@qubes-os.org` on 10 December 2026.” (Twice.)
   - “On 16 December we sent test results for two storage options.”
   - “For the `xenbus` and `xenvbd` submodule pins of `qubes-vmm-xen-windows-pvdrivers`, see [qubes-issues#11361](https://github.com/QubesOS/qubes-issues/issues/11361).”
   - “Using `.diff` here avoids counting `.patch` files twice.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There’s no collapsed “Testing and verification” section. I’d read the visible Testing section and open Trace 49 to see what the Wine tests actually exercised, particularly for client identity and file handling.

## patches__verified__xen-upstream-staging__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-2/round-1/cut-patches__verified__xen-upstream-staging__README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These five diffs carry three Xen fixes in the form upstream needs: a freed host page left in the p2m by an `ioreq` page, a host crash through a straddling MMIO access to the emulated IO-APIC, and missing bounds in `bind_pt_irq`." WITH "These five diffs cover three Xen fixes in upstream form."
- REPLACE "The diffs are minimal and single-concern, made against upstream" WITH "Each minimal diff addresses one problem in upstream"
- REPLACE "), and verified with `git apply --check` and `-Wall -Werror` hypervisor builds." WITH "). All passed `git apply --check` and `-Wall -Werror` hypervisor builds."
- REPLACE "The state upstream below is from the advisories, on 17 December 2026." WITH "Upstream status from the advisories, 17 December 2026:"
- REPLACE "The diffs are " WITH "Diffs: "
- REPLACE "The diff is " WITH "Diff: "
- REPLACE "The advisory is " WITH "Advisory: "
- REPLACE "The RFC that went to xen-devel on 11 December was marked superseded on 12 December." WITH "The 11 December RFC on xen-devel was marked superseded on 12 December."
- REPLACE "no reply to the private report or to the RFC on xen-devel of 11 December" WITH "no reply to the private report or the 11 December RFC on xen-devel"
- REPLACE "have the full eligibility matrix of all Xen patches in this repository" WITH "cover eligibility for every Xen patch in this repository"
- REPLACE "and the details of the `-Wall -Werror` builds." WITH "and `-Wall -Werror` build details."
- REPLACE "These 5 reference diffs for upstream `xen.git` mirror the Qubes R4.3 patches in" WITH "These 5 diffs mirror the Qubes R4.3 patches in"
- REPLACE "They use `.diff` extensions, so the `.patch` files aren't counted twice." WITH "The `.diff` extension avoids counting `.patch` files twice."

### Reader

1. This is an index of five reference diffs for three Xen bugs, with links to the advisories and test traces. As of 17 December, Xen had fixed the IO-APIC crash through XSA-549. The other two fixes were still outstanding.

2. An `ioreq` page can leave a freed host page mapped in the p2m. An MMIO access that straddles an emulated IO-APIC boundary can crash the host. An unprivileged `XSM_DM_PRIV` caller can trigger a hypervisor fault through `bind_pt_irq` on the tested Intel VT-d configuration. Who can trigger the first two bugs and which deployments are affected: not stated.

3. The page provides upstream versions of the Qubes R4.3 fixes for `staging` and, for the first two bugs, `stable-4.19`. The third fix makes the invalid interrupt binding return `-EINVAL` instead of faulting. How the first two fixes work: not stated.

4. The upstream diffs let readers check the fixes against Xen directly. The `.diff` extension avoids counting the same patches twice. Why these particular implementation approaches were chosen: not stated.

5. I'd check which branch and revision each live test actually exercised, whether the first two traces demonstrate the fixes and normal operation afterward, and why the third fix has no `stable-4.19` counterpart. I'd also check whether XSA-549 fully supersedes both IO-APIC diffs.

6. I skimmed these sentences:

   - “Each minimal diff addresses one problem in upstream `xen.git` (`staging` `0bb2cc5cde1d` / `12bd238473c9`, and `stable-4.19` `1d0012de0d4c`).”
   - “They change `xen/arch/x86/hvm/ioreq.c`, `xen/common/ioreq.c` and `xen/include/xen/ioreq.h` (`Fixes: 85a787c97be0`).”
   - “They change `xen/arch/x86/hvm/intercept.c` and `xen/arch/x86/hvm/vioapic.c` (`Fixes: 1e0d090f9df4`, `Fixes: 9f44b08f7d0e`).”
   - “It changes `xen/arch/x86/domctl.c` and `xen/drivers/passthrough/x86/hvm.c` (`Fixes: fbe487b996b5`).”
   - “These 5 diffs mirror the Qubes R4.3 patches in `../xen-qemu/`, `../post-saturation/p1-xen-419/` and `../saturation/s1-xen-boot/`.”
   - “The `.diff` extension avoids counting `.patch` files twice.”

7. There is no “Testing and verification” section to open. I'd follow the trace links for the first two fixes because only the third gives a visible before-and-after result.
