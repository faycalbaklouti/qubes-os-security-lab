# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11359, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 53 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 29 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11359/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If the dom0 kernel command line has `rd.qubes.hide_pci=` more than once, dom0 hides only the devices of the last option. The devices of the earlier options keep their normal dom0 drivers instead of `pciback`." WITH "If `rd.qubes.hide_pci=` appears more than once on the dom0 kernel command line, devices in earlier options keep their normal dom0 drivers instead of `pciback`."
- DELETE "You can hit this by splitting the list over two options, for example by adding a second option in GRUB later."
- DELETE "A single option with a comma-separated list works."
- REPLACE "Both show `Kernel driver in use: pciback`, as they do with one option `rd.qubes.hide_pci=<A>,<B>`." WITH "Both show `Kernel driver in use: pciback`."
- REPLACE "Only `<B>`, from the last option, is bound to `pciback`." WITH "Only `<B>` is bound to `pciback`."
- REPLACE "This is from a Qubes OS 4.3.2 dom0 in a VM, booted with" WITH "On Qubes OS 4.3.2 in a VM, dom0 booted with"
- REPLACE "I think the cause is that the dracut module reads the option with `getarg`, which returns only the last occurrence." WITH "The likely cause is the dracut module's use of `getarg`, which returns only the last occurrence."
- REPLACE "**Workaround:** Put all addresses in one option, comma-separated: `rd.qubes.hide_pci=<A>,<B>`." WITH "**Workaround:** Use one comma-separated list: `rd.qubes.hide_pci=<A>,<B>`."
- REPLACE "With it, both devices showed `Kernel driver in use: pciback` after the same reboot." WITH "After the same reboot with the fix, both devices showed `pciback`."
- REPLACE "Stock reboot with both options (decisive lines)" WITH "Stock reboot with both options"

### Reader

1. Qubes OS 4.3 honors only the last `rd.qubes.hide_pci=` option on the dom0 kernel command line. The linked fix makes repeated options work like a single comma-separated list.

2. Users who specify PCI devices in separate options leave the earlier devices bound to their normal dom0 drivers, even though they asked to hide them.

3. QubesOS/qubes-core-admin-linux#251 reads every occurrence of the option. Both devices bound to `pciback` after rebooting with the fix.

4. The suspected cause is that dracut’s `getarg` returns only the last occurrence, while `getargs` returns them all.

5. I’d check whether repeated options are intended to accumulate, whether existing comma-separated lists still work, and whether mixing the two forms works. I’d also ask why the reproduction advises against choosing a disk controller when the example shows `ahci`.

6. “The same code is on `main`.”

   “Written with AI assistance: AI models found the bug, tested it on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There’s no “Testing and verification” section in the rendered issue. I’d open the linked proof to check the post-fix output and regression tests. The visible trace already establishes the original failure.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11359/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "the devices of the last" WITH "devices in the last"

### Reader

1. The issue concerns how dom0 handles repeated `rd.qubes.hide_pci=` options. Only the final option takes effect.

2. Users who specify multiple `rd.qubes.hide_pci=` options get devices from earlier options left visible to dom0.

3. Not stated.

4. Not stated.

5. Is repeating the option supported? I'd check whether devices from every occurrence are hidden and whether a single option listing multiple devices still works.

6. None.

7. Yes. I'd want to see which devices dom0 sees after booting with multiple options. No testing section is visible here.
