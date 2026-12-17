1. This is a two-patch series for the Linux igb driver that fixes how it handles MAC filters requested by SR-IOV virtual functions. One patch removes stale filters on reset, and the other preserves the ownership of existing receive address entries.

2. A guest with an eligible VF can prevent the host from receiving frames addressed to its own MAC. A subsequent guest assigned the same VF can receive traffic intended for the previous guest’s filters. The affected configurations use SR-IOV on 82576 or I350 adapters. Default Qubes OS installations aren't affected.

3. Patch 1 clears the VF’s filters on reset. Patch 2 prevents a VF from taking over an existing receive address entry. The series leaves the existing MAC permission policy and the separate filter-clear request bug unchanged.

4. The driver already permits certain VFs to request arbitrary MAC addresses. The fixes preserve that policy while correcting filter ownership and lifetime. Why the particular implementation was chosen is not stated.

5. I'd ask for results on physical 82576 or I350 hardware, particularly for delivery when multiple pools match the same address. I'd also want the functional tests repeated on the rebased tree, an explanation of why the remaining five failures are outside this series, and a human review and sign-off before merging.

6. I would have skimmed these sentences:

   > The finding and an earlier reproducer have been public since 15 Dec, in advisory 69-LOW-OPTIN and its proof folder.

   > For the test in one kernel: 2 vCPUs and 2 GiB.

   > For the guest test: 2 vCPUs, 6 GiB and an emulated VT-d.

   > Kernel samepage merging (KSM) was on at the KVM host.

   > The tests make no timing or memory claim.

   > Each results file identifies the kernel commit and names the run on its first line.

   > The test scripts are in `scripts/`.

   > Only a header comment in `igb_vf_filter_test.py` changed after testing.

   > `guest_init.py` runs in each guest.

   > Each script prints one CHECK line per expectation and exits with the number of failed checks.

   > `results/` contains their output without the commands.

   > Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5 and GPT 6.3 Astra, patches and test scripts by Claude Fable 5.2, test runs by Claude Fable 5.2 and Claude Opus 5.5, rebase and builds of 17 Dec by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, review of the patches and the text by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, with Claude Opus 5.5 and Claude Fable 5.2 in some rounds.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in this rendering. I would open one if available to check the before-and-after results, the remaining failures and the hardware limitations. The visible tables and traces already answer most of those questions.
