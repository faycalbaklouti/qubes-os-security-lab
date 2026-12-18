1. The README documents a live Qubes OS 4.3.2 test of two bugs that a compromised qube can trigger in dom0. It shows a userspace memory leak and a kernel use-after-free, but no evidence that combining them gives the guest code execution in dom0.

2. On affected versions, a compromised qube can read leftover bytes from dom0 userspace memory and trigger a kernel memory error that risks corruption or denial of service. The README says both bugs have shipped fixes.

3. The README documents the observed results, corrects earlier measurements, and explains the limits of the evidence. It describes existing fixes rather than introducing a new one.

4. Testing both bugs together addresses whether the information leak makes the kernel bug more useful to an attacker. The measurements explain why the experiment did not establish that connection.

5. I'd check the exact package and kernel versions used in the recorded runs against the listed fixes. I'd also ask which machine the reproduction commands run on: the instructions say the AWS host, but the script is staged in dom0.

6. I skimmed these sentences:

   - “H10-01 is a bounded kernel lifetime bug.”
   - “No code-execution chain was demonstrated.”
   - “The counts in `h10-decisive-key-lines.txt` are `TARGET_RELEASE`, `DOM0_LOCAL_PORTS_FROM_UNBIND`, `W2_POINTER_MATCHES`, `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS`, `RECLAIMS_OF_FREED_ADDRESS` and `POST_FREE_SAME_CPU_1K_ALLOCS`.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. The measurements are already visible. I'd open “Post-free allocations and unsuccessful approaches” if I needed to assess the limits of the conclusions.
