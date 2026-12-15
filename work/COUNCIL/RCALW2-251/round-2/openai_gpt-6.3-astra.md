BLOCKING: none

NON-BLOCKING:
- The smallest fix is to collect all valued occurrences of `rd.qubes.hide_pci` and pass them through the existing comma-list parser. | The diff does only that for valid input.
- The top-level command-line hook owns `manual_pcidevs`. `dracut/modules.d/90qubes-pciback/qubes-pciback.sh:57` collects and filters values; line 58 joins them. | Keep both operations. Lines 59–62 already validate and split the list. No duplicate computation or scheduling.
- I searched the repository for `getargs`, `hide_pci`, `manual_pcidevs` and `pciback`. | Reuse the existing parser and dracut helper. `module-setup.sh:13` already installs `grep`. No applicable test fixture exists.
- No hunk, branch or test should be deleted. | Removing the filter would reject a bare option. Removing the newline substitution would trigger the existing warning for valid repeated options. No guard-only tests were added.
- `qubes-pciback.sh:57` also discards the invalid literal value `rd.qubes.hide_pci=rd.qubes.hide_pci`. The harness confirms that stock warns and stops, whereas the patch ignores it. Dracut 103 prints identical output for that value and a bare option. ([raw.githubusercontent.com](https://raw.githubusercontent.com/dracut-ng/dracut-ng/103/src/util/util.c)) | Retain the documented limitation. A trailing bare option now preserves earlier devices. Defaults, validation operators, USB options and existing tests are unchanged.
- Reviewed tree `5ba87bf29a6b247b952da9ad8ce27f3449c25af9`, commit `32b4331d`. | The committed diff matches the artifact. The saved three-arm harness confirms the repeated-option fix and its reversal.

CHOICE: n/a
VERDICT: ship
