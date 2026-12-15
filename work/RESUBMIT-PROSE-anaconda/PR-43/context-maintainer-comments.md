# QubesOS/qubes-issues#11406: comments by people other than bots (GitHub snapshot 2026-12-15T15:17:35Z)

## ryrona2, 2026-12-12T18:55:34Z

Okay, this sounds like a serious security issue, since it breaks the most important reason for reinstall, to recover from system compromise.

New official ISOs should be built with a fix when available.

## marmarek, 2026-12-12T19:01:32Z

This is very much intentional for unattended installation from trusted installation image. If user doesn't mean to use that, still have the menu (with 60s timeout) to select a different one. And the entry is hidden if OEM install device is not found.

## marmarek, 2026-12-12T19:03:42Z

Hm, wait, you meant OEMDRV (which isn't visible in the boot menu), not QUBES_OEM. Ok, we can disable OEMDRV as an extra hardening (but if your system was compromised before, malware could still hide in firmware, and qubes installer can do nothing about it).

## ryrona2, 2026-12-12T21:01:16Z

> but if your system was compromised before, malware could still hide in firmware

Your UEFI firmware is supposed to remain secure even if you intentionally boot malicious code. Compromising the UEFI firmware itself would require a ring -2 (SMM) compromise to bypass flash write protections. No booted code can run in ring -2, ring -1 (hypervisor) is the highest. So the reinstall to recover case is very valid. UEFI specs are designed specifically to support this, but it of course assumes the booted image is also secure.

## marmarek, 2026-12-13T00:07:28Z

Sure, world would be much better place if firmware wouldn't have bugs (and UEFI is far from the only place where malware can persist, see https://blog.invisiblethings.org/papers/2015/x86_harmful.pdf)

## ryrona2, 2026-12-13T09:16:58Z

I don't know what this attitude is. We are security researchers, right? So we find, report and fix security issues, whether they are in the kernel, the hypervisor, the OS installer, or the firmware.

I know there are bugs in BIOS/UEFI firmware, I have one critical severity vulnerability I am preparing to responsibly disclose to one firmware vendor right now, among other security issues my audit found.

But there are critical severity bugs in Xen too. And the CPU microcode too. We don't have a defeatist attitude like "if an individual qube is compromised, they can just compromise the hypervisor too, so recreating the qube is pointless". We expect the hypervisor to give us certain security properties. Same with UEFI.

## chris64322, 2026-12-13T12:01:54Z

> I don't know what this attitude is. We are security researchers, right? So we find, report and fix security issues, whether they are in the kernel, the hypervisor, the OS installer, or the firmware.
> 

I think @marmarek is addressing the issue anyway, don't you see? It's just a fact, don't expect too much from that fix.


QubesOS/qubes-anaconda#43 itself: no comment, no review (same snapshot).
