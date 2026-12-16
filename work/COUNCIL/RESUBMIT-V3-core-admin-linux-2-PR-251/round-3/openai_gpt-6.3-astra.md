BLOCKING: none

NON-BLOCKING:
- Smallest fix | Collect every `rd.qubes.hide_pci` value in the existing comma-separated format, skipping bare options. The diff does only that, with one documented compatibility exception.
- State ownership | The top-level hook in `dracut/modules.d/90qubes-pciback/qubes-pciback.sh:57` collects and filters values once. Line 58 converts newlines to commas. Lines 59–67 retain the existing validation and assembly of `HIDE_PCI`. No duplicate computation or scheduling.
- Existing helpers | Searched both checkouts for `getarg`, `hide_pci`, `manual_pcidevs`, `HIDE_PCI`, `resolve_dev` and `pciback`. Dracut supplies `getargs`; `module-setup.sh:13` already installs `grep`. No repository helper, constant or test fixture duplicates this work.
- Removals | None. Dropping the filter would reject bare options. Dropping the newline conversion would trigger the existing warning for valid repeated options. No branches or tests were added. The harness checks resulting lists and diagnostics; its helper probes explain the filter.
- Behaviour beyond the bug | Earlier malformed values now reach validation. The literal `rd.qubes.hide_pci=rd.qubes.hide_pci` changes from `WARN DIE` to an empty list because `getargs` returns the same string for both forms (`harness.log:19,23–24,43`). The commit documents this exception. Defaults, existing validation operators and tests are unchanged.
- Evidence | The supplied hook hash matches the tested image. The harness demonstrates parsing and diagnostics, not live PCI binding. The reviewed tree is `5ba87bf29a6b247b952da9ad8ce27f3449c25af9`.

CHOICE: n/a
VERDICT: ship
