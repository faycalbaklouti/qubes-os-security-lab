# Council FINDINGS-XEN-CPU-SIDECHAN-20261217, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 31 cuts applied, 0 not found | - | - | 78 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 53 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-XEN-CPU-SIDECHAN-20261217/round-2/cut-docs-prose.patch` (31 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The [first record][first] agrees, and so does its nested boot with an Intel Family 15 CPU model (KSM on at the outer host)." WITH "The [first record][first] agrees, including its nested Intel Family 15 boot (KSM on at the outer host)."
- REPLACE "The option was also checked by booting the Qubes R4.3 Xen 4.19.6-9 in a virtual machine with an AMD Zen 2 CPU identity: both `Support for` lines gained `EAGER_FPU` ([record][boots]). That wasn't real AMD hardware." WITH "On Qubes R4.3 Xen 4.19.6-9 under KVM with an AMD Zen 2 identity, both `Support for` lines gained `EAGER_FPU` ([record][boots]). This wasn't real AMD hardware."
- REPLACE "This was not tested on real hardware. It was checked by booting the Qubes R4.3 Xen 4.19.6-9 in a virtual machine with an AMD Zen 2 CPU identity:" WITH "On Qubes R4.3 Xen 4.19.6-9 under KVM with an AMD Zen 2 identity, not on real hardware,"
- REPLACE "This was not tested on real hardware. It was checked by booting the Qubes R4.3 Xen 4.19.6-9 in a virtual machine with the Intel CPU of its host, family 6 model 0xAD. The line changed" WITH "On Qubes R4.3 Xen 4.19.6-9 under KVM with the host's Intel CPU (family 6 model 0xAD), not on bare metal, the line changed"
- REPLACE "It is hardening that Linux adopted in 2016 on every x86 CPU, AMD included, and that Xen 4.22 made the only mode." WITH "Linux adopted it in 2016 on all x86 CPUs, including AMD. Xen 4.22 made it mandatory."
- REPLACE "Xen 4.19.6, as Qubes OS 4.3.2 ships it, leaves some speculation mitigations off or turns them on only on some CPUs." WITH "Qubes OS 4.3.2 ships Xen 4.19.6 with some speculation mitigations off or enabled only on certain CPUs."
- REPLACE "Most rows concern state that survives a switch or is shared across cores. Neither is protected by `smt=off`." WITH "Most rows concern state that survives a switch or is shared across cores, neither of which `smt=off` protects."
- REPLACE "Qubes OS also builds Xen with `ept=exec-sp`, which turns off one mitigation that isn't about side channels. It is the protection against [XSA-304][xsa304], a machine-check hang that a qube's kernel can trigger on affected Intel CPUs." WITH "Qubes OS builds Xen with `ept=exec-sp`, disabling protection against [XSA-304][xsa304]: a machine-check hang, not a side channel, that a qube's kernel can trigger on affected Intel CPUs."
- REPLACE "The Qubes commit that did it, 81eb611, says" WITH "Qubes commit 81eb611 says"
- REPLACE "The issue measured no cost on the Xeon. No AMD number exists." WITH "The issue found no measurable cost on the Xeon. AMD remains unmeasured."
- REPLACE "PVH domains on the Intel identity gave the same picture: no such read with eager switching, 39.5% with lazy switching." WITH "With the Intel identity, PVH reads showed AVX activity 0% of the time with eager switching and 39.5% with lazy switching."
- REPLACE "The AMD identity was spoofed on Intel silicon. So the table shows what Xen chooses for an AMD CPU and what that choice does, not AMD's own register behaviour." WITH "The spoofed AMD identity on Intel silicon shows Xen's choice and its effect, not AMD's register behaviour."
- REPLACE "The tables below give the verdicts on a second, wider analysis of the same defaults. Where the two differ, the verdict replaces the analysis." WITH "These verdicts supersede conflicting claims in the second, wider analysis of the same defaults."
- REPLACE "confirmed by a recount of the published bare-metal results ([recount][recount])" WITH "confirmed by [recounting the published bare-metal results][recount]"
- DELETE "(found during the verification) "
- REPLACE "The boot options for the context-switch flush, the long branch-history sequence and eager FPU switching turn on the settings our workarounds describe, as Xen reports them at boot ([boots][spec])." WITH "Xen's [boot reports][spec] confirm the workaround settings for the context-switch flush, long branch-history sequence and eager FPU switching."
- REPLACE "Xen 4.19.6 doesn't know Intel LAM, AMD UAI or LASS: none is in its CPU feature list ([source][src07])." WITH "Xen 4.19.6's [CPU feature list][src07] omits Intel LAM, AMD UAI and LASS."
- REPLACE "The remaining background topics in row 13 made no claims and received no further checks." WITH "The other topics in row 13 received no further checks."
- REPLACE "Whether the flushes the boot tests turned on happen at run time, and what they cost. The boot tests read only Xen's report of its settings." WITH "Whether the flushes happen at run time and what they cost. The boot tests checked only Xen's reported settings."
- REPLACE "On 17 December the lazy FPU test ran again on the current R4.3 build, Xen 4.19.6-9, in a nested Qubes OS 4.3.2 dom0 with an AMD Zen 2 CPU identity." WITH "On 17 December the lazy FPU test ran again on the current R4.3 build in a nested Qubes OS 4.3.2 dom0 with an AMD Zen 2 identity."
- REPLACE "The [record](xen-4.19.6-9-nested/README.md) has the runs, the setup and what it doesn't show." WITH "See the [runs, setup and limits](xen-4.19.6-9-nested/README.md)."
- REPLACE "With the CPU identity of an AMD Zen 2, the current R4.3 Xen, 4.19.6-9, switches FPU state lazily by default." WITH "With an AMD Zen 2 identity, R4.3 Xen 4.19.6-9 switches FPU state lazily by default."
- REPLACE "Grouped into 1-second slots, the windows with the signal follow the sender's on and off pattern in 19 of 19 slots in all three runs that show it ([scores](rx-pattern-scores.txt))." WITH "In all three runs with a signal, it matched the sender's pattern in 19 of 19 one-second slots ([scores](rx-pattern-scores.txt))."
- REPLACE "[score_windows.py](score_windows.py) recomputes these scores from the consoles and gives the same six lines." WITH "[score_windows.py](score_windows.py) reproduces all six lines from the console logs."
- REPLACE "The decisive lines of the AMD runs, from their `meta.txt`:" WITH "From the AMD runs' `meta.txt`:"
- REPLACE "KSM, which merges identical memory pages, was off (`ksm_run=0`), and QEMU ran with `mem-merge=off`" WITH "KSM was off (`ksm_run=0`), and QEMU ran with `mem-merge=off`"
- REPLACE "The first Intel stock attempt is kept as [intel-stock-INVALID-harness-arg-bug](out/intel-stock-INVALID-harness-arg-bug/) and not counted:" WITH "The [first Intel stock attempt](out/intel-stock-INVALID-harness-arg-bug/) was excluded:"
- REPLACE "Three boot options in our workarounds do what the pages say, on the Xen of Qubes OS R4.3, version 4.19.6-9." WITH "Xen reported the expected settings for all three workarounds."
- REPLACE "For example, the stock Zen 2 boot and the boot with `spec-ctrl=ibpb=1` printed:" WITH "Zen 2 identity, stock and with `spec-ctrl=ibpb=1`:"
- REPLACE "The family 18 boot is an artifact of the spoofed identity: Xen 4.19.6-9 took a page fault at address 0 in `mcheck_init`, called from `init_intel`, and panicked. It says nothing about a real CPU of that family." WITH "The spoofed family 18 identity caused Xen 4.19.6-9 to panic on a page fault at address 0 in `mcheck_init`, called from `init_intel`. This says nothing about real family 18 CPUs."
- REPLACE "All of them applied with `--fuzz=0`." WITH "All 84 applied with `--fuzz=0`."

