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
