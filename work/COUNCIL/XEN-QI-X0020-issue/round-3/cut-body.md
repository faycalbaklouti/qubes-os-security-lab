### Qubes OS release

R4.4 development with `xen-hypervisor-4.22.0-1.18.fc41`. R4.3 with Xen 4.19.6-9 has the same code but wasn't booted.

### Brief summary

Security grounds: a compromised HVM or PVH qube can make Xen read 8 bytes past the top-level page table page of that qube. Xen reads the next frame in host memory without checking who owns it. The qube's kernel needs no other privilege. It switches a vCPU to 32-bit PAE paging. Then it passes a 32-bit hypercall a buffer that reaches past 4 GiB. If the 8 bytes look like a valid entry, the page walk goes on with them. By default, all qubes are HVM or PVH and get the PAE CPU flag.

I reproduced the read on all three boots of R4.4 nested in KVM. Xen read offsets 0x00 and 0x78 of the next frame, and the hypercall result followed those bytes. The test placed a frame it owns after the page table page. So it showed neither a read of memory owned by another qube or Xen, nor a Xen crash. Neither can be ruled out.

### Steps to reproduce

The proof page has the test's console logs but not its source. 

1. Run a 32-bit PAE guest from the Xen Test Framework as an unprivileged PVH domain.
2. Put its top-level page table in the last 32 bytes of a page, with one of its own frames right after it.
3. Call `SCHEDOP_poll` or `XENMEM_exchange` twice with a buffer that crosses 4 GiB. Between the calls, change only a top-level slot past the fourth, which lies in that next frame.

### Expected behavior

Both calls return the same result, because a correct walk never reads slots past the fourth.

### Actual behavior

The result changes from -14 to -22 with that slot, so Xen read the next frame.

### Additional information

 For 3-level guests, `guest_l3_table_offset()` uses the 4-level index of 0 to 511, but the top-level table has 4 entries. `guest_walk_tables_3_levels()` reads that index without a bound. Xen staging, master, stable-4.19 through stable-4.22 and releases 4.19.6, 4.22.0 and 4.22.1 share this code. The test didn't run on AMD or on bare metal.

As of 21 December, there's no upstream fix or XSA. I sent a bug report without a patch to security@xenproject.org that day, so this issue tracks the upstream fix and XSA for Qubes OS. The research is public, with no embargo.

Proof page (logs, test setup and models by step): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f5cc901d32d1b98cc30e17d6087f123ae124227a/proofs/xenproject__xen__pae-pdpt-page-overrun/README.md

<details><summary>Observed trace (full logs on the proof page)</summary>

```text
== xen-hypervisor-4.22.0-1.18.fc41.x86_64 dom0_ksm_run=0
```

```text
normal path below 4 GiB: poll -> -22, exchange -> -22
A2 poll, slot 4, next page: cr3 0x122fe0, slot at 00123000: empty -> -14, set -> -22: Xen used the slot
B3 exchange, slot 19, next page: cr3 0x122fe0, slot at 00123078: empty -> -14, set -> -22: Xen used the slot
5 arms changed with the slot, 0 didn't
Fail: Xen used 5 PDPT slots beyond the 4 PAE entries
Test result: FAILURE
```

</details>

Written with AI assistance: Gemini 4 Neon found the bug, Claude Opus 5.5 with Gemini fallbacks verified it and ran the test, Claude Opus 5.5 wrote this text and GPT 6.3 Astra reviewed it, and no person checked it by hand.
