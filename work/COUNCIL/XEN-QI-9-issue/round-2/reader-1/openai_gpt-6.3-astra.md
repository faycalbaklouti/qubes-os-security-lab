1. A guest kernel can set a timer so far ahead that Xen converts it to a deadline in the past. Other vCPUs on the same physical CPU can then stop running. The report demonstrates this under KVM, not on Qubes OS or physical hardware.

2. Users on hosts with TSC-deadline timers enabled could see other qubes stall or dom0 become unresponsive if a compromised qube shares a physical CPU with them.

3. No patch is proposed here. The tested change saturates the conversion instead of letting it wrap, allowing the other guest to finish.

4. Saturation prevents a future deadline from wrapping into the past. Why this approach was chosen over other ways to bound the deadline is not stated.

5. Has this been reproduced on a stock Qubes host with a PVH qube and a hardware TSC-deadline timer? What action is requested from Qubes maintainers while Xen considers the report? I'd also clarify why the summary says no security impact was demonstrated when Xen classifies this kind of denial of service as a security issue.

6. I would have skimmed these sentences:
   - “XTF tests: `xkp-sshot-far`, `expu19v-timer-check-main` and `expu19v-timer-reach-main`.”
   - “Conversion unit test: `verify_exp_u19_ver_unit`.”
   - “See `xen/arch/x86/time.c:1179-1199` on staging.”
   - “Qubes release4.3 patches 0304, 0305 and 0603 touch `xen/arch/x86/time.c` but change neither the conversion nor timer programming.”
   - “Written with AI assistance: AI agents found and tested the bug and checked these facts, Claude Opus 5.5 wrote the text and GPT 6.3 Astra reviewed it.”

7. There is no “Testing and verification” section to open. I'd follow the proof links to understand how much of the observed CPU starvation depends on KVM's timer emulation.
