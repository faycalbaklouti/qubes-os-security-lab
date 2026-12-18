# GRUB Multiboot ELF loader: the ASan harness behind TrenchBoot/grub#49

An ASan harness around the real Multiboot ELF loader shows the memory overwrite of [TrenchBoot/grub#49](https://github.com/TrenchBoot/grub/issues/49) on GRUB master, the AEM branch and grub-sl-2.12-v16. A segment that wraps around makes the unpatched loader write 4096 bytes past a heap buffer, and the v2 patch rejects that segment. The real `xen.gz` from the Qubes R4.3.2 ISO loads with and without the patch. Nothing here was booted: [the QEMU record](../TrenchBoot__grub__issue-49-qemu/README.md) boots both TrenchBoot branches before and after the patch. On 18 December 2026 the issue was open.

## What the logs show

All 24 runs ended as expected, eight per branch ([`run-vf3-summary.log`](run-vf3-summary.log) ends with `VF3_GRUB_ALL_OK`):

| Check, on each branch | Result |
|---|---|
| a wrapping segment, unpatched and with the v1 patch | ASan abort, exit 134 |
| a wrapping segment, with the v2 patch | rejected, exit 0 |
| a valid image and two fixture images, with the v2 patch | load, exit 0 |
| the real `xen.gz`, unpatched and with the v2 patch | loads, exit 0 |

| File | What it shows |
|---|---|
| [`aem-wrap-pristine.log`](aem-wrap-pristine.log), [`master-wrap-pristine.log`](master-wrap-pristine.log) | ASan `heap-buffer-overflow`, `WRITE of size 4096`, in the ELF loader of GRUB |
| [`aem-wrap-v2.log`](aem-wrap-v2.log), [`master-wrap-v2.log`](master-wrap-v2.log) | `PASS: wrapping segment rejected with grub_err_t=21` |
| [`aem-realxen-v2.log`](aem-realxen-v2.log) | the real `xen` loads with the v2 patch, relocatable and not, at entry `0x200000` |
| [`grub-slrt-log-pre.log`](grub-slrt-log-pre.log), [`grub-slrt-log-post.log`](grub-slrt-log-post.log) | the second item of the issue, the SLRT log format: TPM 2.0 gets format 1 before the fix, and both TPM versions match after it |

The ELF loader is `grub_multiboot_load_elf32` in `grub-core/loader/multiboot_elfxx.c`.

Only lab host names, addresses and instance IDs were changed in the logs. Paths refer to the test machine's scratch directories.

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

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
