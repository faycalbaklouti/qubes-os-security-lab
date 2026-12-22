### Qubes OS release

R4.4 in development (`xen-hypervisor-4.22.0-1.18.fc41`). R4.3 (Xen 4.19.6-9) has the same code but wasn't booted.

### Brief summary

A malicious qube can make Xen read 8 bytes of host memory beyond the end of the qube's top-level page table. This crosses the isolation of hypervisor and other-domain memory from a guest. The kernel needs no privilege beyond its own ring 0. It switches a vCPU to 32-bit PAE paging, puts its 4-entry PDPT in the last 32 bytes of a page, and passes a 32-bit hypercall a buffer that reaches past 4 GiB.

Every qube in a default install is HVM or PVH and gets the PAE CPU flag, so no option is needed. Xen doesn't check who owns the next page, and if the 8 bytes look like a valid entry, the page walk goes on through them. The test showed the read on the R4.4 hypervisor on all three boots. It put one of its own pages after the PDPT page, so it didn't show a read of memory that another qube or Xen owns, or a host crash. Neither can be ruled out.

### Steps to reproduce

The proof page has console logs from all three boots but not the test source: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f5cc901d32d1b98cc30e17d6087f123ae124227a/proofs/xenproject__xen__pae-pdpt-page-overrun/README.md

1. Run a 32-bit PAE guest from the Xen Test Framework as an unprivileged PVH domain.
2. Allocate the PDPT page and the page after it as one 2-page block, and put the PDPT in the last 32 bytes of the first page.
3. From 32-bit mode, call `SCHEDOP_poll` or `XENMEM_exchange` with a list that crosses 4 GiB.
4. Make the same call again with one PDPT slot beyond the fourth changed from empty to a present entry.

### Expected behavior

The result doesn't depend on memory outside the four PDPT entries.

### Actual behavior

The result follows the slot in the next page: the call fails with EFAULT when the slot is empty and with EINVAL when it is set.

### Additional information

For 3-level guests, `guest_l3_table_offset()` in `xen/arch/x86/include/asm/guest_pt.h` is the 4-level index, 0 to 511, while the PDPT has 4 entries. The 3-level walk reads that index from the mapped page with no bound. Limiting the index to the four PDPT entries keeps every read inside the PDPT.

Upstream Xen has no fix and no XSA as of 21 December (staging and stable-4.19 to stable-4.22 checked). I reported it to security@xenproject.org on 21 December, without a patch or embargo, since this research is public. This issue tracks the upstream fix and any XSA for Qubes OS.

The test ran nested in KVM on Intel. It didn't run on AMD or bare metal. No fixed build exists to test.

<details><summary>Observed trace (decisive lines; full logs on the proof page)</summary>

```text
== xen-hypervisor-4.22.0-1.18.fc41.x86_64 dom0_ksm_run=0
```

```text
Environment: HVM 32bit (PAE 3 levels)
normal path below 4 GiB: poll -> -22, exchange -> -22
A2 poll, slot 4, next page: cr3 0x122fe0, slot at 00123000: empty -> -14, set -> -22: Xen used the slot
B3 exchange, slot 19, next page: cr3 0x122fe0, slot at 00123078: empty -> -14, set -> -22: Xen used the slot
5 arms changed with the slot, 0 didn't
Fail: Xen used 5 PDPT slots beyond the 4 PAE entries
Test result: FAILURE
```

</details>

Written with AI assistance: AI models did every step on the proof page, Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed it, and nobody checked it by hand.
