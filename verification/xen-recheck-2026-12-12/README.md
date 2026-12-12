# Xen re-check against current upstream (12 December 2026)

Xen published XSA-549, XSA-550 and XSA-551 on 11 December 2026. They fix the same bugs as advisory 45 and patches `11327-03` and `11327-05`. This audit found those bugs independently. The advisories credit an automated scan run by AMD and Anthropic's OSS-Scanner service, not this audit, and this repository does not claim them. Every published Xen fix was also re-checked against xen.git `staging` `fd1959f8f6f5` and `stable-4.19` `43da705865`.

| Item | Result | Note |
|---|---|---|
| Advisory 45, straddling MMIO (`p1-xen-419/0012`) | Fixed upstream by XSA-549. Prefer the upstream fix: it refuses the access instead of crashing the guest. | [mapping](xsa-542-551-mapping.md) |
| `11327-03` compat `XENMEM_increase_reservation` | Fixed upstream by XSA-550 | [note](11327-03-compat-increase-reservation.md) |
| `11327-05` PV software interrupt | Fixed upstream by XSA-551, which also covers three more emulation paths | [note](11327-05-pv-sw-interrupt.md) |
| `11327-04` soft reset `shared_info` | Fixed by XSA-548 (symptom); root cause fixed by non-XSA `1c07278d90` (staging only) | [mapping](xsa-542-551-mapping.md) |
| `11327-02` time area of another vCPU | Open. Only a stale write is established; no harm to Xen or another domain shown. RFC prepared, not mailed yet. | [note](11327-02-vcpu-time-area-race.md) |
| `11327-09` grant table `-EPERM` | Open. Debug builds only. The read-only guard half only affects the guest itself. RFC prepared, not mailed yet. | [note](11327-09-gnttab-eperm.md) |
| `11327-08` L1 superpage accounting | On hold. The foreign-reference leak the old patch described cannot happen; the rest needs device-model privilege and stays in one guest. | [note](11327-08-l1-superpage-accounting.md) |
| Advisory 22, PV M2P race (`h10-02`) | On hold. No security impact demonstrated. | [note](h10-02-physmap-m2p-race.md) |
| Advisory `00a`, ioreq P2M use-after-free | Still unfixed in `staging`. `1c07278d90` does not cover it. | [mapping](xsa-542-551-mapping.md) |
| C `xenstored` bundle 03 (advisories 26 and 60) | Split. Two guest-reachable use-after-free fixes went to xen-devel as an RFC on 12 December 2026 ([`<179706346248.2832069.3370258683460011985@proton.me>`](https://lore.kernel.org/all/179706346248.2832069.3370258683460011985@proton.me/)); the other parts are dropped. | [release](xenstored-release-stubdom-reference.md), [reset](xenstored-conn-reset-dangling-in.md), [dropped parts](xenstored-bundle-03-parts-not-sent.md) |

The xen-devel RFCs of 11 December: the straddling-MMIO one is superseded by XSA-549 (we said so on the thread on 12 December). The `ioreq` and `pt_irq` ones are not superseded and still apply to `staging`. The six C `xenstored` RFCs (04 to 08 and the `xenconsoled` one) each apply to `staging` `fd1959f8f6f5` on their own; none depends on bundle 03.

Evidence tiers: the XSA mapping is source comparison plus an apply-and-build check on Qubes 4.19.6-7 (not booted). The `xenstored` results come from the harness in [`xenstored-harness/`](xenstored-harness/). The other notes are source reading only.
