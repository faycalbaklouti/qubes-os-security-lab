# GRUB multiboot ELF loader ASan harness behind TrenchBoot/grub#49

ASan harness around the real loader on GRUB master, the AEM branch and grub-sl-2.12-v16, including the real xen.gz from the Qubes R4.3.2 ISO; not booted.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`run-vf3-summary.log`](run-vf3-summary.log) | 1044 |
| [`aem-wrap-pristine.log`](aem-wrap-pristine.log) | 4687 |
| [`aem-wrap-v2.log`](aem-wrap-v2.log) | 51 |
| [`aem-realxen-v2.log`](aem-realxen-v2.log) | 304 |
| [`master-wrap-pristine.log`](master-wrap-pristine.log) | 4643 |
| [`master-wrap-v2.log`](master-wrap-v2.log) | 51 |
| [`grub-slrt-log-pre.log`](grub-slrt-log-pre.log) | 59 |
| [`grub-slrt-log-post.log`](grub-slrt-log-post.log) | 50 |
