# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11359, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: ai-gateway/gemini/gemini-4-neon | 2 cuts applied, 0 not found | - | - | 275 s |
| reader body.md: ai-gateway/gemini/gemini-4-neon | ok | 1 | not stated: 3 | 74 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11359/round-3/cut-body.md` (2 cuts applied, 0 not found in the text).

### Cuts

- DELETE " instead of `pciback`"
- DELETE " (not the disk controller or the graphics card)"

### Reader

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
