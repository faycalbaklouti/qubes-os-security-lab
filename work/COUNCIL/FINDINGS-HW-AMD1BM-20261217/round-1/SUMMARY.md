# Council FINDINGS-HW-AMD1BM-20261217, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 34 cuts applied, 0 not found | - | - | 65 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-HW-AMD1BM-20261217/round-1/cut-docs-prose.patch` (34 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Nothing was measured on AMD hardware." WITH "That test didn't cover AMD."
- REPLACE "Checks on a bare-metal AMD Ryzen 7 9700X found no new security issue. They confirmed on real AMD hardware the signal of [advisory 77][adv77]:" WITH "Checks on a bare-metal AMD Ryzen 7 9700X found no new security issue. They confirmed the signal in [advisory 77][adv77]:"
- REPLACE "Starting a USB qube with a USB controller of the CPU reset the host when dom0's own USB driver had used that controller earlier in the boot." WITH "Starting a USB qube with the CPU's USB controller reset the host when dom0's driver had used it earlier in the boot."
- REPLACE "An independent check by a model of another family compared every result with the logs and the Xen source and reran parts of them on the same host. It confirmed all of them." WITH "A model from another family confirmed every result against the logs and Xen source and repeated some tests on the same host."
- REPLACE "The checks used eleven boots. Every change to the host is in [host-changes.txt][hc], with the boot_id of each boot." WITH "[host-changes.txt][hc] lists every host change and all eleven boot IDs."
- REPLACE "The qubes had XCR0 `0x2e7`, which includes PKRU state, and that doesn't hide the signal." WITH "The signal persisted with XCR0 `0x2e7`, which includes PKRU state."
- REPLACE "The cause isn't visible here. The last kernel lines before the second reset show pciback handing the controller over, and the serial console of this server can't be read from the lab." WITH "The cause is unknown. The last kernel lines show pciback handing over the controller before the second reset. The lab couldn't access the serial console."
- REPLACE "The results table of the lazy FPU record listed the excluded HVM run without saying so. It now marks it." WITH "The lazy FPU results table now marks the previously unlabelled HVM run as excluded."
- REPLACE "The decoding command of the same record passed file names ending in `.meta`, which the script adds itself. It now passes the names without it." WITH "The decoding command now omits the `.meta` suffix that the script adds."
- REPLACE "The two caveats are in the [cost record][cost]. Its statistics script approximates the t quantile, and with exact quantiles no result changes." WITH "The [cost record][cost] notes two caveats. Its script approximates the t quantile, but exact quantiles give the same conclusions."
- REPLACE "The runs compare boots of the same Qubes OS 4.3.2 host with Xen 4.19.6-9, with and without the option, and the numbers are given without a conclusion beyond them." WITH "The runs compare boots of the same Qubes OS 4.3.2 host with Xen 4.19.6-9, with and without the option."
- REPLACE "In two loads the interval between boots excludes zero: the ping-pong between two qubes on one CPU, under both governors, and two AVX-512 loops sharing one CPU, under both governors. In both, the eager boots were the faster ones. For every other load the interval includes zero." WITH "Under both governors, only two loads were faster with eager switching with intervals excluding zero: qube-to-qube ping-pong on one CPU and two AVX-512 loops sharing one CPU."
- REPLACE "The interval treats each boot as one measurement: a Welch interval over the three lazy and the two eager boot means." WITH "The Welch interval uses the means of three lazy and two eager boots."
- REPLACE "An independent check of this folder on 18 December 2026 found two things that matter when reading the intervals." WITH "The independent check on 18 December 2026 found two caveats."
- REPLACE "Recomputed with exact quantiles, none of the 37 metrics in [cost.json](cost.json) changes whether its interval between boots includes zero." WITH "Exact quantiles gave the same verdict on whether each of the 37 intervals in [cost.json](cost.json) includes zero."
- REPLACE "This happened on every boot, lazy and eager alike, so it favours neither setting. It is why the pooled interval of that load is so much wider than the one between boots." WITH "This happened on every lazy and eager boot, favouring neither setting. It explains why the pooled interval is much wider than the interval between boots."
- REPLACE "Three boots with the default and two with the option gave the same picture." WITH "The result held across three default and two eager boots."
- REPLACE "This run used real AMD hardware, real PVH and HVM qubes, and the probes of both earlier records." WITH "This run used PVH and HVM qubes on AMD hardware and both earlier records' probes."
- REPLACE "The probes read only the bits that say whether AVX state is in use, never register contents." WITH "The probes read only whether AVX state is in use, never register contents."
- REPLACE "An independent check of this folder on 18 December 2026 added up the reads of every run from the raw receiver logs." WITH "The independent check on 18 December 2026 totalled all reads from the raw receiver logs."
- REPLACE "It found two errors in the first write-up, both fixed on this page." WITH "It also found two errors, now fixed."
- REPLACE "On a bare-metal AMD Ryzen 7 9700X server with Qubes OS 4.3.2, the host reset itself twice while an HVM USB qube was being started with the CPU's USB 3.1 controller." WITH "A bare-metal AMD Ryzen 7 9700X server running Qubes OS 4.3.2 reset twice when starting an HVM USB qube with the CPU's USB 3.1 controller."
- REPLACE "Under the Qubes OS threat model this isn't a security issue: a host reset on its own is a denial of service, which Qubes OS doesn't treat as a security issue." WITH "A host reset alone is a denial of service, which the Qubes OS threat model excludes from security issues."
- REPLACE "So the cause isn't visible from here. The serial console of this server can't be read from the lab." WITH "The cause remains unknown. The lab couldn't access the serial console."
- REPLACE "The board's BMC can present a virtual keyboard, mouse and disk over USB, which would have been a test device for `qvm-usb`." WITH "The BMC can provide a virtual USB keyboard, mouse and disk for testing `qvm-usb`."
- REPLACE "An independent check of this folder on 18 December 2026 agreed that the resets are a reliability bug, not a security issue. It corrected two points of the first write-up, both fixed on this page." WITH "The independent check on 18 December 2026 confirmed the reliability classification and corrected two points."
- REPLACE "The first write-up said those records were removed." WITH "The draft said they were removed."
- REPLACE "The test is the emulator record's XTF test, unchanged." WITH "The same XTF test ran in the emulator."
- REPLACE "This is a verification record, not a new vulnerability." WITH "This verifies a known vulnerability."
- REPLACE "The logs are the raw output with two changes: the lab host names are replaced by neutral names, and the run markers are renamed. Nothing else in the output changed." WITH "The raw logs differ only in the neutral host names and renamed run markers."
- REPLACE "Both Xen MSI-X bugs that went to the Xen Project on 17 December also show on bare metal." WITH "Both MSI-X bugs reported to Xen on 17 December reproduced on bare metal."
- REPLACE "The crash message of the hypervisor isn't in these logs, because the serial console of this server can't be read from the lab." WITH "The logs lack the hypervisor crash message because the lab couldn't access the serial console."
- REPLACE "The last two lines on disk of the first reproducer run, after which the host came back with a new boot_id:" WITH "The first run's last two saved lines before the host returned with a new boot_id:"
- REPLACE "every change made to the host for this work, with the boot_id of each boot." WITH "every host change and its boot_id."

