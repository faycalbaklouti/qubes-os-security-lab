# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11359, round 4 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: ai-gateway/gemini/gemini-4-neon | 1 cuts applied, 0 not found | - | - | 324 s |
| reader body.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 84 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 29 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11359/round-4/cut-body.md` (1 cuts applied, 0 not found in the text).

### Cuts

- DELETE "`getargs` returns all of them:"

### Reader

1. This is a bug report against Qubes OS R4.3 (and `main`) about how the `90qubes-pciback` dracut module parses `rd.qubes.hide_pci=` from the dom0 kernel command line. Because `qubes-pciback.sh` calls dracut's `getarg`, passing multiple `rd.qubes.hide_pci=` options causes dom0 to hide only the devices in the last one and leave earlier devices bound to their normal dom0 drivers. The report notes a single comma-separated option as a workaround and points to `QubesOS/qubes-core-admin-linux#251` as the fix.

2. Today, when the dom0 kernel command line contains more than one `rd.qubes.hide_pci=` option, only the devices in the last option are bound to `pciback`, while devices listed in earlier occurrences remain bound to their normal dom0 kernel drivers (for example `ahci`). This affects users on Qubes OS R4.3 (`qubes-core-dom0-linux` 4.3.26) and `main` who have multiple `rd.qubes.hide_pci=` options on the dom0 kernel command line. Which real-world setups or tools produce repeated `rd.qubes.hide_pci=` options (as opposed to manual GRUB edits), and whether this causes a concrete security impact beyond leaving devices on dom0 drivers, are not stated.

3. Almost not stated: this is an issue body rather than a PR description, and all it says about the fix is that `QubesOS/qubes-core-admin-linux#251` reads every occurrence and caused both test devices to bind to `pciback` after reboot. How it parses, combines, or validates multiple occurrences is not stated.

4. Not stated.

5. Before merging `QubesOS/qubes-core-admin-linux#251`, I would inspect the PR itself and check:
- Whether accumulating multiple `rd.qubes.hide_pci=` options is actually the desired contract, since `getarg` provides last-option-wins override behavior at the GRUB prompt (for instance appending a replacement or empty `rd.qubes.hide_pci=` at boot to recover from a broken config) and a single comma-separated value is already the documented form.
- Whether any Qubes tooling, installer, Salt formula, or documentation actually generates duplicate `rd.qubes.hide_pci=` options, or if this only happens when a user edits GRUB by hand.
- How `#251` handles mixed comma-separated lists and repeated flags, duplicate PCI addresses, empty parameter values, whitespace and `IFS` splitting, and full domain-prefixed versus short PCI addresses.
- Whether other `rd.qubes.*` options in `90qubes-pciback` or sibling dracut modules use `getarg` the same way and should remain consistent.
- Whether the existing single comma-separated `rd.qubes.hide_pci=` syntax was regression-tested in a real initramfs boot alongside repeated options, especially since the disclosure says nothing was checked by hand.

6. I skimmed or would have skipped these sentences:
- "In dom0, run `lspci -k`."
- "Pick two PCI devices whose `Kernel driver in use` is not `pciback` and that dom0 doesn't need to boot."
- "Call their addresses `<A>` and `<B>`."
- "Add `rd.qubes.hide_pci=<A> rd.qubes.hide_pci=<B>` to the dom0 kernel command line in GRUB, then reboot."
- "In dom0, run:" (and the two `lspci -k -s` commands beneath it)
- "Workaround: use one comma-separated list: `rd.qubes.hide_pci=<A>,<B>`."
- "Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-admin-linux__251/README.md"

7. There is no "Testing and verification" section in this text. The only collapsed section is "Stock reboot with both options", and I would not open it: dracut's `getarg` returning only the last occurrence of a repeated option is already obvious from the linked line in `qubes-pciback.sh`, and the visible `Actual behavior` snippet already shows the symptom, so I would go straight to reviewing `QubesOS/qubes-core-admin-linux#251` instead.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11359/round-4/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about how dom0 handles repeated `rd.qubes.hide_pci=` boot options. Only the last one takes effect.

2. Users who specify multiple `rd.qubes.hide_pci=` options find that dom0 doesn't hide the devices listed in earlier options.

3. Not stated.

4. Not stated.

5. Is repeating the option supported? I'd check that all listed devices are hidden when the option is repeated and that a single option still works as before.

6. None.

7. Yes. I'd want to see which devices dom0 actually hides after booting with multiple options. No testing section is visible in the supplied text.
