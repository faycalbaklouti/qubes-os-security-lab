# Council FINDINGS-EXP-U55, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 61 cuts applied, 0 not found | - | - | 77 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U55/round-2/cut-docs-prose.patch` (61 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The race uses two vCPUs of the qube, and the default `sys-net` and `sys-usb` have two." WITH "The race uses two vCPUs, the default for both `sys-net` and `sys-usb`."
- REPLACE "On the shipped Qubes OS 4.3.2 hypervisor this crashed the host from the default `sys-usb` and from the default `sys-net`." WITH "Both default qubes crashed the host on the shipped Qubes OS 4.3.2 hypervisor."
- REPLACE "This is a denial of service. The Qubes OS threat model doesn't count that as a security issue, so this page is in folder 02 and Qubes OS gets no issue of its own." WITH "Qubes OS excludes denial of service from its security threat model, so this belongs in folder 02 and gets no Qubes OS issue."
- REPLACE "Only the crash was shown: no read or write of freed memory was observed." WITH "Only the crash was shown, not a read or write of freed memory."
- REPLACE "A prototype fix stopped the crash in test builds ([Fix state](#fix-state))." WITH "Test builds with a [prototype fix](#fix-state) didn't crash."
- REPLACE "the shipped hypervisor crashed from the default `sys-usb` after 143 seconds and from the default `sys-net` after 15 seconds." WITH "the shipped hypervisor crashed from both default qubes."
- REPLACE "Xen stops with a general protection fault. All qubes stop and lose unsaved work." WITH "A general protection fault stops Xen and all qubes, losing unsaved work."
- REPLACE "Both runs show the same Xen fault. From run 1:" WITH "Both runs show the same Xen fault (run 1 below):"
- REPLACE "Both devices were emulated by the outer KVM host, and KSM was on there, so the times only show that the window is easy to hit in that setup." WITH "The outer KVM host emulated both devices with KSM on. The times show only that the race was easy to hit there."
- REPLACE "On Qubes OS 4.3.2 the first command prints `xen-hypervisor-4.19.6-7.fc41.x86_64`, an affected version." WITH "On Qubes OS 4.3.2, `xen-hypervisor-4.19.6-7.fc41.x86_64` is affected."
- REPLACE "`qvm-pci` lists each PCI device with the qube it is attached to." WITH "`qvm-pci` lists devices and their qubes."
- REPLACE "A line with `MSI-X: Enable` means that the device has MSI-X." WITH "`MSI-X: Enable` indicates MSI-X support."
- REPLACE "One possibility: a qube with a single vCPU can probably not race itself," WITH "A qube with one vCPU probably can't race itself,"
- REPLACE "When Xen fixes the bug, Qubes OS will get the fix with a Xen update." WITH "Qubes OS will get the fix through a Xen update."
- REPLACE "The precondition is an administrator who runs" WITH "An administrator must run"
- REPLACE "The administrator then gives the device to another domain while the guest keeps running." WITH "They must then reassign the device while the guest keeps running."
- REPLACE "So Qubes OS needs no action, and this page is in folder 02." WITH "Qubes OS needs no action, hence folder 02."
- REPLACE "On Xen built from source, the same with two HVM guests, and a prototype fix that stops it." WITH "Source builds reproduced it with two HVM guests."
- DELETE "The old guest can stop and restart the new owner's device interrupts at will and read one mask bit per vector."
- REPLACE "In the test, dom0 detected a newly plugged-in USB tablet only when the old guest unmasked the controller's interrupt." WITH "dom0 detected the new USB tablet only when the old guest unmasked the controller's interrupt."
- REPLACE "The domain also has to keep running while you give the device to dom0 or another domain." WITH "The domain must keep running during reassignment to dom0 or another domain."
- REPLACE "When Xen destroys a domain, it removes all MSI-X table entries of that domain, by source reading." WITH "Source review shows that Xen removes all the domain's MSI-X table entries on shutdown."
- REPLACE "With it, the second guest stayed unaffected in a debug and a release build." WITH "The second guest was unaffected in both debug and release builds."
- REPLACE "The audit showed two Xen bugs live on the shipped Qubes OS 4.3.2 hypervisor." WITH "Both Xen bugs reproduced on the shipped Qubes OS 4.3.2 hypervisor."
- REPLACE "Both are security issues under the rules of the Xen Project, and each has a bug report for Xen without a patch, written but not sent yet." WITH "Xen classifies both as security issues. Both Xen reports are written without patches and remain unsent."
- REPLACE "An earlier audit downgraded both bugs after observing no live effect. This audit reproduced both on source builds, then on the shipped Qubes OS hypervisor." WITH "An earlier audit downgraded both bugs after observing no live effect. Both reproduced on source builds before verification on the shipped hypervisor."
- REPLACE "the precondition is narrower than the first pass said" WITH "the first pass missed a precondition"
- REPLACE "The kind of the stale entry for Qubes OS (first pass: `sec:low`)" WITH "Qubes OS classification of the stale entry (first pass: `sec:low`)"
- REPLACE "KSM was on at the outer KVM hosts of both labs. Timing numbers on these pages only show that a window is easy to hit there." WITH "Both outer KVM hosts had KSM on. Timings show only that the race was easy to hit there."
- DELETE "Neither shared bare-metal host was crash-tested."
- REPLACE "Where the two passes disagree, these pages follow the verification:" WITH "Verification corrected the first pass:"
- REPLACE "The first pass called its builds shipped. They were rebuilt from source, with another toolstack, dom0, device model and guest." WITH "The first pass mislabeled source builds as shipped. Its toolstack, dom0, device model and guest differed."
- REPLACE "The first pass suggested a use-after-free. Only the crash was shown." WITH "Only a crash was shown, not the suspected use-after-free."
- REPLACE "The verification showed the stale entry with dom0 as the new owner. The result with a second HVM guest rests on the first pass alone." WITH "Verification used dom0 as the new owner. Only the first pass tested a second HVM guest."
- REPLACE "The first pass reviewed Xen 4.19.6 source. Verification rechecked only domain teardown and found the reference count fix listed last." WITH "The first pass reviewed Xen 4.19.6. Verification rechecked only domain teardown and found the reference count fix below."
- REPLACE "The [proof of the race][p08] also holds later runs on the shipped build and runs on test builds of the fix, beside the runs of this audit." WITH "The [race proof][p08] includes this audit's runs, later runs on the shipped build and tests of the fix."
- REPLACE "The runs of the first pass are in [its source-build folder][p08s]." WITH "See the [first-pass source builds][p08s]."
- REPLACE "These runs come from the first pass of the audit." WITH "These are the first-pass runs."
- REPLACE "A small test guest crashed Xen 4.19.6 built from source, in debug and release builds, with both test devices." WITH "A small test guest crashed both debug and release builds of Xen 4.19.6 with both test devices."
- REPLACE "With a prototype fix, the same runs ended without a crash." WITH "The same runs didn't crash with a prototype fix."
- REPLACE "The shipped binary crashed in the runs of the [main proof](../README.md)." WITH "The [main proof](../README.md) shows the shipped binary crashing."
- REPLACE "Each crash is the same fault in the descriptor walk, called from the MSI-X table range check." WITH "All crashes show the same fault in the descriptor walk during the MSI-X table range check."
- REPLACE "`wall_sec` is the time until the ssh session of the harness to the test dom0 ended, so for a crash it comes after the fault." WITH "`wall_sec` measures time until the harness SSH session to dom0 ended, after the fault in crash runs."
- REPLACE "The suffixes `dbg` and `rel` mean debug and release." WITH "`dbg` means debug and `rel` means release."
- REPLACE "Its patch isn't published, because the reports to the Xen Project describe the fix in words." WITH "The patch is unpublished. Xen reports describe the fix in words."
- REPLACE "A Linux HVM guest with the e1000e boots, pings and shuts down three times, and the device is then assigned and deassigned six times." WITH "The test runs three boot, ping and shutdown cycles on a Linux HVM guest, then six e1000e assignment and deassignment cycles."
- REPLACE "The paths of the lab read `<lab>` in the logs, and its host reads `<lab-host>`. The build host reads `<builder>`." WITH "The logs use `<lab>` for lab paths, `<lab-host>` for the lab host and `<builder>` for the build host."
- REPLACE "The Xen hashes in the logs (`xen_sha256`) are those of the lab builds." WITH "`xen_sha256` identifies the lab builds."
- DELETE "An HVM guest whose MSI-X device is taken away by a forced detach keeps access to the interrupt masks of that device."
- REPLACE "Under the security rules of the Xen Project this is a guest acting on the interrupts of another domain." WITH "Xen treats interference with another domain's interrupts as a security issue."
- REPLACE "The default `sys-usb` initially owned the USB controller. Each row is one step of `logs/run02-stale-entry.log`: the line that `xl debug-key Q` printed for the device, or what dom0 saw." WITH "The default `sys-usb` initially owned the USB controller. The table shows `xl debug-key Q` output and dom0 observations from `logs/run02-stale-entry.log`."
- REPLACE "A plug before the masking (`usb 1-1: Product: QEMU USB Tablet`) shows that the controller worked normally in dom0." WITH "Before masking, dom0 detected the tablet normally (`usb 1-1: Product: QEMU USB Tablet`)."
- REPLACE "On source builds, the first pass reproduced the effect with a second HVM guest as the new owner. A prototype fix stopped it. Those runs are in [`source-build-runs/`](source-build-runs/README.md)." WITH "The [first-pass source builds](source-build-runs/README.md) reproduced the effect with a second HVM guest as the new owner. A prototype fix stopped it."
- REPLACE "The device was an emulated NEC xHCI controller with 16 vectors, which the test system had given to the default `sys-usb`. That qube is an HVM qube with its device model in a stub domain." WITH "The default `sys-usb` had an emulated NEC xHCI controller with 16 vectors. It ran as an HVM qube with its device model in a stub domain."
- REPLACE "Both functions are the same in Xen 4.19.6, 4.22.0 and `staging` at `e1b61f9f54f7` (14 December 2026), by source reading." WITH "Source review found both functions identical in Xen 4.19.6, 4.22.0 and `staging` at `e1b61f9f54f7` (14 December 2026)."
- REPLACE "The logs keep the full output of the Xen debug keys Q, M and i for each step." WITH "The logs include full Xen debug output for keys Q, M and i at each step."
- REPLACE "With a prototype fix, the second guest stayed unaffected." WITH "The prototype fix protected the second guest."
- REPLACE "In the three builds without the fix, Guest A read the mask state of Guest B." WITH "Without the fix, Guest A read Guest B's mask state."
- REPLACE "The `c10reverted` build had the fix applied and then reverted." WITH "`c10reverted` had the fix applied, then reverted."
- REPLACE "The `xl dmesg` error check at the end printed nothing in the two logs that reach it." WITH "The two logs that reached the `xl dmesg` error check showed no errors."
- REPLACE "The paths of the lab are shortened to `<lab>` and its host to `<lab-host>`." WITH "The logs use `<lab>` for paths and `<lab-host>` for the lab host."

