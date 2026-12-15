# GX-net3 summary (12 Dec 2026)

| Patch | Verdict | Before (stock c7e6e95444f8) | After (patched) | security@ Cc |
|---|---|---|---|---|
| xen-netfront: do not read RX responses twice | READY (queued, not_before 21:00Z) | 27 out-of-page RX fragments (off=4000 size=3000) of 21319 checked, 11790 slots rewritten | 0 of 19994, 9084 slots rewritten | yes, marginal (out-of-page fragment shown; no leak/corruption shown) |
| xen-netback: check the control ring producer index | READY (queued, not_before 21:00Z) | one event, N=4294000000: all handled, 26.3 s CPU of the SCHED_FIFO ctrl IRQ thread, 29 s; N=1e8 under 1 s | rejected at once, 0 ticks, "Impossible number of control requests" | yes (guest -> NetVM CPU burn from one event, no outage shown) |

Normal use identical on both kernels (pings incl. 8000 B, 100 MiB HTTP sha256, guest restart, vif unbind/bind, valid ctrl request).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4fe0a3bc3df3856fb6c3dc7231a92c7d4e8aef1a/proofs/linux__xen-net__e2e-2026-12-12/README.md
Kits: GX-net/final/ ; queue: JUDGE-QUEUE/items/GX-net3-*.json
Cleanup: e2e-gx-nb/e2e-gx-nf removed; vm-kernels 7.4.0-rc6-gx{nk,}{stock,patched} removed from the test host (logged in SWAP.log); vm-kernels back to baseline.
