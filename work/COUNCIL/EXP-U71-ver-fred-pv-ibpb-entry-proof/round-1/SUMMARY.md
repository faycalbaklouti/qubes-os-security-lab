# Council EXP-U71-ver-fred-pv-ibpb-entry-proof, round 1 (issue, faycalbaklouti/qubes-os-security-lab), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 182 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 92 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## README.md

Cut text: `/srv/lanes/council/EXP-U71-ver-fred-pv-ibpb-entry-proof/round-1/cut-README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- DELETE "PV guests get no IBPB at all on a Xen host that uses FRED event delivery and boots with IBPB on entry enabled."
- REPLACE "The precondition is FRED in use, which is the default on AMD CPUs that have it." WITH "FRED must be in use, as it is by default on AMD CPUs that support it."
- DELETE "The skip is broader than IBPB."
- REPLACE "The emulator is Bochs `7b1baa792be0` with its `wildcat_lake` model, an Intel CPU with FRED, and one CPU." WITH "Bochs `7b1baa792be0` emulated one Intel CPU with FRED (`wildcat_lake`)."
- REPLACE "The plain `spec-ctrl=ibpb-entry` covers dom0 too, which is why the test domain gets IBPBs under IDT." WITH "Plain `spec-ctrl=ibpb-entry` covers dom0, so the test domain gets IBPBs under IDT."
- REPLACE "The disassembly of the staging build is in `logs/objdump-fred-paths.txt`." WITH "See `logs/objdump-fred-paths.txt` for the staging disassembly."
- REPLACE "Nothing in `spec_ctrl.c` or `spec_ctrl_asm.h` checks for FRED." WITH "Neither `spec_ctrl.c` nor `spec_ctrl_asm.h` checks for FRED."
- REPLACE "An earlier version of this page, in tracker commit `676ae588e037`, said the default options lose nothing on AMD." WITH "Tracker commit `676ae588e037` said the default options lose nothing on AMD."
- REPLACE "Booting with `fred=0` avoids the problem, as the IDT column of the table shows." WITH "Booting with `fred=0` avoids the problem (see the IDT column)."
- REPLACE "Real FRED hardware, neither AMD nor Intel, and what real Zen 6 CPUs report." WITH "Real AMD or Intel FRED hardware and Zen 6 CPUID values."
- DELETE "That case wasn't tested either."
- DELETE "FRED on Intel is tech preview."
- REPLACE "KSM was on on that host." WITH "KSM was enabled."

### Reader

1. Xen can report that it protects against branch target injection while skipping the configured protection for PV guests under FRED. The report shows the missing barriers in an emulator and explains which Xen configurations may be affected. It doesn't demonstrate a cross-domain leak.

2. An unprivileged PV guest, including a compromised stub domain, could attempt to influence execution in the next domain on the same CPU, including dom0. The report identifies an explicit configuration that loses both barriers. Whether a default Qubes OS R4.4 installation is affected remains unverified. R4.3 is unaffected.

3. It documents the finding, corrects an earlier claim about AMD defaults, and provides reproduction instructions, a host configuration check and two workarounds. It doesn't change Xen.

4. Counting MSR writes lets the author compare what Xen actually does under IDT and FRED despite identical mitigation messages in the boot log. The source and disassembly explain the difference.

5. I'd ask whether the title should distinguish the measured absence of entry barriers from the inferred absence of context-switch barriers. I'd also ask whether the affected versions table distinguishes releases tested in the emulator from those assessed by reading the code. The last bullet under “Not tested” reads like a separate finding and needs clarification.

6. I would have skimmed these sentences:

   - “The Xen documentation calls FRED fully supported there.”
   - “I haven't shown a leak.”
   - “I haven't tested AMD.”
   - “The entry path came with `0e9cc04453fc` ("x86/traps: Introduce FRED entrypoints").”
   - “The exit path came with `87cfcbe9f0b5` ("x86/pv: Guest exception handling in FRED mode").”
   - “The scripts also build and run the images of a separate SYSENTER check, including its test-only arm.”
   - “Models used: the finding by Gemini 4 Neon, the verification, tests, scripts and this page by Claude Opus 5.5, and the review of the report and of this page by GPT 6.3 Astra.”

7. Yes, if there were one. The distinction between measured behavior and conclusions drawn from the code matters to the security claim. Here the evidence is already visible under “What was shown” and “Not tested.”
