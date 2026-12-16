1. This documents network and USB checks on the Qubes OS 4.3 stubdomain kernel and evaluates Linux 6.6.164 as a replacement. The test build limits VLAN nesting but needs an additional kernel parameter for HVMs to start. The tests demonstrated no security impact.

2. On the shipped kernel, the stubdomain answers DHCP requests from the net qube even with nine or twelve nested priority VLAN tags. This affects HVMs that retain their emulated network card and Linux HVMs during early boot. No harm to users was demonstrated.

3. The test build replaces Linux 6.6.44 with 6.6.164 and adds `xen_privcmd.unrestricted` to the stubdomain kernel command line. It includes four upstream fixes examined in the report. The README documents the experiment; it doesn't say that the shipped package will change.

4. Linux 6.6.164 includes all four fixes while staying on the existing kernel series. The newer 6.18.62 kernel still lacks two of them. Without the additional parameter, QEMU failed to create its ioreq server in the nested test.

5. I'd ask whether the broader privcmd permissions are acceptable for stubdomains, whether USB detach also fails on the shipped package, and whether the missing bare-metal checks can be completed. I'd also want to understand the unexplained 41-minute DHCP delay before drawing conclusions about 6.18.62.

6. I would have skimmed these sentences:

   > The audit notes give the verdicts.

   > Host names of the lab are replaced too, and so are paths that contain them or the run name.

   > Apart from these replacements, the files are as recorded.

   > The exact time is unknown.

   > The other bare-metal results come from before the error.

   > Hashes identify upstream commits.

   > Models used: builds, fix table and call graph of the first pass by Claude Fable 5.2, its live tests and source reading by Gemini 4 Carbon and Gemini 4 Neon with a few turns by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, later source checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in the rendered README. The regression table and “Not tested” section are already visible. I'd read both before considering the kernel update.
