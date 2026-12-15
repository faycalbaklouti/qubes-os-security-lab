# Follow-ups for the three Xen RFCs mailed on 11 December 2026

Checked against xen.git staging `fd1959f8f6f5` on 12 December 2026. Nothing
here has been sent.

| RFC | Message-ID | Superseded? |
|---|---|---|
| ioreq: freed page re-added to the p2m | `<179702194587.2145632.16535361742872397876@proton.me>` | No. The diff still applies to staging. `fefe9682f9c3` ("ioreq: avoid insufficiently set up servers") fixes a different ioreq bug (NULL server page in `ioreq_send()`), and `1c07278d9083` only covers special pages. |
| hvm-mmio: straddling access reaches vIOAPIC | `<179702196653.2145731.1021571642061709653@proton.me>` | Yes, by XSA-549 / CVE-2026-142566, commit `0822fd6794ae` (11 December 2026), backported to 4.17 to 4.22 (4.19: `37d0932fff`). |
| pt_irq: device/intx bounds in bind_pt_irq | `<179702198104.2145776.11015581065963018861@proton.me>` | No. The diff still applies to staging and no bounds check was added. |

## Draft reply for the hvm-mmio thread

> This is fixed by XSA-549 (commit 0822fd6794ae, "x86/HVM: don't accept MMIO
> accesses which fail the last-byte check"). Please disregard this RFC.

Optional second line, only if the vIOAPIC part is still wanted: the RFC also
replaced the two `ASSERT(vioapic)` in vioapic.c with checks. After XSA-549
they can no longer be reached this way, so there is no need to pick that up.

## Notes for the tracker

- The repository must not claim XSA-549, XSA-550 or XSA-551. All three credit
  an automated scan run by AMD, later reported by Anthropic's OSS-Scanner
  service. The audit's patches for the same defects were public earlier
  (3 to 5 December 2026) but were not reported to the Xen security team.
- The old ioreq companion patch `11327-07` (NULL server page) is now fixed by
  `fefe9682f9c3`.
