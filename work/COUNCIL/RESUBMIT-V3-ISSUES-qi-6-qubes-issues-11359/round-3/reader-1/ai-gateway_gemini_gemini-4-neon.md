1. This is a bug report for Qubes OS R4.3 (and `main`) about the `90qubes-pciback` dracut module ignoring earlier `rd.qubes.hide_pci=` arguments when the option appears more than once on the dom0 kernel command line. Because `qubes-pciback.sh` calls dracut's `getarg` instead of `getargs`, only the devices in the last occurrence get bound to `pciback`, while devices in earlier occurrences keep their normal dom0 drivers. The report gives a short reproducer, notes the comma-separated workaround, and links to a proposed fix in `QubesOS/qubes-core-admin-linux#251`.

2. Today, when the dom0 kernel command line lists PCI devices across more than one `rd.qubes.hide_pci=` option, dom0 binds only the devices from the last option to `pciback` and leaves devices from earlier options bound to their normal dom0 drivers (shown with `00:1f.2` keeping `ahci` while `00:1f.3` binds to `pciback`). This affects users who add multiple `rd.qubes.hide_pci=` entries in GRUB instead of one comma-separated list; the text does not state whether any Qubes tool or installer generates repeated options on its own.

3. This is an issue report rather than a PR, so it describes the change only briefly: it links `QubesOS/qubes-core-admin-linux#251`, says the PR reads every occurrence (after noting that `getargs` returns all of them), and reports that both devices showed `pciback` after rebooting with the fix. How the script parses or splits the values across multiple occurrences is not stated.

4. Not stated, beyond noting that `getarg` returns only the last occurrence while dracut's `getargs` returns all of them.

5. Before merging the linked PR (`QubesOS/qubes-core-admin-linux#251`), I would inspect the diff in `qubes-pciback.sh` to check how it handles whitespace-separated results from `getargs` combined with comma-separated device lists, mixed forms, duplicate addresses, empty values, and shell `IFS` or quoting edge cases. I would also check whether other Qubes scripts or tools read `rd.qubes.hide_pci` from `/proc/cmdline` assuming a single occurrence, whether other `rd.qubes.*` dracut options have the same `getarg` limitation, and whether standard single-option and unset-option boots were regression-tested since the disclosure says nothing was checked by hand.

6. The report is already concise, so only a few lines are easy to skim or skip:
- "In dom0, run `lspci -k`."
- "Pick two PCI devices whose `Kernel driver in use` is not `pciback` and that dom0 doesn't need to boot."
- "Call their addresses `<A>` and `<B>`."
- "Only `<B>` is bound to `pciback`."
- "Workaround: use one comma-separated list: `rd.qubes.hide_pci=<A>,<B>`."
- "Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-admin-linux__251/README.md"

7. There is no "Testing and verification" section in this text; the only collapsed block is `[collapsed: Stock reboot with both options]`. I would not open it either, because the root cause (`getarg` returning only the last occurrence at line 55 of `qubes-pciback.sh`) is already obvious from the linked code line and the visible `lspci -k` snippet, so a full stock-reboot log adds nothing before reading the PR diff.
