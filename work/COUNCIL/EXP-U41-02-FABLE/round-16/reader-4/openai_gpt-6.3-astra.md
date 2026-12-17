1. The report describes two bugs in how the Linux igb driver handles MAC filters requested by virtual functions. It provides test results for a two-patch series that addresses filter ownership and cleanup on reset.

2. On hosts that pass an igb VF to an untrusted guest, the host can lose traffic addressed to its own network interface. A subsequent guest can also receive traffic intended for the previous guest. The report explains which VF configurations are affected.

3. The first patch removes the VF's filters on reset. The second prevents a filter request from taking over another function's existing entry. The report explicitly says the guest still receives copies of the PF's frames on the emulated device.

4. The two bugs have separate causes, and the results show that each patch addresses its respective failure. Why the authors chose this particular handling of duplicate addresses is not stated.

5. Does the remaining delivery of PF traffic to the guest match the intended isolation policy? Does real hardware behave like the emulator? I'd also want to understand why the five filter-removal checks still fail and whether that affects the scope of these fixes.

6. I skipped the temporary sending instructions and skimmed the recipient lists, model credits, setup commands and inline scripts. These sentences also felt unnecessary on first reading:

   > Models of other families reviewed the patches and the texts.

   > The scripts below are also on the series proof page.

   > security-bugs.rst asks for security@kernel.org in Cc on a first report, and this is the first from this address.

   > Each check belongs to one group.

   > Written with AI assistance.

7. Yes, but there is no collapsed “Testing and verification” section in this rendering. I'd read the before-and-after results, the remaining failures and the hardware limitations before deciding whether to merge. I'd leave the full scripts for a second pass.
