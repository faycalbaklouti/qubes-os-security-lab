1. `qvm-device ls -s` ignores the qube names supplied on the command line and lists unrelated assignments. The fix limits the output to devices the selected qubes provide or have assigned to them.

2. Users trying to inspect a particular qube’s PCI, USB or block device assignments see assignments for every qube instead.

3. It filters devices by the selected qubes while retaining all assignees on each matching row. Queries without `-s` or without qube names keep their existing behavior.

4. Filtering only by assignee would miss devices a selected qube provides to other qubes. Reusing `_load_devices()` handles both roles without extra Admin API calls when the cache is enabled.

5. I’d check a backend other than dom0, multiple selected qubes, a device assigned to several qubes, and a qube with no matching devices. I’d also check the Admin API call count.

6. I would have skimmed these two sentences:
   > The filter reuses _load_devices() for the selected qubes.

   > Written with AI assistance: a user reported the problem, and AI models wrote the fix, the test and this description and ran the tests in a Qubes OS 4.3.2 lab and in the CI container, with no step checked by hand.

7. Yes. The before-and-after example names one PCI query. I’d open the testing section to see whether the tests also cover the provider case, shared assignments and the other device classes.