### Reader

1. This documents a Qubes OS 4.3.2 audit on a physical AMD Zen 5 machine. It confirms several previously reported Xen problems, measures the cost of eager FPU switching, and records a USB controller handover that reset the host. It reports no new security issue.

2. With Xen's default settings on the tested AMD CPU, a qube can detect AVX activity in another qube that previously ran on the same core, but cannot read its register contents. Users assigning a USB controller previously used by dom0 to a USB qube may see their entire machine restart. The audit also reproduced two known MSI-X problems and confirmed that the shipped Xen package fixes the tested part of XSA-538.

3. It updates advisory 77 with AMD hardware results and adds an audit overview and six supporting records. It documents the results, limitations and evidence without changing Xen or Qubes OS defaults.

4. Earlier tests relied on emulation, nested virtualization or Intel hardware with different defaults. Testing on physical AMD hardware answers whether those results hold there and whether eager FPU switching carries a measurable performance cost.

5. Before merging, I'd check:

   - Why does the overview say Xen passed the XTF suite when 76 tests passed, 27 skipped, 28 couldn't run and one returned an error?
   - What scoring rule makes 17 or 20 correct bits out of 64 “near chance”? I'd expect 32 for independent random binary guesses.
   - Do the performance conclusions account for the small number of independent boots and the unusual fifth run? A confidence interval containing zero doesn't establish that there's no slowdown.
   - Does the MSI-X summary distinguish the observed bare-metal restarts from the specific crash diagnosed only in the earlier nested runs?
   - Do the linked records and logs support the numbers, and have the published logs been checked for identifying information?

6. I would have skimmed these sentences:

   - “A model from another family confirmed every result against the logs and Xen source and repeated some tests on the same host.”
   - “It also corrected four details of the first write-up and added two caveats to the cost record, all listed below.”
   - “The lazy FPU results table now marks the previously unlabelled HVM run as excluded.”
   - “The decoding command now omits the `.meta` suffix that the script adds.”
   - “The USB qube record said the audit records of the lab's SSH sessions were removed from its logs.”
   - “Two of its logs keep them, with addresses and key fingerprints replaced.”
   - “Each record lists what else it didn't cover on this host.”
   - “It also found two errors, now fixed.”
   - “The draft said they were removed.”
   - “The test qubes and lab paths had other names on the host.”
   - “The test domains and lab paths had other names on the host.”
   - “The test qube and lab paths had other names on the host.”

   I also skimmed the repeated model attribution and AI disclosure sentences after reading the first set.

7. There is no “Testing and verification” fold in the supplied text. I'd open the linked proof records and the existing decisive-line folds, particularly for the performance comparison and host resets. Those are the claims where the distinction between what was observed and what was inferred matters most.