### Reader

1. The audit confirms two Xen MSI-X bugs that an earlier review had downgraded. Both reproduced on the hypervisor shipped with Qubes OS 4.3.2, but neither qualifies for a Qubes security bulletin.

2. A compromised `sys-net` or `sys-usb` with an MSI-X device can crash the entire machine, costing every qube its unsaved work. Separately, an administrator who forcibly detaches and reassigns a device while its old guest remains running can leave that guest in control of the new owner's interrupt masks. Normal Qubes device management doesn't trigger the second bug.

3. The change adds two advisories, an audit report and supporting test records. It corrects the earlier classifications, distinguishes shipped binaries from source builds, and documents the prototype fixes and their limitations. It doesn't ship a Xen fix.

4. The shipped-binary tests establish that both problems affect the packaged hypervisor. The separate source-build results show what the prototype fixes achieved under different conditions. Keeping both advisories outside the Qubes threat-model folder reflects the project's exclusion of denial of service and the second bug's dependence on manual intervention.

5. I'd check three things before merging:
   - Why did the individual prototype release builds complete only two of three and one of three normal boot cycles? Without an unmodified baseline, I can't tell whether those failures are regressions.
   - Does the stale-entry prototype address everything the main proof says a fix must do? Its description appears narrower.
   - Does Xen's published security policy support the classification of both findings? The reports are still unsent, so “Xen classifies both as security issues” could be mistaken for an upstream decision.

