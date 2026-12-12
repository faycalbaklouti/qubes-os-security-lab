# Heads boot-config parser, BusyBox cpio and ISO boot tests behind linuxboot/heads#2280

Compiled Heads BusyBox 1.36.1 and the real initrd scripts on a Linux host, plus Heads' own tests/iso-test against Qubes-R4.3.2-x86_64.iso; not booted on hardware.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`adversarial-prefix.log`](adversarial-prefix.log) | 2558 |
| [`adversarial-fixed-v2.log`](adversarial-fixed-v2.log) | 4609 |
| [`regression-all-shells.log`](regression-all-shells.log) | 3163 |
| [`upstream-iso-boot-test-qubes432.log`](upstream-iso-boot-test-qubes432.log) | 6549 |
| [`gpg-renamed-iso-signature.log`](gpg-renamed-iso-signature.log) | 507 |
