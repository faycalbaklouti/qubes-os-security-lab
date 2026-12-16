# Council FINDINGS-EXP-U55, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 53 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U55/round-3/cut-docs-prose.patch` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Qubes OS excludes denial of service from its security threat model, so this belongs in folder 02 and gets no Qubes OS issue." WITH "Qubes OS excludes denial of service from its threat model, so this gets no Qubes OS issue."
- REPLACE "The Xen Project counts a guest that crashes the host as a security issue, so the bug goes to Xen." WITH "Xen treats a guest crashing the host as a security issue."
- REPLACE "A general protection fault stops Xen and all qubes, losing unsaved work." WITH "The general protection fault costs all qubes their unsaved work."
- DELETE "No Xen release has a fix."
- REPLACE "Qubes OS needs no action, hence folder 02." WITH "Qubes OS needs no action."
- REPLACE "In the test, dom0 detected the new USB tablet only when the old guest unmasked the controller's interrupt." WITH "dom0 detected the USB tablet only after the old guest unmasked the interrupt."
- REPLACE "The security rules of the Xen Project count both as security issues." WITH "Xen classifies both as security issues."
- DELETE "- The first pass rated the stale entry `sec:low` for Qubes OS. The Qubes OS tools can't reach it."
- DELETE "- Verification used dom0 as the new owner. Only the first pass tested a second HVM guest."
- REPLACE "Every other function that walks the descriptor list holds `pcidevs_lock()`. These are the MSI lookup, the cleanup when a device is removed, the restore of MSI state and the debug dump." WITH "All other descriptor list walks hold `pcidevs_lock()`: MSI lookup, device removal cleanup, MSI state restore and the debug dump."
- REPLACE "The patches of the two prototype fixes." WITH "Both prototype patches."
- REPLACE "The logs use `<lab>` for lab paths and `<lab-host>` for the lab host. The build host reads `<builder>`." WITH "The logs use `<lab>` for paths, `<lab-host>` for the lab host and `<builder>` for the build host."
- REPLACE "The paths of the lab are shortened to `<lab>`." WITH "Lab paths appear as `<lab>`."
- REPLACE "A test guest kept access to the MSI-X masks of a second HVM guest after a forced detach moved the device from the first guest to the second." WITH "After a forced detach, the test guest kept access to the MSI-X masks of the new owner, a second HVM guest."
- REPLACE "The two logs that reached the `xl dmesg` error check showed no errors." WITH "Both logs that reached the `xl dmesg` check showed no errors."

### Reader

1. **What is this about?** Two Xen MSI-X bugs previously identified by source review have now been demonstrated on the hypervisor shipped with Qubes OS 4.3.2. The advisories document their impact, the evidence and the limits of the prototype fixes.

2. **What goes wrong today, and for whom?** A compromised `sys-net` or `sys-usb` can crash the entire machine, costing users unsaved work in every qube. Separately, after an administrator forcibly detaches and reassigns a PCI device, its former owner can interfere with interrupt delivery to the new owner. Normal Qubes OS tools don't reach the second case.

3. **What does the change do?** It adds two advisories, an audit report and supporting proof pages. It distinguishes results on the shipped hypervisor from tests on source builds and corrects earlier conclusions. It doesn't change Xen or publish the prototype patches.

4. **Why this approach?** The earlier audit hadn't demonstrated either effect in practice. Separate proof pages let readers distinguish confirmed behavior from suspected consequences and understand why the two findings have different implications for Qubes OS and Xen.

5. **What would you check or ask before merging?** I'd check that the linked logs support the results and that the prototype fixes are described consistently. In particular, the race proof says the same runs didn't crash with the fix, but its table shows fixed release builds only. I'd also ask whether the incomplete boot and ping checks were investigated. Without an unmodified baseline, I can't tell whether those failures are regressions. Finally, I'd check whether Xen has confirmed the classifications, since both reports remain unsent.

6. **Which sentences did I skim or would I skip?**

   - “See the [proof][proof], the [runs on Xen built from source][src] and the [audit notes][notes].” (Repeated in both advisories.)
   - “An earlier audit downgraded both bugs after observing no live effect.”
   - “The first pass reviewed Xen 4.19.6.”
   - “The stale-entry runs in the [other proof folder](../../xenproject__xen__msix-stale-entry-after-forced-detach/source-build-runs/README.md) use the same lab scripts.”
   - “The logs use `<lab>` for paths, `<lab-host>` for the lab host and `<builder>` for the build host.”
   - “The test guest got a plain name (`msix-race-xtf`), and its output tags start with `MSIX_RACE_`.”
   - “The logs use `<lab>` for paths and `<lab-host>` for the lab host.”
   - “The test guest got a plain name (`msix-stale-xtf`), and its output tags start with `MSIX_STALE_`.”
   - “Written with AI assistance.” (Repeated on all six pages.)

7. **Would I open "Testing and verification"?** Yes, to check the distinction between shipped and source builds and the incomplete regression results. I didn't see a collapsed section with that title in the supplied text. The proof pages present those results directly.
