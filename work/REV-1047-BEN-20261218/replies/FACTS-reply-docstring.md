# Facts for a reply in a review thread of QubesOS/qubes-core-admin#1047

Thread: ben-grande's inline comment r4976159298 (18 Dec 10:30 UTC) on the docstring of the AdminVM `virt_mode` property
(it read: Virtualisation mode, always paravirtualisation ("PV") for dom0.):
> Don't write the `pv` here, due to my request on https://github.com/QubesOS/qubes-core-admin/pull/1047/changes/2e931e945edd7c43477793db6e6a3d280517f8f2#r4976157355.

What changed (the revision is pushed before this reply goes out):
- The docstring now names no mode. It reads: "Virtualisation mode of dom0, as reported by the kernel in
  ``/sys/hypervisor/guest_type``, or empty if it can't be read."
- The other thread (r4976157355) has the answer about how the value is read.

Disclosure, last line, this exact form: Written with AI assistance (reply written by Claude Opus 5.5 and cut by GPT 6.3 Astra; the change it reports written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra).
Keep it to one or two short sentences. "Done." plus what the docstring says now is enough.