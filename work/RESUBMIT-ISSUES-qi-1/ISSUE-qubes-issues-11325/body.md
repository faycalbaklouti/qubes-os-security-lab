### Qubes OS release

R4.3 (`xen-hypervisor` 4.19.6-6)

### Brief summary

A compromised device-model stubdomain can keep read and write access to a page of host memory after Xen frees it. Through that page it can read and write memory that Xen later gives to another domain. The stubdomain runs QEMU for an HVM such as sys-net or sys-usb, so that a guest that takes over QEMU still can't reach other domains, and this bug gets past that boundary. The attacker first needs code running in the stubdomain, for example through a separate QEMU bug. sys-net and sys-usb run with stubdomains in a default install. This was shown on R4.3: the test made the calls as root in sys-usb-dm, and sys-usb then read and wrote a marker placed in sys-net's memory.

### Steps to reproduce

On a throwaway R4.3 system, as root in sys-usb-dm, against sys-usb:

1. `XEN_DMOP_create_ioreq_server`.
2. `XEN_DMOP_set_ioreq_server_state` with `enabled=1`.
3. `XEN_DMOP_get_ioreq_server_info`, which maps the legacy ioreq page at GFN `0xfeff0`.
4. `XENMEM_decrease_reservation` on `0xfeff0`.
5. `XEN_DMOP_destroy_ioreq_server`.

Then map `0xfeff0` of sys-usb and a newly allocated page, and write through one of them.

### Expected behavior

`0xfeff0` is no longer mapped in sys-usb after step 5.

### Actual behavior

All five calls succeed, and `0xfeff0` still maps the freed page. Here a page newly mapped at `0x18000` turns out to be that same machine page:

```text
write[0]=0x1111222233334444 readback=0x1111222233334444
map target=3 gfn=0xfeff0 va=0x7f2923bbd000 rc=0 errno=0 (none)
read[0]=0x1111222233334444 read[1]=0x0000000000000000
```

### Additional information

When the ioreq server is destroyed, Xen puts the legacy page back into the guest's memory map (`hvm_add_ioreq_gfn()`). It doesn't check that the page was removed and freed in between, and then drops the last reference to it.

With the [patch for Xen 4.19.6](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch), step 2 fails with `EINVAL`, `0xfeff0` is no longer mapped, and sys-net and sys-usb keep working. In one other order of the calls, the patched Xen stops the test HVM with `domain_crash` instead. Qubes will apply the official Xen patch once it is available, so there is no Qubes PR (QubesOS/qubes-vmm-xen#227 was closed for that reason).

Traces: [before the patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt), [with the patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt).

Models used: finding by Gemini 4 Neon, verification by Kimi K3.1 Pro, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.

Written with AI assistance.
