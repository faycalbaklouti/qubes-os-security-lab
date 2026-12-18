dom0's `virt_mode` now reads `/sys/hypervisor/guest_type` on each access, so it reports "pv" today and will report "pvh" once dom0 runs as PVH. Libvirt gives dom0 a fixed OS type. Xen's domain info has only an HVM flag, shared by HVM and PVH. Only the mocked unit test covers PVH: dom0 hung on boot with `dom0=pvh` in my lab ([runs](PROOF_URL)).

Written with AI assistance (reply written by Claude Opus 5.5 and cut by GPT 6.3 Astra, the change it reports written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra).
