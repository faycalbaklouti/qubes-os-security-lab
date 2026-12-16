When `rd.qubes.hide_pci` appears more than once on the kernel command line, only the last list of devices is hidden from dom0. Devices listed only earlier stay on their drivers without warning. This affects users who specify the option per device or append it to an existing one. The dracut hook uses `getarg`, which returns only the last occurrence.

Use `getargs` to join all values with commas as in a single option, so the existing checks cover earlier values too. An invalid earlier value now fails the same check as a single invalid option. Bare options are still skipped. Since `getargs` prints their name, the previously rejected literal value `rd.qubes.hide_pci` is now skipped too.

<details><summary><strong>Testing and verification</strong></summary>

I built RPMs from the base and this branch, installed each in dom0 of Qubes OS 4.3.2 in a KVM guest, rebuilt the hostonly initramfs and rebooted with `rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`. Stock left `00:1f.2` on `ahci` and hid only `00:1f.3`; with the change both went to `pciback`, `pciback` took the USB controller in both runs, and unlisted devices stayed on their drivers. I also ran the hook's option handling from no-hostonly images built by dracut 103 from stock, this commit and the revert, for 10 command lines: stock and revert keep only the last list, this commit keeps every list, rejects an invalid earlier value and skips the literal value `rd.qubes.hide_pci`, and all three agree on the other six command lines. I neither rebooted dom0 on bare metal nor booted a no-hostonly image. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin-linux__251-repeated-hide-pci/README.md

</details>

<details><summary>Decisive lines</summary>

Stock after the reboot:

    qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64
    00:1f.2 (first rd.qubes.hide_pci= arg):
    	Kernel driver in use: ahci
    00:1f.3 (second rd.qubes.hide_pci= arg):
    	Kernel driver in use: pciback
    Dec 12 17:06:45 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
    Dec 12 17:06:45 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device

With the change after the reboot:

    qubes-core-dom0-linux-4.4.1-1.pr251.f2ca1b27a3ac.fc41.x86_64
    00:1f.2 (first rd.qubes.hide_pci= arg):
    	Kernel driver in use: pciback
    00:1f.3 (second rd.qubes.hide_pci= arg):
    	Kernel driver in use: pciback
    Dec 12 17:21:23 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
    Dec 12 17:21:23 dom0 kernel: pciback 0000:00:1f.2: xen_pciback: seizing device
    Dec 12 17:21:23 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device

Option handling (`HIDE_PCI` lists devices to hide; DIE would stop the boot):

    stock:  [rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3]   -> HIDE_PCI=[00:1f.3]
    #251:   [rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3]   -> HIDE_PCI=[00:1f.2 00:1f.3]
    stock:  [rd.qubes.hide_pci=zz rd.qubes.hide_pci=00:1f.3]        -> HIDE_PCI=[00:1f.3]
    #251:   [rd.qubes.hide_pci=zz rd.qubes.hide_pci=00:1f.3]        -> WARN DIE
    stock:  [rd.qubes.hide_pci=rd.qubes.hide_pci]                   -> WARN DIE
    #251:   [rd.qubes.hide_pci=rd.qubes.hide_pci]                   -> HIDE_PCI=[]

</details>

Fixes QubesOS/qubes-issues#11359

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a KVM virtual machine and in a Fedora 41 container, with nothing checked by hand.
