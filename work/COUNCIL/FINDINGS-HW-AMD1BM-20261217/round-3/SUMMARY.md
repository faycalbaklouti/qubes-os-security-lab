# Council FINDINGS-HW-AMD1BM-20261217, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 44 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-HW-AMD1BM-20261217/round-3/cut-docs-prose.patch` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Checks on a bare-metal AMD Ryzen 7 9700X found no new security issue." WITH "Checks on an AMD Ryzen 7 9700X found no new security issue."
- REPLACE "The one that crashes the host restarted it in both runs on this host, but its crash message wasn't captured." WITH "The crash bug restarted the host in both runs, but no crash message was captured."
- REPLACE "Starting a USB qube with a USB controller of the CPU reset the host when dom0's driver had used it earlier in the boot." WITH "Starting a USB qube with the CPU's USB controller reset the host when dom0's driver had used it earlier that boot."
- REPLACE "The checks spanned eleven boots. [host-changes.txt][hc] lists every host change." WITH "[host-changes.txt][hc] lists every change across eleven boots."
- REPLACE "For the other rows of the table in the [cost record][cost], the 95% interval between boots includes zero." WITH "For every other row in the [cost record][cost], the 95% interval between boots includes zero."
- REPLACE "With three stock and two eager boots these intervals are wide. They still allow a slowdown of up to 4.9% in the 99th percentile of the ping-pong on one CPU, and up to 2.7% for a qrexec call from dom0." WITH "With three stock and two eager boots, the intervals still allow slowdowns of up to 4.9% in the 99th percentile of the ping-pong on one CPU and 2.7% for a qrexec call from dom0."
- REPLACE "On this host, starting an HVM USB qube with the CPU's USB 3.1 controller reset the whole machine twice." WITH "Starting an HVM USB qube with the CPU's USB 3.1 controller reset the host twice."
- REPLACE "An independent check compared every result with the logs and the Xen source, and repeated some tests on the same host. It confirmed all of them and corrected these details of the first write-up:" WITH "The check compared every result with the logs and Xen source and repeated some tests on the same host. It confirmed all results and corrected these details:"
- REPLACE "Two logs of the USB qube record keep the audit records of the lab's SSH sessions, with addresses and key fingerprints replaced. The record had said they were removed." WITH "Two USB qube logs retain the lab's SSH audit records with addresses and key fingerprints replaced. The first write-up said they were removed."
- REPLACE "It also added two caveats to the [cost record][cost]. Its statistics script approximates the t quantile, but exact quantiles give the same conclusions." WITH "The [cost record][cost] has two caveats. Its statistics script approximates the t quantile, but exact quantiles give the same conclusions."
- REPLACE "A USB device behind a controller that is passed through to a USB qube, to test `qvm-usb`." WITH "A USB device behind a controller passed through to a USB qube, to test `qvm-usb`."
- REPLACE "Exact quantiles gave the same verdict on whether each of the 37 intervals between boots in [cost.json](cost.json) includes zero." WITH "Exact quantiles didn't change which of the 37 intervals between boots in [cost.json](cost.json) include zero."
- REPLACE "The independent check on 18 December 2026 totalled all reads from the raw receiver logs." WITH "The check on 18 December 2026 totalled all reads from the raw receiver logs."
- REPLACE "In the 34 lazy runs, the raw domains included," WITH "In 34 lazy runs, including raw domains,"
- REPLACE "The check on 18 December 2026 confirmed the reliability verdict and corrected two points." WITH "The 18 December 2026 check confirmed the reliability verdict with two corrections."

### Reader

1. This documents a hardware audit of Qubes OS 4.3.2 on an AMD Ryzen 7 9700X. It confirms several previously reported Xen issues on real AMD hardware, measures the cost of eager FPU switching and records a host reset when starting a USB qube. It reports no new security issue.

2. On the tested AMD system, a qube sharing a CPU with another qube can detect its AVX activity, but cannot read its register contents. Users whose USB controller was previously driven by dom0 may see the whole machine restart when their USB qube starts. The audit also reproduces two known Xen MSI-X problems affecting passed-through devices, one of which requires a forced detach that Qubes OS tools don't perform.

3. The change updates advisory 77, adds an audit overview and publishes six verification records with measurements, controls, logs and limitations. It doesn't change Xen or the Qubes OS defaults.

4. Earlier tests relied on Intel hardware, nested virtualization or emulated AMD hardware. Testing a real AMD CPU establishes whether the findings apply under Xen's default settings and gives maintainers measurements of the cost of changing those settings.

5. Before merging, I'd check the following:

   - Advisory 77 still says “Nothing was measured on AMD hardware.” The next paragraph contradicts it. Can the opening describe the current evidence directly?
   - Why does the findings table call the XTF result “clean” when one test returned an error? The explanation is there, but the verdict is stronger than the result.
   - Does the performance summary make clear that five boots on one processor cannot rule out modest slowdowns? The confidence intervals in the record do.
   - Does the USB summary distinguish the tested driver blacklist from a normal sys-usb installation? The latter wasn't tested.
   - Does the MSI-X summary distinguish the observed hardware restarts from the fault captured only in nested runs?

6. I would have skipped these sentences because they repeat results, describe earlier drafts or explain the organization of the records:

   - “The [review of 16 December][review] had listed the cost on AMD as unmeasured.”
   - “The check compared every result with the logs and Xen source and repeated some tests on the same host.”
   - “It confirmed all results and corrected these details:”
   - “The first write-up said they were removed.”
   - “The runs compare boots of the same Qubes OS 4.3.2 host with Xen 4.19.6-9, with and without the option, and the numbers are given without a conclusion beyond them.”
   - “In both, the eager boots were the faster ones.”
   - “For every other load the interval includes zero.”
   - “It also found two errors, both fixed.”
   - “[results.md](results.md) didn't mark the excluded HVM run.”
   - “The `decode.py` command above passed names ending in `.meta`, which the script adds itself.”
   - “The first write-up rested it on only dom0 being able to move a controller, which doesn't cover the untested second start listed above.”
   - “The test is the emulator record's XTF test, unchanged.”
   - “Nothing else in the output changed.”

7. There is no “Testing and verification” fold in the supplied text. I'd open the linked performance record and the collapsed USB and MSI-X evidence because the distinction between measured results and inferred causes matters to the conclusions.
