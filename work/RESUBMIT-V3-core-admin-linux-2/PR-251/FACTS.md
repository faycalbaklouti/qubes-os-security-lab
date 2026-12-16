# FACTS: QubesOS/qubes-core-admin-linux#251, for the PR body

Written by Claude Opus 5.5 after the shape round, from the final commit (d6baf43a8091, tree 5ba87bf29a6b, the same tree as the PR head f2ca1b27) and the proof page. Kind `[bug:mid]`, no security claim. Title unchanged: `dracut: honour repeated rd.qubes.hide_pci options [bug:mid]`. One-commit PR: start from the commit message.

Place: V = visible text, T = the bold "Testing and verification" fold (three to five plain sentences in all), F = a plain fold below it with the decisive lines, X = leave out.

## Commit message

    dracut: honour repeated rd.qubes.hide_pci options

    getarg returns only the last occurrence of an option. With
    "rd.qubes.hide_pci=03:00.0 rd.qubes.hide_pci=04:00.0" on the kernel
    command line, the hook drops 03:00.0 from the devices to hide, without
    any warning.

    Collect the values of all occurrences with getargs, joined with commas
    as in a single option, so the existing checks cover earlier values too.
    Occurrences without a value are skipped as before. getargs prints the
    option name for them, so the value "rd.qubes.hide_pci", which failed
    the check until now, is skipped too.

    Fixes QubesOS/qubes-issues#11359

## Facts

| # | Fact | Place |
|---|---|---|
| 1 | Symptom, in words without code names: when the kernel option that hides PCI devices from dom0 is given more than once, only the devices of the last occurrence are hidden. Devices listed only in earlier occurrences are not hidden, and nothing warns about it. | V, first sentence |
| 2 | Who hits it: users who give the option once per device, or add a second one to an existing command line. | V, one clause at most |
| 3 | Cause: the dracut hook reads the option with `getarg`, which returns only the last occurrence. A bare option at the end (`rd.qubes.hide_pci` without a value) also wipes the lists before it on stock. | V (first sentence); the second in F only |
| 4 | Change: the hook collects the values of all occurrences with `getargs`, joined with commas as in a single option, so the existing checks cover earlier values too. | V |
| 5 | Behaviour change that matters for merging: an invalid value in an earlier occurrence is no longer ignored; it fails the same check as a single invalid option. | V |
| 6 | Exception: occurrences without a value are skipped as before. `getargs` prints the option name for them, so the value `rd.qubes.hide_pci`, which failed the check until now, is skipped too. | V, one sentence (the commit message has it) |
| 7 | Where it ran, 12 Dec: RPMs built from the base and from the PR head (the same tree as this commit) were installed in turn in dom0 of Qubes OS 4.3.2 in a KVM virtual machine; the hostonly initramfs was rebuilt and dom0 rebooted with `rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`. | T |
| 8 | Before and after: stock left `00:1f.2` on its `ahci` driver and hid only `00:1f.3`; with the change both went to `pciback`. The USB controller was taken by `pciback` in both runs, and the devices not listed stayed on their drivers with the change. | T |
| 9 | Option handling, 16 Dec: no-hostonly initramfs images built by dracut 103 (the dracut of the 4.3 dom0) from stock, this commit and the revert; the hook's option handling ran from each image for 10 command lines. Stock and revert keep only the last list; this commit keeps every list, rejects an invalid earlier value, and skips the literal value `rd.qubes.hide_pci`. The other six command lines give the same result in all three. | T, one or two sentences |
| 10 | Not tested: a dom0 reboot on bare metal, and booting a no-hostonly image (the option check above is not a boot). | T |
| 11 | Proof page with all logs: write the link exactly as the word PROOF_URL (a publishing step replaces it with the page's permalink) | T, last sentence |
| 12 | `Fixes QubesOS/qubes-issues#11359` | the last line of the text, below all folds |

Leave out (X): how the bug was found, the PR's history, the earlier proof pages, shellcheck, the lab's host names and versions beyond Qubes OS 4.3.2 and dracut 103, KSM, the commit hashes beyond what F needs.

## Decisive lines (verbatim; for F)

Stock after the reboot (from `e2e-pr251-before-stock.log`, lines 35-53):

    qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64
    00:1f.2 (first rd.qubes.hide_pci= arg):
    	Kernel driver in use: ahci
    00:1f.3 (second rd.qubes.hide_pci= arg):
    	Kernel driver in use: pciback
    Dec 12 17:06:45 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
    Dec 12 17:06:45 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device

With the change after the reboot (from `e2e-pr251-after.log`, lines 17-49):

    qubes-core-dom0-linux-4.4.1-1.pr251.f2ca1b27a3ac.fc41.x86_64
    00:1f.2 (first rd.qubes.hide_pci= arg):
    	Kernel driver in use: pciback
    00:1f.3 (second rd.qubes.hide_pci= arg):
    	Kernel driver in use: pciback
    Dec 12 17:21:23 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
    Dec 12 17:21:23 dom0 kernel: pciback 0000:00:1f.2: xen_pciback: seizing device
    Dec 12 17:21:23 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device

Option handling (from `harness.log`; `HIDE_PCI` is the list the hook goes on to hide; DIE is where the hook would stop the boot):

    stock:  [rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3]   -> HIDE_PCI=[00:1f.3]
    #251:   [rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3]   -> HIDE_PCI=[00:1f.2 00:1f.3]
    stock:  [rd.qubes.hide_pci=zz rd.qubes.hide_pci=00:1f.3]        -> HIDE_PCI=[00:1f.3]
    #251:   [rd.qubes.hide_pci=zz rd.qubes.hide_pci=00:1f.3]        -> WARN DIE
    stock:  [rd.qubes.hide_pci=rd.qubes.hide_pci]                   -> WARN DIE
    #251:   [rd.qubes.hide_pci=rd.qubes.hide_pci]                   -> HIDE_PCI=[]

(The log prints each image's results under its own header; the `stock:` and `#251:` labels above mark which header each line comes from.)
