# Council RESUBMIT-V3-core-admin-linux-2-PR-251-prose, round 1 (prose, QubesOS/qubes-core-admin-linux), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 44 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-linux-2-PR-251-prose/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When `rd.qubes.hide_pci` is given more than once on the kernel command line, only the devices of the last occurrence are hidden from dom0." WITH "When `rd.qubes.hide_pci` appears more than once on the kernel command line, only the last list of devices is hidden from dom0."
- REPLACE "Devices listed only in earlier occurrences stay on their drivers, and nothing warns about it." WITH "Devices listed only earlier stay on their drivers without warning."
- REPLACE "This hits users who give the option once per device, or add a second one to an existing command line." WITH "This affects users who specify the option per device or append it to an existing one."
- REPLACE "The dracut hook reads the option with `getarg`, which returns only the last occurrence." WITH "The dracut hook uses `getarg`, which returns only the last occurrence."
- REPLACE "Collect the values of all occurrences with `getargs`, joined with commas as in a single option, so the existing checks cover earlier values too." WITH "Use `getargs` to join all values with commas as in a single option, so the existing checks cover earlier values too."
- REPLACE "This means an invalid value in an earlier occurrence is no longer ignored; it fails the same check as a single invalid option." WITH "An invalid earlier value now fails the same check as a single invalid option."
- REPLACE "Occurrences without a value are skipped as before. `getargs` prints the option name for them, so the value `rd.qubes.hide_pci`, which failed the check until now, is skipped too." WITH "Bare options are still skipped. Since `getargs` prints their name, the previously rejected literal value `rd.qubes.hide_pci` is now skipped too."
- REPLACE "I built RPMs from the base and from this branch, installed them in turn in dom0 of Qubes OS 4.3.2 in a KVM virtual machine, rebuilt the hostonly initramfs and rebooted with" WITH "In a Qubes OS 4.3.2 KVM guest, I built RPMs from the base and this branch, installed each in dom0, rebuilt the hostonly initramfs and rebooted with"
- REPLACE "the USB controller was taken by `pciback` in both runs, and the devices not listed stayed on their drivers." WITH "`pciback` took the USB controller in both runs, and unlisted devices stayed on their drivers."
- REPLACE "and the other six command lines give the same result in all three." WITH "and all three agree on the other six command lines."
- REPLACE "I did not test a dom0 reboot on bare metal, and did not boot a no-hostonly image." WITH "I neither rebooted dom0 on bare metal nor booted a no-hostonly image."
- REPLACE "Option handling (`HIDE_PCI` is the list the hook goes on to hide; DIE is where the hook would stop the boot):" WITH "Option handling (`HIDE_PCI` lists devices to hide; DIE would stop the boot):"

### Reader

1. The dracut hook ignores all but the last `rd.qubes.hide_pci` option at boot. The change combines repeated options so they work like a single comma-separated device list.

2. Users who specify one option per device or append to an existing option can leave PCI devices bound to their normal dom0 drivers without warning.

3. It replaces `getarg` with `getargs`, joins the values with commas and applies the existing validation to the combined list. Bare options and the literal value `rd.qubes.hide_pci` are skipped.

4. Combining the values lets the hook reuse its existing parsing and validation. `getargs` returns the option name for bare options, which explains why the identical literal value is now skipped too.

5. I'd check that all specified devices are actually hidden at boot, that a single valid list still works, and that malformed earlier values fail as described. I'd also ask whether silently accepting the previously rejected literal value is necessary to preserve bare-option handling.

6. “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a KVM virtual machine and in a Fedora 41 container, with nothing checked by hand.”

7. Yes. I'd want to see whether the boot test verified actual PCI driver bindings before and after the change, and whether the tests covered the change in validation behavior.
