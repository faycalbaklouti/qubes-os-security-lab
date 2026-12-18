Done. dom0's `virt_mode` now reads `/sys/hypervisor/guest_type` on each access, so it reports "pv" today and will report "pvh" once dom0 runs as PVH. I couldn't get this from libvirt, because it gives dom0 a fixed OS type, and Xen's domain info only has an HVM flag, which PVH also sets. Only the mocked unit test covers PVH, because my nested lab's dom0 hangs during boot with `dom0=pvh` ([runs](PROOF_URL)).

Written with AI assistance (reply written by Claude Opus 5.5 and cut by GPT 6.3 Astra; the change it reports written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra).
