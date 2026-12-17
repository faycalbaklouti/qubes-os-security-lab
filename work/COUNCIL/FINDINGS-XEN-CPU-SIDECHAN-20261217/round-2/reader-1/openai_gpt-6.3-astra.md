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