6. I would have skipped these sentences on a first pass, mostly because the tables already give the result or the information matters only when inspecting the logs:

   - “See the [proof][proof], the [runs on Xen built from source][src] and the [audit notes][notes].” (Both advisories.)
   - “Qubes OS will get the fix through a Xen update.”
   - “Both reproduced on source builds before verification on the shipped hypervisor.”
   - “The first pass mislabeled source builds as shipped.”
   - “Its toolstack, dom0, device model and guest differed.”
   - “The verification ran the shipped binary in a Qubes OS dom0.”
   - “These are the first-pass runs.”
   - “The patch is unpublished.”
   - “Xen reports describe the fix in words.”
   - “The logs use `<lab>` for lab paths, `<lab-host>` for the lab host and `<builder>` for the build host.”
   - “The test guest got a plain name (`msix-race-xtf`), and its output tags start with `MSIX_RACE_`.”
   - “These runs come from the first pass of the audit.”
   - “The suffixes `dbg` and `rel` mean debug and release.”
   - “The logs use `<lab>` for paths and `<lab-host>` for the lab host.”
   - “The test guest got a plain name (`msix-stale-xtf`), and its output tags start with `MSIX_STALE_`.”
   - “The Xen hashes in the logs (`xen_sha256`) are those of the lab builds.”
   - “Written with AI assistance.” (Repeated on all six pages.)

7. There is no “Testing and verification” fold in the supplied text. I would open one if it contained the normal-use results and the distinction between shipped and prototype builds. The incomplete boot cycles are the main reason I'd look beyond the advisory summaries.
