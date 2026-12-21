1. Xen 4.22 running with FRED can leak page-fault addresses from dom0 and other PV domains to an unprivileged PV guest. The report concerns Qubes R4.4 development, not R4.3. The leak was demonstrated in Bochs, not on physical hardware.

2. An attacker controlling a 64-bit PV guest kernel can learn kernel and user-space addresses from other PV domains that entered Xen from ring 3 on the same physical CPU. Memory contents aren't disclosed. Ordinary qubes aren't PV by default, but dom0 and stub domains are.

3. No patch is proposed for merging here. A test build reversed one assignment in Xen's FRED event handler and stopped the observed leak. Disabling FRED is the suggested workaround.

4. The assignment copies event data in the opposite direction from the four assignments immediately following it. Reversing it made the stock Xen test pass.

5. I'd ask whether the corrected R4.4 hypervisor passes the same cross-domain test, whether the result holds on real FRED hardware, and whether controlling a stub domain's device model is sufficient without guest kernel control. I'd also ask what the remaining 32 non-zero returns on R4.4 contained, if known.

6. I would have skimmed these sentences:

   > This breaks domain isolation.

   > The precondition is Xen 4.22 with FRED in use.

   > It runs Xen in Bochs (commit 1a795b1c94c3, `wildcat_lake` model) with `scripts/bochs-xdom-run.sh`, `scripts/bochs-batch-xdom.sh` and `verification/scripts/run_dom0v2_matrix.sh`.

   > The tests are XTF PV guests plus a small dom0 program: `pv-ldt-return`, `pv-ldt-return-2vcpu`, `pv-ldt-return-xdom`, `pv-fred-leak-probe` and `dom0-victim`.

   > The same line is in staging at 4d908c5ec8, stable-4.22 at 59e7e39179 and stable-4.21 at 5304bfb157.

   > Written with AI assistance: AI agents ran the emulator tests and checked these facts against the Xen sources, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.

7. There is no “Testing and verification” fold in the rendered issue. I'd open the linked proof page to check how the leaked addresses were attributed to dom0 and which tests covered the proposed correction rather than the workaround.
