1. The README compares the shipped Qubes OS 4.3 stubdomain kernel with two newer kernels built into the same package. It shows that Linux 6.6.164 limits how many priority VLAN tags the network stack processes and documents what else worked when running that kernel. The tests demonstrated no security impact.

2. On Qubes OS 4.3, a net qube can send DHCP requests with 9 or 12 priority VLAN tags and receive replies from an HVM's stubdomain while its emulated network card is connected. The shipped kernel also lacks several upstream fixes. No resulting harm to users was demonstrated.

3. The test build replaces Linux 6.6.44 with 6.6.164 and adds `xen_privcmd.unrestricted` to the stubdomain kernel command line. It stops answering the requests with 9 and 12 tags. The README documents the experiment; it doesn't say that the shipped package will change.

4. Linux 6.6.164 includes all four upstream fixes listed in the table. The newer 6.18.62 kernel lacks both network limits. Without the additional command-line parameter, QEMU failed to create its ioreq server and the tested HVM didn't start.

5. I'd ask whether lifting the privcmd restriction is acceptable for the stubdomain and whether the HVM startup failure has been conclusively attributed to that restriction. I'd also want the bare-metal regression run completed, the nested USB detach result resolved, and the full 6.6.164 kernel configuration published alongside the standard one.

6. I would have skimmed these sentences:

   > The [audit notes](../../docs/audits/exp-u31-2026-12-14.md) give the verdicts.

   > These are single-run times, not performance measurements.

   > Each run used unique names.

   > Host names of the lab are replaced too, and so are paths that contain them or the run name.

   > For example, line 123 of [`nested-topology-6.6.164-pv.log`](live/nested-topology-6.6.164-pv.log) gives the template of the PV HVM.

   > Line 80 of [`nested-topology-6.6.164-no-param-emu.log`](live/nested-topology-6.6.164-no-param-emu.log) shows the rtl8139.

   > The tone lasts 2.5 seconds, set at lines 8-11 of [`gen_tone.py`](scripts/gen_tone.py).

   > The boot ID and packages of that host are the last lines of [`verifier-kernel-tag-checks.log`](source/verifier-kernel-tag-checks.log).

   > The `no-param` logs are of the build without the privcmd parameter.

   > Models used: builds, fix table and call graph of the first pass by Claude Fable 5.2, its live tests and source reading by Gemini 4 Carbon and Gemini 4 Neon with a few turns by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, later source checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

7. There is no collapsed “Testing and verification” section in the rendered README. The evidence is already visible. I would go straight to the regression table and the “Not tested” section to decide whether the build is ready for consideration.
