# Xen populate-on-demand cache reclaim can delay other guests

Xen can hold a host CPU while it reclaims excess populate-on-demand
(PoD) cache pages. Other domains scheduled on that CPU have to wait.
This only affects domains that use PoD. Default PVH AppVMs in Qubes OS
use memory hotplug and are outside this scope.

## Source references

The drain frees all excess cache pages without yielding. Xen should
cap the work it does before it can yield and reclaim the rest later.
XSA-150 addressed a different PoD path, the emergency sweep.

`p2m_add_page()` lowers `pod.entry_count` without shrinking `pod.count`,
and the drain runs under `gfn_lock()` and `pod_lock()` with `preemptible = 0`.

The code is present in Xen 4.19.6, 4.22.0, and 4.22.1. The source
history traces this drain to Xen 4.2.0. The tests covered 4.19.6 and
4.22.0, not every intervening release.

| File and function | Xen 4.22.0 | Xen 4.19.6 |
| --- | --- | --- |
| `xen/arch/x86/mm/p2m-pod.c`: `decrease_reservation()` | Entry 510; locks 517-518; drain 679-682 | Entry 510; locks 517-518; drain 676-680 |
| `xen/arch/x86/mm/p2m-pod.c`: `p2m_pod_set_cache_target()` | 177 | 177 |
| `xen/arch/x86/mm/p2m.c`: `p2m_add_page()` | 803 | 785 |
| `xen/common/memory.c`: `decrease_reservation()` | 566; PoD call 605 | 458; PoD call 497 |

## Recorded observations

The bare-metal tests ran Qubes OS 4.3.2 with the shipped
`xen-hypervisor-4.19.6-9.fc41` package. Kernel same-page merging
was off. Durations below are rounded.

| Bare-metal run | Reservation decrease | Pause in second guest on same CPU |
| --- | ---: | ---: |
| No excess cache (control) | 9 microseconds | At most 1.32 ms |
| 4 GiB cache | 92 ms | 92 ms |
| 8 GiB cache | 181 ms | 181 to 182 ms |
| 16 GiB cache | 343 ms | 343 to 344 ms |
| 24 GiB cache | 505 ms | 505 ms |

Nested Xen 4.22.0 release tests also showed a pause of about 100 to 102
ms at 4 GiB with kernel same-page merging off. These results show a
scheduling stall, not a crash or watchdog reset. Xen's watchdog was
off on the Qubes OS host. The tests did not cover a fix.

Written with AI assistance: Gemini 4 Neon found the bug, with retry turns by Gemini 4 Carbon. Claude Opus 5.5 verified the source and prepared the fact sheet. Gemini 4 Neon ran the tests, with retry turns by Gemini 4 Carbon and Claude Opus 5.5. GPT-6.2 Sol wrote and revised the mail and wrote this summary. Gemini 4 Neon reviewed the original mail draft. The checks were automated, so no human checked this report by hand.
