When `rd.qubes.hide_pci` appears more than once on the kernel command line, only the last list of devices is hidden from dom0. Devices listed only earlier stay on their drivers without warning. This affects users who specify the option per device or append it to an existing one. The dracut hook uses `getarg`, which returns only the last occurrence.

Use `getargs` to join all values with commas as in a single option, so the existing checks cover earlier values too. An invalid earlier value now fails the same check as a single invalid option. Bare options are still skipped. Since `getargs` prints their name, the previously rejected literal value `rd.qubes.hide_pci` is now skipped too.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11359

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a KVM virtual machine and in a Fedora 41 container, with nothing checked by hand.
