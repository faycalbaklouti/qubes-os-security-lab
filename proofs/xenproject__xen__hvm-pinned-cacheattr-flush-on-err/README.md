# HVM: Xen flushes after failed pinned cache attribute requests

Xen can still run memory-type maintenance after a request to pin a cache attribute fails. Depending on CPU self-snoop support, Xen evicts CPU caches or updates memory types in the guest's physical memory map (P2M).

In `hvm_set_mem_pinned_cacheattr()`, errors can reach the common exit path that runs memory-type maintenance. The function is in `xen/arch/x86/hvm/mtrr.c`. Errors that return before the common exit did not cause a flush.

## Observed result

In a debug build with diagnostic logging, four failed calls reached `memory_type_changed()` in each run. Without self-snoop, the counters recorded four cache evictions on failed calls. With self-snoop, Xen entered the P2M update path instead. Valid pin, update and delete requests returned success in both runs.

[Selected output](observations.txt) contains cache and P2M diagnostics and the successful return status. The excerpts omit address ranges and the test harness.

## Test environment

Nested x86-64 Xen 4.22.0 (`RELEASE-4.22.0`, `qubes-vmm-xen` revision `9b0525df4bcc`), with Debian 13 dom0 and QEMU 8.2.2. The two runs used Xeon 6527P with self-snoop and a virtual CPU configuration without it. KSM was off on both the host and dom0 (`0`). QEMU memory merging was off.

The test did not measure performance or demonstrate security impact under the Xen or Qubes OS threat models. It did not cover a shipped Qubes OS installation or a fix.

## Models used

| Step | Model |
| --- | --- |
| Source inspection and live tests | Neon |
| Proof page and excerpt checks | Sol |
| Independent prose review | Neon |

Written with AI assistance: GPT 6.2 Sol wrote the page and checked its excerpts against the logs, and Gemini 4 Neon ran the lab tests and reviewed the prose.
