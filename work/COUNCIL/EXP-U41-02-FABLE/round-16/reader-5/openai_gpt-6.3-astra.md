1. This is a two-patch fix for MAC filter handling in the Linux igb driver. It addresses two failures of isolation between the host and guests using SR-IOV, both demonstrated on an emulated 82576.

2. The host can stop receiving traffic addressed to its own MAC, and a guest assigned a previously used VF can receive traffic meant for the previous guest. This affects systems using igb SR-IOV under the conditions described. A default Qubes OS 4.3 installation is unaffected.

3. Patch 1 clears the VF's filters on reset. Patch 2 preserves ownership of existing receive address entries when a VF requests a filter. Neither patch changes which MAC addresses a VF is allowed to request.

4. The driver already permits certain VFs to request arbitrary addresses. The series fixes filter ownership and lifetime without changing that policy. Why the particular implementation was chosen is not stated.

5. I'd want to know whether the results hold on physical 82576 and I350 hardware, particularly when multiple entries match the same address. I'd also ask whether the mailed series was tested after the rebase and how the missing Signed-off-by will be resolved.

6. I would have skipped these sentences on a first pass:

   > They go to the Linux lists as `[RFC PATCH iwl-net 0/2] igb: fix MAC filters requested by a VF`.

   > The finding and an earlier reproducer have been public since 15 Dec, in [advisory 69-LOW-OPTIN](../../advisories/02-outside-threat-model-worth-fixing/69-LOW-OPTIN-linux-igb-vf-mac-filter-takeover-and-reset-leak.md) and [its proof folder](../linux__igb__vf-mac-filter-takeover-and-reset-leak/README.md).

   > Their rebased tree is `0a534dfe095d909bf8a0df2c1a1262d1a93bdb39`.

   > Both tests used 2 vCPUs.

   > Kernel samepage merging (KSM) was on at the KVM host.

   > The tests make no timing or memory claim.

   > Each results file names its kernel by the commit it was built from, and its first line names the run.

   > Only a header comment in `igb_vf_filter_test.py` changed after testing.

   > `guest_init.py` runs in each guest.

   > Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5 and GPT 6.3 Astra, patches and test scripts by Claude Fable 5.2, test runs by Claude Fable 5.2 and Claude Opus 5.5, rebase and builds of 17 Dec by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, review of the patches and the text by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, with Claude Opus 5.5 and Claude Fable 5.2 in some rounds.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in this rendering. The visible before-and-after results already answer most of my questions about the emulated setup. I'd open a separate section if it contained physical hardware results or results from the rebased series.