### Reader

1. This reviews which Xen CPU protections Qubes OS 4.3 should enable by default. It recommends eager FPU switching because the tests showed that one qube can detect another qube’s AVX activity, even though no register contents were read.

2. On systems where Xen switches FPU state lazily, a qube can tell whether the previous qube on the same core used AVX. The tests demonstrated this on Intel hardware, including a VM presenting an AMD CPU identity. The effect on real AMD hardware running Xen remains unverified.

3. The change updates the advisory and workaround guide, checks earlier claims against Xen’s source and boot output, and adds test records for Xen 4.19.6-9. It recommends changing one default in R4.3. It does not change Xen itself.

4. Eager switching eliminated the measured signal and had no measurable cost on the tested Xeon. Xen 4.22 already requires it. The other proposed changes lack evidence that they would prevent an attack on a comparable Qubes installation.

5. I’d ask three things before merging:
   - What supports the claim that Qubes blocks *every* cross-domain CPU attack covered by a Xen advisory? The verification section describes a narrower set of checks.
   - Can readers tell immediately that the AMD result came from Intel hardware presenting an AMD identity? The separate Zen 4 test checked only one process’s own registers.
   - Does the evidence establish that the predictor flushes happen at runtime, or just that Xen reports the requested settings? The workaround guide sounds more certain than the proof page.

6. I skimmed or would have skipped these sentences:

   > And two to four new hardware bugs arrive each year.

   > These verdicts supersede conflicting claims in the second, wider analysis of the same defaults.

   > The issue itself asks for an evaluation of four defaults and carries `[feat:mid]`.

   > The other topics in row 13 received no further checks.

   > The ISO has no `openssh-server`, so the lab reached dom0 through a small root command runner on a virtio-serial port ([lab-agent.py](lab/lab-agent.py)).

   > The runner was installed offline, with the Qubes first-run screen masked ([offline-fix3.sh](lab/offline-fix3.sh)).

   > This only applies to the throwaway lab.

7. Yes, although I didn't see a collapsed section titled “Testing and verification” in the supplied text. I'd open the linked verification records to check the distinction between the simulated AMD identity and real AMD hardware, and between reported boot settings and measured behavior.
